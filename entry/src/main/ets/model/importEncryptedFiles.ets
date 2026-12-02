import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { fileIo } from '@kit.CoreFileKit';
import { ImportPasswordRequiredError, ExternalImportResult } from './importTypes';
import { BASE64, TEXT_DECODER, addImportedAuthenticator, asRecord, base32Encode, decodeHex, emptyImportResult,
  ensureImportHasAccounts, errorText, numberValue, otpAlgorithm, stringValue } from './importCommon';
import { AuthenticatorType, createAuthenticator, utf8Bytes } from './otp';
import { requireSymmetricEncryption } from './cryptoCapabilities';
import { sha256 } from '@noble/hashes/sha2.js';
import { decryptAesCbc } from './importCrypto';

function readColumnString(rows: relationalStore.ResultSet, index: number): string {
  try {
    return index < 0 ? '' : rows.getString(index);
  } catch (error) {
    throw new Error(`Unable to read a database column: ${errorText(error)}`);
  }
}

export async function convertTotpAuthenticator(data: Uint8Array, password: string): Promise<ExternalImportResult> {
  if (password.length === 0) {
    throw new ImportPasswordRequiredError();
  }
  requireSymmetricEncryption();
  const encoded = TEXT_DECODER.decodeToString(data).trim();
  const encrypted = BASE64.decodeSync(encoded);
  const key = sha256(utf8Bytes(password)) as Uint8Array;
  let cleartext: Uint8Array;
  try {
    cleartext = await decryptAesCbc(key, new Uint8Array(16), encrypted);
  } catch {
    throw new ImportPasswordRequiredError('The TOTP Authenticator password is incorrect or the file is damaged.');
  } finally {
    key.fill(0);
    encrypted.fill(0);
  }
  let text = TEXT_DECODER.decodeToString(cleartext);
  cleartext.fill(0);
  if (text.length < 2) {
    throw new Error('The TOTP Authenticator backup is incomplete.');
  }
  text = text.substring(2);
  const lastArrayEnd = text.lastIndexOf(']');
  if (lastArrayEnd < 0) {
    throw new Error('The TOTP Authenticator backup does not contain an account list.');
  }
  text = text.substring(0, lastArrayEnd + 1).replace(/\\"/g, '"');
  const parsed = JSON.parse(text) as Object;
  if (!Array.isArray(parsed)) {
    throw new Error('The TOTP Authenticator backup does not contain an account list.');
  }
  const result = emptyImportResult();
  const accounts = parsed as Array<Object>;
  for (let index = 0; index < accounts.length; index++) {
    try {
      const source = asRecord(accounts[index]);
      if (numberValue(source['base'], 16) !== 16) {
        throw new Error('Only hexadecimal secrets are supported.');
      }
      const account = createAuthenticator('TOTP');
      const name = stringValue(source['name']).trim();
      const issuer = stringValue(source['issuer']).trim();
      account.issuer = issuer.length > 0 ? issuer : name;
      account.username = issuer.length > 0 ? name : '';
      account.secret = base32Encode(decodeHex(stringValue(source['key'])));
      account.digits = numberValue(source['digits'], 6);
      account.period = numberValue(source['period'], 30);
      addImportedAuthenticator(result, account);
    } catch (error) {
      result.failures.push(`Account ${index + 1}: ${errorText(error)}`);
    }
  }
  ensureImportHasAccounts(result);
  return result;
}

export async function convertAuthenticatorPlus(data: Uint8Array, password: string,
  context: common.Context): Promise<ExternalImportResult> {
  if (password.length === 0) {
    throw new ImportPasswordRequiredError();
  }
  const fileName = `authenticator-plus-${Date.now()}-${Math.floor(Math.random() * 1_000_000)}.db`;
  const databaseDirectory = `${context.databaseDir}/rdb`;
  try {
    if (!fileIo.accessSync(databaseDirectory)) {
      fileIo.mkdirSync(databaseDirectory);
    }
  } catch (error) {
    throw new Error(`Unable to prepare the temporary database directory: ${errorText(error)}`);
  }
  const databasePath = `${databaseDirectory}/${fileName}`;
  let temporaryFileCreated = false;
  try {
    const file = fileIo.openSync(databasePath,
      fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
    temporaryFileCreated = true;
    try {
      const buffer = new ArrayBuffer(data.length);
      new Uint8Array(buffer).set(data);
      const bytesWritten = fileIo.writeSync(file.fd, buffer);
      if (bytesWritten !== data.length) {
        throw new Error('The Authenticator Plus database could not be copied completely.');
      }
    } finally {
      fileIo.closeSync(file);
    }
  } catch (error) {
    if (temporaryFileCreated) {
      try {
        fileIo.unlinkSync(databasePath);
      } catch (cleanupError) {
        throw new Error(`Unable to remove the temporary database after ${errorText(error)}: ${errorText(cleanupError)}`);
      }
    }
    if (error instanceof Error) {
      throw error;
    }
    throw new Error(errorText(error));
  }

  let store: relationalStore.RdbStore | null = null;
  const passwordBytes = utf8Bytes(password);
  try {
    const cryptoParam: relationalStore.CryptoParam = {
      encryptionKey: passwordBytes,
      iterationCount: 64000,
      encryptionAlgo: relationalStore.EncryptionAlgo.AES_256_CBC,
      hmacAlgo: relationalStore.HmacAlgo.SHA1,
      kdfAlgo: relationalStore.KdfAlgo.KDF_SHA1,
      cryptoPageSize: 1024
    };
    const config: relationalStore.StoreConfig = {
      name: fileName,
      securityLevel: relationalStore.SecurityLevel.S1,
      encrypt: true,
      cryptoParam
    };
    store = await relationalStore.getRdbStore(context, config);
    const categories = new Map<string, string>();
    const categoryRows = await store.querySql('SELECT name FROM category');
    try {
      const nameIndex = categoryRows.getColumnIndex('name');
      while (categoryRows.goToNextRow()) {
        const name = categoryRows.getString(nameIndex).trim();
        if (name.length > 0) {
          categories.set(name.toLocaleLowerCase(), name);
        }
      }
    } finally {
      categoryRows.close();
    }

    const rows = await store.querySql('SELECT email, secret, counter, type, issuer, original_name, category FROM accounts');
    const result = emptyImportResult();
    try {
      const emailIndex = rows.getColumnIndex('email');
      const secretIndex = rows.getColumnIndex('secret');
      const counterIndex = rows.getColumnIndex('counter');
      const typeIndex = rows.getColumnIndex('type');
      const issuerIndex = rows.getColumnIndex('issuer');
      const originalNameIndex = rows.getColumnIndex('original_name');
      const categoryIndex = rows.getColumnIndex('category');
      let rowNumber = 0;
      while (rows.goToNextRow()) {
        rowNumber++;
        try {
          const typeValue = rows.getLong(typeIndex);
          const type: AuthenticatorType = typeValue === 1 ? 'HOTP' : 'TOTP';
          const account = createAuthenticator(type);
          const originalName = readColumnString(rows, originalNameIndex);
          const email = readColumnString(rows, emailIndex);
          const issuer = readColumnString(rows, issuerIndex);
          account.issuer = typeValue === 2 ? 'Blizzard' :
            issuer.trim().length > 0 ? issuer : originalName.trim().length > 0 ? originalName : email;
          account.username = typeValue === 2 ? '' : issuer.trim().length > 0 ? email : '';
          const secret = readColumnString(rows, secretIndex);
          account.secret = typeValue === 2 ? base32Encode(decodeHex(secret)) : secret;
          account.counter = Math.max(0, rows.getLong(counterIndex));
          if (typeValue === 2) {
            account.digits = 8;
          }
          const categoryValue = readColumnString(rows, categoryIndex).trim();
          const category = categories.get(categoryValue.toLocaleLowerCase()) ?? '';
          addImportedAuthenticator(result, account,
            category === 'All Accounts' ? '' : category);
        } catch (error) {
          result.failures.push(`Account ${rowNumber}: ${errorText(error)}`);
        }
      }
    } finally {
      rows.close();
    }
    ensureImportHasAccounts(result);
    return result;
  } catch (error) {
    if (error instanceof ImportPasswordRequiredError) {
      throw error;
    }
    if (store === null) {
      throw new ImportPasswordRequiredError(
        `The Authenticator Plus password is incorrect or the database format is unsupported: ${errorText(error)}`);
    }
    throw new Error(`The Authenticator Plus database could not be read: ${errorText(error)}`);
  } finally {
    try {
      await store?.close();
    } catch (error) {
      throw new Error(`Unable to close the temporary Authenticator Plus database: ${errorText(error)}`);
    } finally {
      passwordBytes.fill(0);
      try {
        for (const temporaryPath of [databasePath, `${databasePath}-wal`, `${databasePath}-shm`]) {
          if (fileIo.accessSync(temporaryPath)) {
            fileIo.unlinkSync(temporaryPath);
          }
        }
      } catch (error) {
        throw new Error(`Unable to remove temporary Authenticator Plus database files: ${errorText(error)}`);
      }
    }
  }
}

