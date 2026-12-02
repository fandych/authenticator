import { hmac } from '@noble/hashes/hmac.js';
import { md5, sha1 } from '@noble/hashes/legacy.js';
import { sha256, sha512 } from '@noble/hashes/sha2.js';
import { AuthenticatorRecord, AuthenticatorType, OtpAlgorithm, bytesToHex, utf8Bytes } from './otpTypes';

export function normaliseSecret(type: AuthenticatorType, secret: string): string {
  const value = secret.trim().replace(/[\s-]/g, '');
  if (type === 'mOTP') {
    const normalised = value.toLowerCase();
    if (!/^[0-9a-f]{16,}$/.test(normalised)) {
      throw new Error('mOTP secrets must contain at least 16 hexadecimal characters.');
    }
    return normalised;
  }

  const normalised = value.toUpperCase().replace(/=+$/g, '');
  if (!/^[A-Z2-7]+$/.test(normalised)) {
    throw new Error('The secret must be a valid Base32 value.');
  }
  const decoded = decodeBase32(normalised);
  if (type === 'Yandex' && decoded.length < 16) {
    throw new Error('Yandex secrets must contain at least 16 bytes.');
  }
  if (decoded.length === 0) {
    throw new Error('The secret cannot be empty.');
  }
  return normalised;
}

export function computeOtp(record: AuthenticatorRecord, nowSeconds: number = Math.floor(Date.now() / 1000)): string {
  const secret = normaliseSecret(record.type, record.secret);
  if (record.type === 'mOTP') {
    const timeOffset = Math.floor(nowSeconds / 30) * 30;
    return computeMotp(secret, record.pin, timeOffset);
  }

  if (record.type === 'Yandex') {
    const keyMaterial = decodeBase32(secret).slice(0, 16);
    const pinAndKey = concatBytes(utf8Bytes(record.pin), keyMaterial);
    const keyDigest = sha256(pinAndKey) as Uint8Array;
    const key = keyDigest[0] === 0 ? keyDigest.slice(1) : keyDigest;
    const digest = hmac(sha256, key, counterBytes(Math.floor(nowSeconds / 30))) as Uint8Array;
    const offset = digest[digest.length - 1] & 0x0f;
    let material = 0;
    const modulus = 208827064576;
    for (let index = 0; index < 8; index++) {
      const byte = index === 0 ? digest[offset] & 0x7f : digest[offset + index];
      material = (material * 256 + byte) % modulus;
    }
    return encodeAlphabet(material, 8, 'abcdefghijklmnopqrstuvwxyz');
  }

  const period = record.type === 'Steam' ? 30 : record.type === 'HOTP' ? 1 : record.period;
  const counter = record.type === 'HOTP'
    ? record.counter
    : Math.floor(nowSeconds / period);
  const secretBytes = decodeBase32(secret);
  const message = counterBytes(counter);
  const digest = hmacFor(record.algorithm, secretBytes, message);
  const offset = digest[digest.length - 1] & 0x0f;
  const material = ((digest[offset] & 0x7f) << 24) |
    (digest[offset + 1] << 16) |
    (digest[offset + 2] << 8) |
    digest[offset + 3];
  const positiveMaterial = material >>> 0;

  if (record.type === 'Steam') {
    return encodeAlphabet(positiveMaterial % 26, 5, '23456789BCDFGHJKMNPQRTVWXY', true, positiveMaterial);
  }
  return String(positiveMaterial % (10 ** record.digits)).padStart(record.digits, '0');
}

export function computeMotp(secret: string, pin: string, counter: number): string {
  const digest = md5(utf8Bytes(`${Math.floor(counter / 10)}${secret}${pin}`)) as Uint8Array;
  return bytesToHex(digest).substring(0, 6);
}

export function toBase32Bytes(secret: string): Uint8Array {
  return decodeBase32(secret);
}

function hmacFor(algorithm: OtpAlgorithm, key: Uint8Array, message: Uint8Array): Uint8Array {
  if (algorithm === 'SHA256') {
    return hmac(sha256, key, message) as Uint8Array;
  }
  if (algorithm === 'SHA512') {
    return hmac(sha512, key, message) as Uint8Array;
  }
  return hmac(sha1, key, message) as Uint8Array;
}

function decodeBase32(value: string): Uint8Array {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  const bytes: Array<number> = [];
  let accumulator = 0;
  let bits = 0;
  for (const character of value) {
    const digit = alphabet.indexOf(character);
    if (digit < 0) {
      throw new Error('The secret must be a valid Base32 value.');
    }
    accumulator = (accumulator << 5) | digit;
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      bytes.push((accumulator >> bits) & 0xff);
    }
  }
  return new Uint8Array(bytes);
}

function counterBytes(counter: number): Uint8Array {
  if (!Number.isFinite(counter) || counter < 0 || !Number.isInteger(counter)) {
    throw new Error('The OTP counter is invalid.');
  }
  const bytes = new Uint8Array(8);
  let remaining = counter;
  for (let index = 7; index >= 0; index--) {
    bytes[index] = remaining % 256;
    remaining = Math.floor(remaining / 256);
  }
  return bytes;
}

function encodeAlphabet(value: number, length: number, alphabet: string, steam: boolean = false,
  steamMaterial: number = value): string {
  let material = steam ? steamMaterial : value;
  let result = '';
  for (let index = 0; index < length; index++) {
    result += alphabet[material % alphabet.length];
    material = Math.floor(material / alphabet.length);
  }
  return steam ? result : result.split('').reverse().join('');
}

function concatBytes(left: Uint8Array, right: Uint8Array): Uint8Array {
  const result = new Uint8Array(left.length + right.length);
  result.set(left);
  result.set(right, left.length);
  return result;
}

