import { AuthenticatorRecord, AuthenticatorType, categoryIdForName, emptyVault, OtpAlgorithm, utf8Bytes, validateAuthenticator, VaultData } from './otp';
import { iconKeyForIssuer } from './iconresolver';
import { ExternalImportResult } from './importTypes';
import util from '@ohos.util';

export const TEXT_DECODER = new util.TextDecoder('utf-8');
export const BASE64 = new util.Base64Helper();
export const EMPTY_BYTES = new Uint8Array(0);

export function emptyImportResult(): ExternalImportResult {
  return { vault: emptyVault(), failures: [] };
}

export function addImportedAuthenticator(result: ExternalImportResult, account: AuthenticatorRecord,
  categoryName: string = ''): void {
  const issuer = account.issuer.trim();
  account.issuer = issuer.substring(0, 32);
  account.username = account.username.trim().substring(0, 40);
  if (account.icon.length === 0) {
    account.icon = iconKeyForIssuer(account.issuer);
  }
  if (categoryName.trim().length > 0) {
    const name = categoryName.trim();
    let category = result.vault.categories.find((item) => item.name.toLocaleLowerCase() === name.toLocaleLowerCase());
    if (category === undefined) {
      category = { id: categoryIdForName(name), name, ranking: result.vault.categories.length };
      result.vault.categories.push(category);
    }
    account.categoryId = category.id;
  }
  account.ranking = result.vault.authenticators.length;
  result.vault.authenticators.push(validateAuthenticator(account));
}

export function ensureImportHasAccounts(result: ExternalImportResult): void {
  if (result.vault.authenticators.length === 0) {
    if (result.failures.length > 0) {
      throw new Error(result.failures.join('\n'));
    }
    throw new Error('The selected file does not contain supported authenticator accounts.');
  }
}

export function parseJsonObject(data: Uint8Array, name: string): Record<string, Object> {
  const parsed = JSON.parse(TEXT_DECODER.decodeToString(data).replace(/^\uFEFF/, '')) as Object;
  if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
    throw new Error(`The ${name} backup is not a JSON object.`);
  }
  return parsed as Record<string, Object>;
}

export function asRecord(value: Object | undefined): Record<string, Object> {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) {
    throw new Error('The backup contains an invalid entry.');
  }
  return value as Record<string, Object>;
}

export function stringValue(value: Object | undefined): string {
  return value === undefined || value === null ? '' : String(value);
}

export function numberValue(value: Object | undefined, defaultValue: number): number {
  if (value === undefined || value === null || value === '') {
    return defaultValue;
  }
  const result = Number(value);
  return Number.isFinite(result) ? result : defaultValue;
}

export function authenticatorType(value: Object | undefined): AuthenticatorType {
  const type = String(value).toLocaleUpperCase();
  if (type === 'HOTP') {
    return 'HOTP';
  }
  if (type === 'TOTP') {
    return 'TOTP';
  }
  if (type === 'STEAM') {
    return 'Steam';
  }
  throw new Error(`Unsupported authenticator type: ${type}.`);
}

export function otpAlgorithm(value: Object | undefined): OtpAlgorithm {
  const rawAlgorithm = stringValue(value).trim();
  if (rawAlgorithm.length === 0) {
    return 'SHA1';
  }
  const algorithm = rawAlgorithm.toLocaleUpperCase().replace(/[-_]/g, '');
  if (algorithm === 'SHA256') {
    return 'SHA256';
  }
  if (algorithm === 'SHA512') {
    return 'SHA512';
  }
  if (algorithm === 'SHA1') {
    return 'SHA1';
  }
  throw new Error(`Unsupported OTP hash algorithm: ${rawAlgorithm}.`);
}

export function base32Encode(bytes: Uint8Array): string {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  let accumulator = 0;
  let bitCount = 0;
  let result = '';
  for (const byte of bytes) {
    accumulator = (accumulator << 8) | byte;
    bitCount += 8;
    while (bitCount >= 5) {
      bitCount -= 5;
      result += alphabet.charAt((accumulator >> bitCount) & 0x1f);
    }
  }
  if (bitCount > 0) {
    result += alphabet.charAt((accumulator << (5 - bitCount)) & 0x1f);
  }
  return result;
}

export function looksLikeJson(data: Uint8Array): boolean {
  let index = 0;
  if (data.length >= 3 && data[0] === 0xef && data[1] === 0xbb && data[2] === 0xbf) {
    index = 3;
  }
  while (index < data.length) {
    const byte = data[index];
    if (byte === 0x20 || byte === 0x09 || byte === 0x0a || byte === 0x0d) {
      index++;
    } else {
      return byte === 0x7b || byte === 0x5b;
    }
  }
  return false;
}

export function readUint32(data: Uint8Array, offset: number): number {
  const first = data[offset];
  const second = data[offset + 1];
  const third = data[offset + 2];
  const fourth = data[offset + 3];
  if (first === undefined || second === undefined || third === undefined || fourth === undefined) {
    throw new Error('The encrypted backup header is incomplete.');
  }
  return first * 0x1000000 + second * 0x10000 + third * 0x100 + fourth;
}

export function parseJsonArray(data: Uint8Array, name: string): Array<Object> {
  const parsed = JSON.parse(TEXT_DECODER.decodeToString(data).replace(/^\uFEFF/, '')) as Object;
  if (!Array.isArray(parsed)) {
    throw new Error(`The ${name} backup does not contain a token list.`);
  }
  return parsed as Array<Object>;
}

export function decodeHex(value: string): Uint8Array {
  const text = value.trim().replace(/^0x/i, '');
  if (text.length === 0 || text.length % 2 !== 0 || !/^[0-9a-f]+$/i.test(text)) {
    throw new Error('The backup contains invalid hexadecimal data.');
  }
  const result = new Uint8Array(text.length / 2);
  for (let index = 0; index < result.length; index++) {
    result[index] = Number.parseInt(text.substring(index * 2, index * 2 + 2), 16);
  }
  return result;
}

export function bytesToHex(data: Uint8Array): string {
  let result = '';
  for (const byte of data) {
    result += byte.toString(16).padStart(2, '0');
  }
  return result;
}

export function concatBytes(left: Uint8Array, right: Uint8Array): Uint8Array {
  const result = new Uint8Array(left.length + right.length);
  result.set(left);
  result.set(right, left.length);
  return result;
}

export function constantTimeEqual(left: Uint8Array, right: Uint8Array): boolean {
  if (left.length !== right.length) {
    return false;
  }
  let difference = 0;
  for (let index = 0; index < left.length; index++) {
    difference |= left[index] ^ right[index];
  }
  return difference === 0;
}

export function aegisAuthenticatorType(value: Object | undefined): AuthenticatorType {
  const type = String(value).toLocaleLowerCase();
  if (type === 'totp') return 'TOTP';
  if (type === 'hotp') return 'HOTP';
  if (type === 'steam') return 'Steam';
  if (type === 'motp') return 'mOTP';
  if (type === 'yandex') return 'Yandex';
  throw new Error(`Unsupported Aegis authenticator type: ${type}.`);
}

export function aegisAlgorithm(value: Object | undefined, type: AuthenticatorType): OtpAlgorithm {
  const algorithm = stringValue(value).toLocaleUpperCase();
  if (algorithm === 'MD5' && type === 'mOTP') {
    return 'SHA1';
  }
  if (algorithm === 'SHA1' || algorithm === 'SHA256' || algorithm === 'SHA512') {
    return algorithm;
  }
  throw new Error(`Unsupported Aegis hash algorithm: ${algorithm}.`);
}

export function errorText(error: Object): string {
  return error instanceof Error && error.message.length > 0 ? error.message : 'Unsupported authenticator entry.';
}
