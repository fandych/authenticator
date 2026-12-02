import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { taskpool } from '@kit.ArkTS';
import { argon2id, type ArgonOpts } from '@noble/hashes/argon2.js';
import { hkdf } from '@noble/hashes/hkdf.js';
import { hmac } from '@noble/hashes/hmac.js';
import { sha256 } from '@noble/hashes/sha2.js';
import { ohosArgon2 } from 'kdbxweb/src/main/ets/crypto/argon2-rs';
import { requireKeyDerivation, requireSymmetricEncryption } from './cryptoCapabilities';
import { xchacha20poly1305 } from './noble-ciphers/chacha.js';
import { utf8Bytes } from './otp';
import { EMPTY_BYTES, errorText } from './importCommon';

export async function derivePbkdf2(password: string, salt: Uint8Array, iterations: number, keySize: number,
  hash: 'SHA1' | 'SHA256' | 'SHA512'): Promise<Uint8Array> {
  if (!Number.isInteger(iterations) || iterations < 1 || iterations > 10_000_000 ||
    !Number.isInteger(keySize) || keySize < 1 || keySize > 64) {
    throw new Error('The backup contains unsafe key derivation parameters.');
  }
  requireKeyDerivation();
  try {
    const kdf = cryptoFramework.createKdf(`PBKDF2|${hash}`);
    const spec: cryptoFramework.PBKDF2Spec = {
      algName: 'PBKDF2',
      password,
      salt,
      iterations,
      keySize
    };
    const result = await kdf.generateSecret(spec);
    return result.data;
  } catch (error) {
    throw new Error(`Unable to derive the import key with PBKDF2: ${errorText(error)}`);
  }
}

@Concurrent
export function deriveImportArgon2Task(passwordBuffer: ArrayBuffer, saltBuffer: ArrayBuffer, iterations: number,
  memoryKiB: number, parallelism: number): ArrayBuffer {
  const passwordBytes = new Uint8Array(passwordBuffer);
  const saltBytes = new Uint8Array(saltBuffer);
  let derivedKey: Uint8Array | undefined;
  try {
    const options: ArgonOpts = {
      t: iterations,
      m: memoryKiB,
      p: parallelism,
      dkLen: 32
    };
    derivedKey = argon2id(passwordBytes, saltBytes, options) as Uint8Array;
    const result = new Uint8Array(derivedKey.length);
    result.set(derivedKey);
    return result.buffer as ArrayBuffer;
  } finally {
    passwordBytes.fill(0);
    saltBytes.fill(0);
    derivedKey?.fill(0);
  }
}

export async function deriveArgon2id(password: string, salt: Uint8Array, iterations: number,
  memoryKiB: number, parallelism: number): Promise<Uint8Array> {
  if (!Number.isInteger(iterations) || iterations < 1 || iterations > 10 ||
    !Number.isInteger(memoryKiB) || memoryKiB < 8 || memoryKiB > 512 * 1024 ||
    !Number.isInteger(parallelism) || parallelism < 1 || parallelism > 16) {
    throw new Error('The backup contains unsafe Argon2id parameters.');
  }
  const passwordBytes = utf8Bytes(password);
  const passwordBuffer = new ArrayBuffer(passwordBytes.length);
  const saltBuffer = new ArrayBuffer(salt.length);
  new Uint8Array(passwordBuffer).set(passwordBytes);
  new Uint8Array(saltBuffer).set(salt);
  let result: Object | undefined;
  try {
    result = await taskpool.execute(deriveImportArgon2Task, passwordBuffer, saltBuffer,
      iterations, memoryKiB, parallelism);
  } catch (error) {
    throw new Error(`Unable to derive the import key: ${errorText(error)}`);
  } finally {
    passwordBytes.fill(0);
  }
  if (!(result instanceof ArrayBuffer) || result.byteLength !== 32) {
    throw new Error('Argon2id returned an invalid import key.');
  }
  return new Uint8Array(result);
}

export async function deriveScrypt(password: string, salt: Uint8Array, n: number, r: number,
  p: number, keySize: number): Promise<Uint8Array> {
  if (!Number.isInteger(n) || n < 1024 || n > 262144 || (n & (n - 1)) !== 0 ||
    !Number.isInteger(r) || r < 1 || r > 32 || !Number.isInteger(p) || p < 1 || p > 16) {
    throw new Error('The Aegis backup contains unsafe scrypt parameters.');
  }
  requireKeyDerivation();
  const maxMemory = Math.min(256 * 1024 * 1024, Math.max(32 * 1024 * 1024, n * r * 256));
  try {
    const kdf = cryptoFramework.createKdf('SCRYPT');
    const spec: cryptoFramework.ScryptSpec = {
      algName: 'SCRYPT',
      passphrase: password,
      salt,
      n,
      r,
      p,
      maxMemory,
      keySize
    };
    const result = await kdf.generateSecret(spec);
    return result.data;
  } catch (error) {
    throw new Error(`Unable to derive the import key with scrypt: ${errorText(error)}`);
  }
}

export async function decryptAesGcm(keyBytes: Uint8Array, iv: Uint8Array, encrypted: Uint8Array,
  providedTag: Uint8Array, aad: Uint8Array = EMPTY_BYTES): Promise<Uint8Array> {
  if (iv.length < 12 || keyBytes.length !== 32) {
    throw new Error('The encrypted backup contains invalid AES-GCM parameters.');
  }
  const ciphertext = providedTag.length > 0
    ? encrypted
    : encrypted.subarray(0, encrypted.length - 16);
  const tag = providedTag.length > 0
    ? providedTag
    : encrypted.subarray(encrypted.length - 16);
  if (tag.length < 4 || tag.length > 16 || (tag.length !== 4 && tag.length !== 8 && tag.length < 12)) {
    throw new Error('The encrypted backup is incomplete.');
  }
  requireSymmetricEncryption();
  try {
    const generator = cryptoFramework.createSymKeyGenerator('AES256');
    const key = await generator.convertKey({ data: keyBytes });
    const cipher = cryptoFramework.createCipher('AES256|GCM|NoPadding');
    const params: cryptoFramework.GcmParamsSpec = {
      algName: 'GcmParamsSpec',
      iv: { data: iv },
      aad: { data: aad },
      authTag: { data: tag }
    };
    await cipher.init(cryptoFramework.CryptoMode.DECRYPT_MODE, key, params);
    const result = await cipher.doFinal({ data: ciphertext });
    return result.data;
  } catch (error) {
    throw new Error(`Unable to decrypt the import with AES-GCM: ${errorText(error)}`);
  }
}

export async function decryptAesCbc(keyBytes: Uint8Array, iv: Uint8Array, ciphertext: Uint8Array): Promise<Uint8Array> {
  if (keyBytes.length !== 32 || iv.length !== 16 || ciphertext.length === 0 || ciphertext.length % 16 !== 0) {
    throw new Error('The encrypted backup contains invalid AES-CBC parameters.');
  }
  requireSymmetricEncryption();
  try {
    const generator = cryptoFramework.createSymKeyGenerator('AES256');
    const key = await generator.convertKey({ data: keyBytes });
    const cipher = cryptoFramework.createCipher('AES256|CBC|PKCS7');
    const params: cryptoFramework.IvParamsSpec = {
      algName: 'IvParamsSpec',
      iv: { data: iv }
    };
    await cipher.init(cryptoFramework.CryptoMode.DECRYPT_MODE, key, params);
    return (await cipher.doFinal({ data: ciphertext })).data;
  } catch (error) {
    throw new Error(`Unable to decrypt the import with AES-CBC: ${errorText(error)}`);
  }
}

export async function decryptXChaCha20Poly1305(keyBytes: Uint8Array, nonce: Uint8Array,
  encrypted: Uint8Array): Promise<Uint8Array> {
  if (keyBytes.length !== 32 || nonce.length !== 24 || encrypted.length < 16) {
    throw new Error('The Ente Auth backup contains invalid XChaCha20 parameters.');
  }
  return xchacha20poly1305(keyBytes, nonce).decrypt(encrypted);
}

