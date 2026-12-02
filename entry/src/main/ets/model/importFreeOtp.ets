import { ImportPasswordRequiredError, ExternalImportResult } from './importTypes';
import { BASE64, EMPTY_BYTES, TEXT_DECODER, addImportedAuthenticator, asRecord, authenticatorType,
  base32Encode, emptyImportResult, ensureImportHasAccounts, errorText, numberValue, otpAlgorithm,
  readUint32, stringValue } from './importCommon';
import { decryptAesGcm, derivePbkdf2 } from './importCrypto';
import { createAuthenticator, utf8Bytes } from './otp';
import { requireSymmetricEncryption } from './cryptoCapabilities';

interface DerCursor { offset: number; }
interface FreeOtpParameters { iv: Uint8Array; macLength: number; }

export async function convertFreeOtp(data: Uint8Array, password: string): Promise<ExternalImportResult> {
  if (password.length === 0) {
    throw new ImportPasswordRequiredError();
  }
  requireSymmetricEncryption();
  const serialized = parseFreeOtpStringMap(data);
  const masterText = serialized.get('masterKey');
  if (masterText === undefined) {
    throw new Error('The FreeOTP backup does not contain its master key.');
  }
  const master = parseJsonRecord(masterText, 'FreeOTP master key');
  const algorithmName = stringValue(master['mAlgorithm']).toLocaleUpperCase();
  const hash: 'SHA1' | 'SHA512' = algorithmName.endsWith('SHA512') ? 'SHA512' : 'SHA1';
  const salt = BASE64.decodeSync(stringValue(master['mSalt']));
  const iterations = numberValue(master['mIterations'], 0);
  const wrappingKey = await derivePbkdf2(password, salt, iterations, 32, hash);
  salt.fill(0);
  const encryptedMaster = parseJsonRecord(stringValue(master['mEncryptedKey']), 'FreeOTP encrypted master key');
  let masterKey: Uint8Array;
  try {
    masterKey = await decryptFreeOtpValue(encryptedMaster, wrappingKey, stringValue(encryptedMaster['mToken']));
  } catch {
    throw new ImportPasswordRequiredError('The FreeOTP password is incorrect or the backup is damaged.');
  } finally {
    wrappingKey.fill(0);
  }

  const result = emptyImportResult();
  try {
    for (const tokenKey of serialized.keys()) {
      if (!tokenKey.endsWith('-token')) {
        continue;
      }
      try {
        const tokenText = serialized.get(tokenKey) ?? '';
        const token = parseJsonRecord(tokenText, 'FreeOTP token');
        const pairedText = serialized.get(tokenKey.substring(0, tokenKey.length - 6));
        if (pairedText === undefined) {
          throw new Error('The token does not have a matching encrypted key.');
        }
        const paired = parseJsonRecord(pairedText, 'FreeOTP encrypted token key');
        const encryptedSecret = parseJsonRecord(stringValue(paired['key']), 'FreeOTP encrypted secret');
        const secretBytes = await decryptFreeOtpValue(encryptedSecret, masterKey, stringValue(token['mToken']));
        try {
          const textSecret = TEXT_DECODER.decodeToString(secretBytes).trim();
          const secret = /^[A-Z2-7]+=*$/i.test(textSecret) ? textSecret : base32Encode(secretBytes);
          const type = authenticatorType(token['type'] ?? token['mType']);
          const account = createAuthenticator(type);
          const issuer = stringValue(token['issuer'] ?? token['mIssuer']).trim();
          const label = stringValue(token['label'] ?? token['mLabel']).trim();
          account.issuer = issuer.length > 0 ? issuer : label;
          account.username = issuer.length > 0 ? label : '';
          account.secret = secret;
          account.algorithm = otpAlgorithm(token['algorithm'] ?? token['mAlgorithm']);
          account.digits = numberValue(token['digits'] ?? token['mDigits'], account.digits);
          account.period = numberValue(token['period'] ?? token['mPeriod'], account.period);
          account.counter = numberValue(token['counter'] ?? token['mCounter'], 0);
          addImportedAuthenticator(result, account);
        } finally {
          secretBytes.fill(0);
        }
      } catch (error) {
        result.failures.push(`${tokenKey}: ${errorText(error)}`);
      }
    }
  } finally {
    masterKey.fill(0);
  }
  ensureImportHasAccounts(result);
  return result;
}

async function decryptFreeOtpValue(value: Record<string, Object>, key: Uint8Array,
  associatedData: string): Promise<Uint8Array> {
  const cipherName = stringValue(value['mCipher']).toLocaleUpperCase();
  if (!cipherName.includes('GCM')) {
    throw new Error(`Unsupported FreeOTP cipher: ${cipherName}.`);
  }
  const parameters = parseFreeOtpParameters(stringValue(value['mParameters']));
  const encrypted = BASE64.decodeSync(stringValue(value['mCipherText']));
  if (encrypted.length < parameters.macLength) {
    throw new Error('The FreeOTP encrypted value is incomplete.');
  }
  const ciphertext = encrypted.subarray(0, encrypted.length - parameters.macLength);
  const tag = encrypted.subarray(encrypted.length - parameters.macLength);
  try {
    return await decryptAesGcm(key, parameters.iv, ciphertext, tag,
      utf8Bytes(associatedData));
  } finally {
    encrypted.fill(0);
  }
}

function parseFreeOtpParameters(value: string): FreeOtpParameters {
  const data = BASE64.decodeSync(value);
  const cursor: DerCursor = { offset: 0 };
  if (data[cursor.offset] !== 0x30) {
    throw new Error('The FreeOTP cipher parameters are not a DER sequence.');
  }
  cursor.offset++;
  const sequenceLength = readDerLength(data, cursor);
  if (cursor.offset + sequenceLength > data.length || data[cursor.offset] !== 0x04) {
    throw new Error('The FreeOTP cipher parameters contain an invalid IV.');
  }
  cursor.offset++;
  const ivLength = readDerLength(data, cursor);
  const iv = data.subarray(cursor.offset, cursor.offset + ivLength);
  cursor.offset += ivLength;
  if (data[cursor.offset] !== 0x02) {
    throw new Error('The FreeOTP cipher parameters contain an invalid MAC length.');
  }
  cursor.offset++;
  const integerLength = readDerLength(data, cursor);
  if (integerLength < 1 || integerLength > 4 || cursor.offset + integerLength > data.length) {
    throw new Error('The FreeOTP cipher parameters contain an invalid MAC length.');
  }
  let macBits = 0;
  for (let index = 0; index < integerLength; index++) {
    macBits = (macBits * 256) + data[cursor.offset + index];
  }
  const tagLength = macBits / 8;
  if (!Number.isInteger(tagLength) || tagLength < 4 || tagLength > 16) {
    throw new Error('The FreeOTP cipher parameters specify an unsupported MAC length.');
  }
  return { iv, macLength: tagLength };
}

function parseFreeOtpStringMap(data: Uint8Array): Map<string, string> {
  const values: Array<string> = [];
  let offset = 0;
  while (offset < data.length) {
    const tag = data[offset];
    if (tag === 0x74) {
      if (offset + 3 > data.length) {
        throw new Error('The FreeOTP serialized backup is truncated.');
      }
      const length = (data[offset + 1] << 8) | data[offset + 2];
      offset += 3;
      if (offset + length > data.length) {
        throw new Error('The FreeOTP serialized string is truncated.');
      }
      values.push(decodeModifiedUtf8(data.subarray(offset, offset + length)));
      offset += length;
    } else if (tag === 0x77) {
      if (offset + 2 > data.length) {
        throw new Error('The FreeOTP serialized backup is truncated.');
      }
      offset += 2 + data[offset + 1];
    } else if (tag === 0x7a) {
      if (offset + 5 > data.length) {
        throw new Error('The FreeOTP serialized backup is truncated.');
      }
      const length = readUint32(data, offset + 1);
      offset += 5 + length;
    } else if (tag === 0x7c) {
      if (offset + 9 > data.length) {
        throw new Error('The FreeOTP serialized backup is truncated.');
      }
      const length = readUint32(data, offset + 5);
      offset += 9 + length;
    } else {
      offset++;
    }
  }
  if (values.length < 2) {
    throw new Error('The selected file is not a supported FreeOTP backup.');
  }
  const entries = new Map<string, string>();
  for (let index = 0; index + 1 < values.length; index += 2) {
    entries.set(values[index], values[index + 1]);
  }
  return entries;
}

function decodeModifiedUtf8(data: Uint8Array): string {
  let result = '';
  for (let index = 0; index < data.length;) {
    const first = data[index];
    if (first < 0x80) {
      result += String.fromCharCode(first);
      index++;
    } else if ((first & 0xe0) === 0xc0 && index + 1 < data.length) {
      result += String.fromCharCode(((first & 0x1f) << 6) | (data[index + 1] & 0x3f));
      index += 2;
    } else if ((first & 0xf0) === 0xe0 && index + 2 < data.length) {
      result += String.fromCharCode(((first & 0x0f) << 12) | ((data[index + 1] & 0x3f) << 6) |
        (data[index + 2] & 0x3f));
      index += 3;
    } else {
      throw new Error('The FreeOTP backup contains an invalid Java UTF string.');
    }
  }
  return result;
}

function parseJsonRecord(value: string, name: string): Record<string, Object> {
  const parsed = JSON.parse(value) as Object;
  if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
    throw new Error(`The ${name} is invalid.`);
  }
  return parsed as Record<string, Object>;
}

function readDerLength(data: Uint8Array, cursor: DerCursor): number {
  const first = data[cursor.offset];
  if (first === undefined) {
    throw new Error('The FreeOTP DER parameters are truncated.');
  }
  cursor.offset++;
  if ((first & 0x80) === 0) {
    return first;
  }
  const byteCount = first & 0x7f;
  if (byteCount < 1 || byteCount > 4 || cursor.offset + byteCount > data.length) {
    throw new Error('The FreeOTP DER parameters contain an invalid length.');
  }
  let length = 0;
  for (let index = 0; index < byteCount; index++) {
    length = length * 256 + data[cursor.offset + index];
  }
  cursor.offset += byteCount;
  return length;
}

