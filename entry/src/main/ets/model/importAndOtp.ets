import { ImportPasswordRequiredError, ExternalImportResult } from './importTypes';
import { addImportedAuthenticator, asRecord, authenticatorType, emptyImportResult, ensureImportHasAccounts,
  errorText, looksLikeJson, numberValue, otpAlgorithm, parseJsonArray, readUint32, stringValue } from './importCommon';
import { decryptAesGcm, derivePbkdf2 } from './importCrypto';
import { createAuthenticator, utf8Bytes } from './otp';
import { requireSymmetricEncryption } from './cryptoCapabilities';
import { EMPTY_BYTES } from './importCommon';

export async function convertAndOtp(data: Uint8Array, password: string): Promise<ExternalImportResult> {
  let cleartext = data;
  let cleartextIsOwned = false;
  if (!looksLikeJson(data)) {
    if (password.length === 0) {
      throw new ImportPasswordRequiredError();
    }
    requireSymmetricEncryption();
    if (data.length < 4 + 12 + 12 + 16) {
      throw new Error('The andOTP encrypted backup is incomplete.');
    }
    const iterations = readUint32(data, 0);
    if (iterations <= 0 || iterations > 10_000_000) {
      throw new Error('The andOTP backup contains an invalid iteration count.');
    }
    const salt = data.subarray(4, 16);
    const iv = data.subarray(16, 28);
    const key = await derivePbkdf2(password, salt, iterations, 32, 'SHA1');
    try {
      cleartext = await decryptAesGcm(key, iv, data.subarray(28), EMPTY_BYTES);
      cleartextIsOwned = true;
    } catch {
      throw new ImportPasswordRequiredError('The andOTP password is incorrect or the file is damaged.');
    } finally {
      key.fill(0);
    }
  }

  try {
    const rawTokens = parseJsonArray(cleartext, 'andOTP');
    const result = emptyImportResult();
    for (let index = 0; index < rawTokens.length; index++) {
      try {
        const token = asRecord(rawTokens[index]);
        const type = authenticatorType(token['type']);
        const account = createAuthenticator(type);
        const issuer = stringValue(token['issuer']).trim();
        const label = stringValue(token['label']).trim();
        account.issuer = issuer.length > 0 ? issuer : label;
        account.username = issuer.length > 0 ? label : '';
        account.secret = stringValue(token['secret']);
        account.digits = numberValue(token['digits'], account.digits);
        account.algorithm = otpAlgorithm(token['algorithm']);
        account.period = numberValue(token['period'], account.period);
        account.counter = numberValue(token['counter'], 0);
        const tags = token['tags'];
        const categoryName = Array.isArray(tags) && tags.length > 0 ? stringValue(tags[0]) : '';
        addImportedAuthenticator(result, account, categoryName);
      } catch (error) {
        result.failures.push(`Account ${index + 1}: ${errorText(error)}`);
      }
    }
    ensureImportHasAccounts(result);
    return result;
  } finally {
    if (cleartextIsOwned) {
      cleartext.fill(0);
    }
  }
}

