import { taskpool } from '@kit.ArkTS';
import { utf8Bytes, VaultData } from './otp';
import { parseAuthProBackup } from './backupParser';
import { parseFunBackup } from './funBackupParser';
import { BackupDocument, createBackupDocument } from './backupDocument';
import { concatBytes, decryptCbc, decryptGcm, deriveLegacyKey, deriveStrongBackupKey, encryptCbc, encryptGcm,
  hasPrefix, secureRandomBytes } from './backupCrypto';

const STRONG_HEADER = 'AUTHENTICATORPRO';
const LEGACY_HEADER = 'AuthenticatorPro';
const FUN_HEADER = 'FUNAUTHENTICATOR';
const FUN_BACKUP_FORMAT = 'fun-authenticator-backup';
const FUN_BACKUP_VERSION = 1;
const MAX_BACKUP_SIZE = 16 * 1024 * 1024;
const BACKGROUND_PARSE_THRESHOLD = 64 * 1024;

@Concurrent
function parseBackupTask(cleartextBuffer: ArrayBuffer): Object {
  const cleartext = new Uint8Array(cleartextBuffer);
  try {
    return parseAuthProBackup(cleartext);
  } finally {
    cleartext.fill(0);
  }
}

@Concurrent
function parseFunBackupTask(cleartextBuffer: ArrayBuffer): Object {
  const cleartext = new Uint8Array(cleartextBuffer);
  try {
    return parseFunBackup(cleartext);
  } finally {
    cleartext.fill(0);
  }
}

interface FunBackupDocument {
  format: string;
  version: number;
  exportedAt: string;
  data: BackupDocument;
}

export async function decryptFunBackup(data: Uint8Array, password: string): Promise<VaultData> {
  if (data.length > MAX_BACKUP_SIZE) {
    throw new Error('The selected backup is too large.');
  }
  if (!hasPrefix(data, utf8Bytes(FUN_HEADER))) {
    return await decryptAuthPro(data, password);
  }
  if (password.length === 0) {
    throw new Error('Enter the backup password.');
  }
  if (data.length < FUN_HEADER.length + 16 + 12 + 16) {
    throw new Error('The selected FUN backup is incomplete.');
  }
  const salt = data.subarray(FUN_HEADER.length, FUN_HEADER.length + 16);
  const iv = data.subarray(FUN_HEADER.length + 16, FUN_HEADER.length + 28);
  const ciphertextAndTag = data.subarray(FUN_HEADER.length + 28);
  const ciphertext = ciphertextAndTag.subarray(0, ciphertextAndTag.length - 16);
  const tag = ciphertextAndTag.subarray(ciphertextAndTag.length - 16);
  const key = await deriveStrongBackupKey(password, salt);
  let cleartext: Uint8Array | undefined;
  try {
    cleartext = await decryptGcm(key, iv, ciphertext, tag);
    return await parseFunBackupOffThread(cleartext);
  } finally {
    key.fill(0);
    cleartext?.fill(0);
  }
}

export async function encryptFunBackup(vault: VaultData, password: string): Promise<Uint8Array> {
  if (password.length === 0) {
    throw new Error('Enter a password for the backup.');
  }
  const document: FunBackupDocument = {
    format: FUN_BACKUP_FORMAT,
    version: FUN_BACKUP_VERSION,
    exportedAt: new Date().toISOString(),
    data: createBackupDocument(vault)
  };
  const cleartext = utf8Bytes(JSON.stringify(document));
  if (cleartext.length + FUN_HEADER.length + 16 + 12 + 16 > MAX_BACKUP_SIZE) {
    cleartext.fill(0);
    throw new Error('The FUN backup is too large to export.');
  }
  const salt = secureRandomBytes(16);
  const iv = secureRandomBytes(12);
  const key = await deriveStrongBackupKey(password, salt);
  try {
    const encrypted = await encryptGcm(key, iv, cleartext);
    return concatBytes(utf8Bytes(FUN_HEADER), salt, iv, encrypted);
  } finally {
    key.fill(0);
    cleartext.fill(0);
  }
}

async function parseFunBackupOffThread(cleartext: Uint8Array): Promise<VaultData> {
  if (cleartext.length < BACKGROUND_PARSE_THRESHOLD) {
    return parseFunBackup(cleartext);
  }
  const buffer = new ArrayBuffer(cleartext.length);
  new Uint8Array(buffer).set(cleartext);
  let result: Object;
  try {
    result = await taskpool.execute(parseFunBackupTask, buffer);
  } catch (error) {
    throw new Error(`The selected FUN backup could not be parsed: ${error}`);
  }
  if (!isVaultData(result)) {
    throw new Error('The selected FUN backup could not be parsed.');
  }
  return result as VaultData;
}

export async function decryptAuthPro(data: Uint8Array, password: string): Promise<VaultData> {
  if (data.length > MAX_BACKUP_SIZE) {
    throw new Error('The selected backup is too large.');
  }
  const strongHeader = utf8Bytes(STRONG_HEADER);
  const legacyHeader = utf8Bytes(LEGACY_HEADER);
  if (hasPrefix(data, strongHeader)) {
    if (password.length === 0) {
      throw new Error('Enter the backup password.');
    }
    if (data.length < 16 + 16 + 12 + 16) {
      throw new Error('The selected strong backup is incomplete.');
    }
    const salt = data.subarray(16, 32);
    const iv = data.subarray(32, 44);
    const ciphertextAndTag = data.subarray(44);
    const ciphertext = ciphertextAndTag.subarray(0, ciphertextAndTag.length - 16);
    const tag = ciphertextAndTag.subarray(ciphertextAndTag.length - 16);
    const key = await deriveStrongBackupKey(password, salt);
    let cleartext: Uint8Array | undefined;
    try {
      cleartext = await decryptGcm(key, iv, ciphertext, tag);
      return await parseBackupOffThread(cleartext);
    } finally {
      key.fill(0);
      cleartext?.fill(0);
    }
  }
  if (hasPrefix(data, legacyHeader)) {
    if (password.length === 0) {
      throw new Error('Enter the backup password.');
    }
    if (data.length < 16 + 20 + 16 + 16) {
      throw new Error('The selected legacy backup is incomplete.');
    }
    const salt = data.subarray(16, 36);
    const iv = data.subarray(36, 52);
    const ciphertext = data.subarray(52);
    const key = await deriveLegacyKey(password, salt);
    let cleartext: Uint8Array | undefined;
    try {
      cleartext = await decryptCbc(key, iv, ciphertext);
      return await parseBackupOffThread(cleartext);
    } finally {
      key.fill(0);
      cleartext?.fill(0);
    }
  }
  return await parseBackupOffThread(data);
}

async function parseBackupOffThread(cleartext: Uint8Array): Promise<VaultData> {
  if (cleartext.length < BACKGROUND_PARSE_THRESHOLD) {
    return parseAuthProBackup(cleartext);
  }
  const buffer = new ArrayBuffer(cleartext.length);
  new Uint8Array(buffer).set(cleartext);
  let result: Object;
  try {
    result = await taskpool.execute(parseBackupTask, buffer);
  } catch (error) {
    throw new Error(`The selected backup could not be parsed: ${error}`);
  }
  if (!isVaultData(result)) {
    throw new Error('The selected backup could not be parsed.');
  }
  return result as VaultData;
}

function isVaultData(value: Object): boolean {
  if (typeof value !== 'object' || value === null) {
    return false;
  }
  const candidate = value as Record<string, Object>;
  return Array.isArray(candidate['authenticators']) && Array.isArray(candidate['categories']) &&
    Array.isArray(candidate['customIcons']);
}

export async function encryptAuthPro(vault: VaultData, password: string): Promise<Uint8Array> {
  if (password.length === 0) {
    throw new Error('Enter a password for the backup.');
  }
  const document = createBackupDocument(vault);
  const cleartext = utf8Bytes(JSON.stringify(document));
  const salt = secureRandomBytes(16);
  const iv = secureRandomBytes(12);
  const key = await deriveStrongBackupKey(password, salt);
  try {
    const encrypted = await encryptGcm(key, iv, cleartext);
    return concatBytes(utf8Bytes(STRONG_HEADER), salt, iv, encrypted);
  } finally {
    key.fill(0);
    cleartext.fill(0);
  }
}

export async function encryptLegacyAuthPro(vault: VaultData, password: string): Promise<Uint8Array> {
  if (password.length === 0) {
    throw new Error('Enter a password for the backup.');
  }
  const document = createBackupDocument(vault);
  const cleartext = utf8Bytes(JSON.stringify(document));
  const salt = secureRandomBytes(20);
  const iv = secureRandomBytes(16);
  const key = await deriveLegacyKey(password, salt);
  try {
    const encrypted = await encryptCbc(key, iv, cleartext);
    return concatBytes(utf8Bytes(LEGACY_HEADER), salt, iv, encrypted);
  } finally {
    key.fill(0);
    cleartext.fill(0);
  }
}
