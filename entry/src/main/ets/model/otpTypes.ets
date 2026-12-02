import util from '@ohos.util';

export type AuthenticatorType = 'TOTP' | 'HOTP' | 'mOTP' | 'Steam' | 'Yandex';
export type OtpAlgorithm = 'SHA1' | 'SHA256' | 'SHA512';

export interface AuthenticatorRecord {
  id: string;
  type: AuthenticatorType;
  issuer: string;
  username: string;
  secret: string;
  pin: string;
  algorithm: OtpAlgorithm;
  digits: number;
  period: number;
  counter: number;
  icon: string;
  categoryId: string;
  ranking: number;
  copyCount: number;
}

export interface AuthenticatorPatch {
  type?: AuthenticatorType;
  issuer?: string;
  username?: string;
  secret?: string;
  pin?: string;
  algorithm?: OtpAlgorithm;
  digits?: number;
  period?: number;
  counter?: number;
  icon?: string;
  categoryId?: string;
  ranking?: number;
  copyCount?: number;
}

export interface AuthenticatorCategory {
  id: string;
  name: string;
  ranking: number;
}

export interface CustomIcon {
  id: string;
  data: string;
}

export interface VaultData {
  authenticators: Array<AuthenticatorRecord>;
  categories: Array<AuthenticatorCategory>;
  customIcons: Array<CustomIcon>;
}

export interface ParsedOtpUri {
  authenticator: AuthenticatorRecord;
  pinRequiredLength: number;
}

const TEXT_ENCODER = new util.TextEncoder();

export function utf8Bytes(value: string): Uint8Array {
  return TEXT_ENCODER.encodeInto(value);
}

export function bytesToHex(bytes: Uint8Array): string {
  let result = '';
  for (const byte of bytes) {
    result += byte.toString(16).padStart(2, '0');
  }
  return result;
}

