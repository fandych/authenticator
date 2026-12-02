import { ImportPasswordRequiredError, ExternalImportResult } from './importTypes';
import { BASE64, TEXT_DECODER, addImportedAuthenticator, asRecord, concatBytes, constantTimeEqual,
  decodeHex, emptyImportResult, ensureImportHasAccounts, errorText, looksLikeJson, numberValue,
  parseJsonObject, stringValue } from './importCommon';
import { decryptAesCbc, decryptXChaCha20Poly1305, deriveArgon2id, derivePbkdf2 } from './importCrypto';
import { convertUriList } from './importPlainFormats';
import { AuthenticatorRecord, createAuthenticator, parseOtpUri, utf8Bytes } from './otp';
import { hkdf } from '@noble/hashes/hkdf.js';
import { hmac } from '@noble/hashes/hmac.js';
import { sha256 } from '@noble/hashes/sha2.js';
import { requireSymmetricEncryption } from './cryptoCapabilities';

export async function convertBitwarden(data: Uint8Array, password: string): Promise<ExternalImportResult> {
  let root = parseJsonObject(data, 'Bitwarden');
  if (root['encrypted'] === true) {
    if (root['passwordProtected'] !== true) {
      throw new Error('Bitwarden account-restricted exports are not supported.');
    }
    if (password.length === 0) {
      throw new ImportPasswordRequiredError();
    }
    requireSymmetricEncryption();
    const saltText = stringValue(root['salt']);
    const saltBytes = utf8Bytes(saltText);
    const kdfType = numberValue(root['kdfType'], -1);
    let key: Uint8Array;
    if (kdfType === 0) {
      key = await derivePbkdf2(password, saltBytes, numberValue(root['kdfIterations'], 0), 32, 'SHA256');
    } else if (kdfType === 1) {
      const salt = sha256(saltBytes) as Uint8Array;
      key = await deriveArgon2id(password, salt, numberValue(root['kdfIterations'], 0),
        numberValue(root['kdfMemory'], 64) * 1024, numberValue(root['kdfParallelism'], 4));
      salt.fill(0);
    } else {
      throw new Error('This Bitwarden key-derivation mode is not supported.');
    }
    try {
      const dataField = stringValue(root['data']);
      const separator = dataField.indexOf('.');
      if (separator <= 0) {
        throw new Error('The encrypted Bitwarden export has an invalid data field.');
      }
      const parts = dataField.substring(separator + 1).split('|');
      if (parts.length !== 3) {
        throw new Error('The encrypted Bitwarden export has an invalid data field.');
      }
      const iv = BASE64.decodeSync(parts[0]);
      const ciphertext = BASE64.decodeSync(parts[1]);
      const expectedMac = BASE64.decodeSync(parts[2]);
      const encKey = hkdf(sha256, key, undefined, utf8Bytes('enc'), 32) as Uint8Array;
      const macKey = hkdf(sha256, key, undefined, utf8Bytes('mac'), 32) as Uint8Array;
      const actualMac = hmac(sha256, macKey, concatBytes(iv, ciphertext)) as Uint8Array;
      if (!constantTimeEqual(actualMac, expectedMac)) {
        throw new ImportPasswordRequiredError('The Bitwarden password is incorrect or the export is damaged.');
      }
      const cleartext = await decryptAesCbc(encKey, iv, ciphertext);
      try {
        root = parseJsonObject(cleartext, 'Bitwarden decrypted');
      } finally {
        cleartext.fill(0);
        encKey.fill(0);
        macKey.fill(0);
        actualMac.fill(0);
        expectedMac.fill(0);
      }
    } catch (error) {
      if (error instanceof ImportPasswordRequiredError) {
        throw error;
      }
      throw new ImportPasswordRequiredError('The Bitwarden password is incorrect or the export is damaged.');
    } finally {
      key.fill(0);
      saltBytes.fill(0);
    }
  }
  return convertBitwardenVault(root);
}

function convertBitwardenVault(root: Record<string, Object>): ExternalImportResult {
  const rawItems = root['items'];
  if (!Array.isArray(rawItems)) {
    throw new Error('The Bitwarden export does not contain a vault item list.');
  }
  const folders = new Map<string, string>();
  const rawFolders = root['folders'];
  if (Array.isArray(rawFolders)) {
    for (const rawFolder of rawFolders as Array<Object>) {
      const folder = asRecord(rawFolder);
      const id = stringValue(folder['id']);
      const name = stringValue(folder['name']).trim();
      if (id.length > 0 && name.length > 0) {
        folders.set(id, name);
      }
    }
  }
  const result = emptyImportResult();
  const items = rawItems as Array<Object>;
  for (let index = 0; index < items.length; index++) {
    try {
      const item = asRecord(items[index]);
      const itemType = stringValue(item['type']).toLocaleLowerCase();
      if (itemType !== '1' && itemType !== 'login') {
        continue;
      }
      const login = asRecord(item['login']);
      const totp = stringValue(login['totp']);
      if (totp.length === 0) {
        continue;
      }
      let account: AuthenticatorRecord;
      if (totp.toLocaleLowerCase().startsWith('otpauth://')) {
        account = parseOtpUri(totp).authenticator;
      } else if (totp.toLocaleLowerCase().startsWith('steam://')) {
        account = createAuthenticator('Steam');
        account.secret = totp.substring('steam://'.length);
      } else {
        account = createAuthenticator('TOTP');
        account.secret = totp;
      }
      const name = stringValue(item['name']).trim();
      const username = stringValue(login['username']).trim();
      if (name.length > 0) {
        account.issuer = name;
      }
      if (username.length > 0) {
        account.username = username;
      }
      addImportedAuthenticator(result, account, folders.get(stringValue(item['folderId'])) ?? '');
    } catch (error) {
      result.failures.push(`Item ${index + 1}: ${errorText(error)}`);
    }
  }
  ensureImportHasAccounts(result);
  return result;
}

export async function convertEnte(data: Uint8Array, password: string): Promise<ExternalImportResult> {
  if (!looksLikeJson(data)) {
    return convertUriList(data);
  }
  const root = parseJsonObject(data, 'Ente Auth');
  if (numberValue(root['version'], 0) !== 1) {
    throw new Error('This Ente Auth backup version is not supported.');
  }
  if (password.length === 0) {
    throw new ImportPasswordRequiredError();
  }
  const kdfParams = asRecord(root['kdfParams']);
  const salt = BASE64.decodeSync(stringValue(kdfParams['salt']));
  const memLimit = numberValue(kdfParams['memLimit'], 0);
  const opsLimit = numberValue(kdfParams['opsLimit'], 0);
  const memoryKiB = Math.floor(memLimit / 1024);
  let key: Uint8Array;
  try {
    key = await deriveArgon2id(password, salt, opsLimit, memoryKiB, 1);
  } finally {
    salt.fill(0);
  }
  let cleartext: Uint8Array;
  try {
    const nonce = BASE64.decodeSync(stringValue(root['encryptionNonce']));
    const encrypted = BASE64.decodeSync(stringValue(root['encryptedData']));
    cleartext = await decryptXChaCha20Poly1305(key, nonce, encrypted);
  } catch {
    key.fill(0);
    throw new ImportPasswordRequiredError('The Ente Auth password is incorrect or the backup is damaged.');
  }
  key.fill(0);
  try {
    return convertUriList(utf8Bytes(TEXT_DECODER.decodeToString(cleartext)));
  } finally {
    cleartext.fill(0);
  }
}

