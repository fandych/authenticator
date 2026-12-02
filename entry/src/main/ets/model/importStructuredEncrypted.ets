import { ImportPasswordRequiredError, ExternalImportResult } from './importTypes';
import { BASE64, EMPTY_BYTES, TEXT_DECODER, addImportedAuthenticator, aegisAlgorithm, aegisAuthenticatorType, asRecord,
  emptyImportResult, ensureImportHasAccounts, errorText, numberValue, parseJsonObject, stringValue,
  bytesToHex, decodeHex, otpAlgorithm, authenticatorType } from './importCommon';
import { decryptAesGcm, derivePbkdf2, deriveScrypt } from './importCrypto';
import { createAuthenticator, toBase32Bytes, utf8Bytes } from './otp';
import { requireSymmetricEncryption } from './cryptoCapabilities';

export async function convertAegis(data: Uint8Array, password: string): Promise<ExternalImportResult> {
  const root = parseJsonObject(data, 'Aegis');
  if (numberValue(root['version'], 0) !== 1) {
    throw new Error('This Aegis backup version is not supported.');
  }
  let database: Record<string, Object>;
  const rawDatabase = root['db'];
  if (typeof rawDatabase === 'string') {
    if (password.length === 0) {
      throw new ImportPasswordRequiredError();
    }
    database = await decryptAegisDatabase(root, rawDatabase, password);
  } else {
    database = asRecord(rawDatabase);
  }
  const rawEntries = database['entries'];
  if (!Array.isArray(rawEntries)) {
    throw new Error('The Aegis backup does not contain an entry list.');
  }
  const result = emptyImportResult();
  for (let index = 0; index < rawEntries.length; index++) {
    try {
      const entry = asRecord(rawEntries[index]);
      const info = asRecord(entry['info']);
      const type = aegisAuthenticatorType(entry['type']);
      const account = createAuthenticator(type);
      const name = stringValue(entry['name']).trim();
      const issuer = stringValue(entry['issuer']).trim();
      account.issuer = issuer.length > 0 ? issuer : name;
      account.username = issuer.length > 0 ? name : '';
      const secret = stringValue(info['secret']);
      account.secret = type === 'mOTP' ? bytesToHex(toBase32Bytes(secret)) : secret;
      account.algorithm = aegisAlgorithm(info['algo'], type);
      account.digits = numberValue(info['digits'], account.digits);
      account.period = numberValue(info['period'], account.period);
      account.counter = numberValue(info['counter'], 0);
      account.pin = stringValue(info['pin']);
      account.icon = stringValue(entry['icon']);
      addImportedAuthenticator(result, account, stringValue(entry['group']));
    } catch (error) {
      result.failures.push(`Entry ${index + 1}: ${errorText(error)}`);
    }
  }
  ensureImportHasAccounts(result);
  return result;
}

async function decryptAegisDatabase(root: Record<string, Object>, encryptedDatabase: string,
  password: string): Promise<Record<string, Object>> {
  requireSymmetricEncryption();
  const header = asRecord(root['header']);
  const headerParams = asRecord(header['params']);
  const slots = header['slots'];
  if (!Array.isArray(slots)) {
    throw new Error('The Aegis backup does not contain password slots.');
  }
  const slot = (slots as Array<Object>).map((value) => asRecord(value))
    .find((value) => {
      const type = stringValue(value['type']).toLocaleLowerCase();
      return type === '1' || type === 'password';
    });
  if (slot === undefined) {
    throw new Error('The Aegis backup does not contain a password slot.');
  }
  const keyParams = asRecord(slot['key_params']);
  const salt = decodeHex(stringValue(slot['salt']));
  const scryptKey = await deriveScrypt(password, salt, numberValue(slot['n'], 0),
    numberValue(slot['r'], 0), numberValue(slot['p'], 0), 32);
  let masterKey: Uint8Array;
  try {
    masterKey = await decryptAesGcm(scryptKey, decodeHex(stringValue(keyParams['nonce'])),
      decodeHex(stringValue(slot['key'])), decodeHex(stringValue(keyParams['tag'])));
  } catch {
    throw new ImportPasswordRequiredError('The Aegis password is incorrect or the file is damaged.');
  } finally {
    scryptKey.fill(0);
  }
  try {
    const cleartext = await decryptAesGcm(masterKey, decodeHex(stringValue(headerParams['nonce'])),
      BASE64.decodeSync(encryptedDatabase), decodeHex(stringValue(headerParams['tag'])));
    try {
      const parsed = JSON.parse(TEXT_DECODER.decodeToString(cleartext)) as Object;
      return asRecord(parsed);
    } finally {
      cleartext.fill(0);
    }
  } catch (error) {
    if (error instanceof ImportPasswordRequiredError) {
      throw error;
    }
    throw new ImportPasswordRequiredError('The Aegis password is incorrect or the backup is damaged.');
  } finally {
    masterKey.fill(0);
  }
}

export async function convertTwoFas(data: Uint8Array, password: string): Promise<ExternalImportResult> {
  const root = parseJsonObject(data, '2FAS');
  let rawServices = root['services'];
  if (typeof root['servicesEncrypted'] === 'string') {
    if (password.length === 0) {
      throw new ImportPasswordRequiredError();
    }
    requireSymmetricEncryption();
    const parts = stringValue(root['servicesEncrypted']).split(':');
    if (parts.length !== 3) {
      throw new Error('The encrypted 2FAS backup has an invalid format.');
    }
    const ciphertext = BASE64.decodeSync(parts[0]);
    const salt = BASE64.decodeSync(parts[1]);
    const iv = BASE64.decodeSync(parts[2]);
    const key = await derivePbkdf2(password, salt, 10_000, 32, 'SHA256');
    let cleartext: Uint8Array;
    try {
      cleartext = await decryptAesGcm(key, iv, ciphertext, EMPTY_BYTES);
    } catch {
      throw new ImportPasswordRequiredError('The 2FAS password is incorrect or the file is damaged.');
    } finally {
      key.fill(0);
    }
    try {
      rawServices = JSON.parse(TEXT_DECODER.decodeToString(cleartext)) as Object;
    } finally {
      cleartext.fill(0);
    }
  }
  if (!Array.isArray(rawServices)) {
    throw new Error('The 2FAS backup does not contain a service list.');
  }
  const groups = new Map<string, string>();
  const rawGroups = root['groups'];
  if (Array.isArray(rawGroups)) {
    for (const rawGroup of rawGroups as Array<Object>) {
      const group = asRecord(rawGroup);
      const id = stringValue(group['id']);
      const name = stringValue(group['name']).trim();
      if (id.length > 0 && name.length > 0) {
        groups.set(id, name);
      }
    }
  }
  const result = emptyImportResult();
  for (let index = 0; index < rawServices.length; index++) {
    try {
      const service = asRecord(rawServices[index]);
      const otp = asRecord(service['otp']);
      const type = authenticatorType(otp['tokenType']);
      const account = createAuthenticator(type);
      const issuer = stringValue(otp['issuer']).trim();
      const username = stringValue(otp['account']).trim();
      const serviceName = stringValue(service['name']).trim();
      account.issuer = issuer.length > 0 ? issuer : username.length > 0 ? username : serviceName;
      account.username = issuer.length > 0 ? username : '';
      account.secret = stringValue(service['secret']);
      account.algorithm = otpAlgorithm(otp['algorithm']);
      const digits = numberValue(otp['digits'], account.digits);
      const period = numberValue(otp['period'], account.period);
      account.digits = digits > 0 ? digits : account.digits;
      account.period = period > 0 ? period : account.period;
      account.counter = numberValue(otp['counter'], 0);
      const group = groups.get(stringValue(service['groupId'])) ?? '';
      addImportedAuthenticator(result, account, group);
    } catch (error) {
      result.failures.push(`Service ${index + 1}: ${errorText(error)}`);
    }
  }
  ensureImportHasAccounts(result);
  return result;
}

