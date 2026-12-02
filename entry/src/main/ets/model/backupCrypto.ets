import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { utf8Bytes } from './otp';
import { requireKeyDerivation, requireSecureRandom, requireSymmetricEncryption } from './cryptoCapabilities';
import { ohosArgon2 } from 'kdbxweb/src/main/ets/crypto/argon2-rs';

export async function deriveLegacyKey(password: string, salt: Uint8Array): Promise<Uint8Array> {
  requireKeyDerivation();
  try {
    const kdf = cryptoFramework.createKdf('PBKDF2|SHA1');
    const spec: cryptoFramework.PBKDF2Spec = {
      algName: 'PBKDF2',
      password,
      salt,
      iterations: 64000,
      keySize: 32
    };
    const result = await kdf.generateSecret(spec);
    return result.data;
  } catch (error) {
    throw new Error(`Failed to derive the legacy backup key: ${error}`);
  }
}

export async function encryptGcm(keyBytes: Uint8Array, iv: Uint8Array, plaintext: Uint8Array): Promise<Uint8Array> {
  requireSymmetricEncryption();
  try {
    const keyGenerator = cryptoFramework.createSymKeyGenerator('AES256');
    const key = await keyGenerator.convertKey({ data: keyBytes });
    const cipher = cryptoFramework.createCipher('AES256|GCM|NoPadding');
    const params: cryptoFramework.GcmParamsSpec = {
      algName: 'GcmParamsSpec',
      iv: { data: iv },
      aad: { data: new Uint8Array(0) },
      authTag: { data: new Uint8Array(0) }
    };
    await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, key, params);
    const result = await cipher.doFinal({ data: plaintext });
    return result.data;
  } catch (error) {
    throw new Error(`Unable to encrypt the backup: ${error}`);
  }
}

export async function decryptGcm(keyBytes: Uint8Array, iv: Uint8Array, ciphertext: Uint8Array,
  tag: Uint8Array): Promise<Uint8Array> {
  requireSymmetricEncryption();
  try {
    const keyGenerator = cryptoFramework.createSymKeyGenerator('AES256');
    const key = await keyGenerator.convertKey({ data: keyBytes });
    const cipher = cryptoFramework.createCipher('AES256|GCM|NoPadding');
    const params: cryptoFramework.GcmParamsSpec = {
      algName: 'GcmParamsSpec',
      iv: { data: iv },
      aad: { data: new Uint8Array(0) },
      authTag: { data: tag }
    };
    await cipher.init(cryptoFramework.CryptoMode.DECRYPT_MODE, key, params);
    try {
      const result = await cipher.doFinal({ data: ciphertext });
      return result.data;
    } catch {
      throw new Error('The password is incorrect or the backup is damaged.');
    }
  } catch (error) {
    throw new Error(`Unable to decrypt the backup: ${error}`);
  }
}

export async function encryptCbc(keyBytes: Uint8Array, iv: Uint8Array, plaintext: Uint8Array): Promise<Uint8Array> {
  requireSymmetricEncryption();
  try {
    const keyGenerator = cryptoFramework.createSymKeyGenerator('AES256');
    const key = await keyGenerator.convertKey({ data: keyBytes });
    const cipher = cryptoFramework.createCipher('AES256|CBC|PKCS7');
    const params: cryptoFramework.IvParamsSpec = {
      algName: 'IvParamsSpec',
      iv: { data: iv }
    };
    await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, key, params);
    const result = await cipher.doFinal({ data: plaintext });
    return result.data;
  } catch (error) {
    throw new Error(`Unable to encrypt the legacy backup: ${error}`);
  }
}

export async function decryptCbc(keyBytes: Uint8Array, iv: Uint8Array, ciphertext: Uint8Array): Promise<Uint8Array> {
  requireSymmetricEncryption();
  try {
    const keyGenerator = cryptoFramework.createSymKeyGenerator('AES256');
    const key = await keyGenerator.convertKey({ data: keyBytes });
    const cipher = cryptoFramework.createCipher('AES256|CBC|PKCS7');
    const params: cryptoFramework.IvParamsSpec = {
      algName: 'IvParamsSpec',
      iv: { data: iv }
    };
    await cipher.init(cryptoFramework.CryptoMode.DECRYPT_MODE, key, params);
    try {
      const result = await cipher.doFinal({ data: ciphertext });
      return result.data;
    } catch {
      throw new Error('The password is incorrect or the backup is damaged.');
    }
  } catch (error) {
    throw new Error(`Unable to decrypt the legacy backup: ${error}`);
  }
}

export function secureRandomBytes(length: number): Uint8Array {
  requireSecureRandom();
  try {
    const result = cryptoFramework.createRandom().generateRandomSync(length);
    return result.data;
  } catch (error) {
    throw new Error(`Unable to generate secure random bytes: ${error}`);
  }
}

export async function deriveStrongBackupKey(password: string, salt: Uint8Array): Promise<Uint8Array> {
  const passwordBytes = utf8Bytes(password);
  const passwordBuffer = new ArrayBuffer(passwordBytes.length);
  const saltBuffer = new ArrayBuffer(salt.length);
  new Uint8Array(passwordBuffer).set(passwordBytes);
  new Uint8Array(saltBuffer).set(salt);

  let result: ArrayBuffer;
  try {
    result = await ohosArgon2(passwordBuffer, saltBuffer, 65536, 3, 32, 4, 2, 0x13);
  } finally {
    passwordBytes.fill(0);
    new Uint8Array(passwordBuffer).fill(0);
    new Uint8Array(saltBuffer).fill(0);
  }
  if (result.byteLength !== 32) {
    throw new Error('Argon2id returned an invalid backup key.');
  }
  return new Uint8Array(result);
}

export function hasPrefix(data: Uint8Array, prefix: Uint8Array): boolean {
  if (data.length < prefix.length) {
    return false;
  }
  for (let index = 0; index < prefix.length; index++) {
    if (data[index] !== prefix[index]) {
      return false;
    }
  }
  return true;
}

export function concatBytes(...parts: Array<Uint8Array>): Uint8Array {
  let totalLength = 0;
  for (const part of parts) {
    totalLength += part.length;
  }
  const result = new Uint8Array(totalLength);
  let offset = 0;
  for (const part of parts) {
    result.set(part, offset);
    offset += part.length;
  }
  return result;
}
