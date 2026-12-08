import util from '@ohos.util';
import { utf8Bytes, VaultData } from './otp';
import { parseAuthProBackup } from './backupParser';

export function parseFunBackup(cleartext: Uint8Array): VaultData {
  const parsed = JSON.parse(new util.TextDecoder('utf-8').decodeToString(cleartext)) as Record<string, Object>;
  if (parsed['format'] !== 'fun-authenticator-backup' || Number(parsed['version']) !== 1) {
    throw new Error('The selected FUN backup has an unsupported format or version.');
  }
  const data = parsed['data'];
  if (typeof data !== 'object' || data === null || Array.isArray(data)) {
    throw new Error('The selected FUN backup does not contain valid vault data.');
  }
  const vaultBytes = utf8Bytes(JSON.stringify(data));
  try {
    return parseAuthProBackup(vaultBytes);
  } finally {
    vaultBytes.fill(0);
  }
}
