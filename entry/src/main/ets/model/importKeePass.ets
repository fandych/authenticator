import * as kdbxweb from 'kdbxweb';
import { ohosArgon2 } from 'kdbxweb/src/main/ets/crypto/argon2-rs';
import { ImportPasswordRequiredError, ExternalImportResult } from './importTypes';
import { addImportedAuthenticator, emptyImportResult, ensureImportHasAccounts, errorText } from './importCommon';
import { parseOtpUri } from './otp';

export async function convertKeePass(data: Uint8Array, password: string): Promise<ExternalImportResult> {
  if (password.length === 0) {
    throw new ImportPasswordRequiredError();
  }
  kdbxweb.CryptoEngine.setArgon2Impl(ohosArgon2);
  const buffer = new ArrayBuffer(data.length);
  new Uint8Array(buffer).set(data);
  let database: kdbxweb.Kdbx;
  try {
    const credentials = new kdbxweb.Credentials(kdbxweb.ProtectedValue.fromString(password));
    database = await kdbxweb.Kdbx.load(buffer, credentials);
  } catch {
    throw new ImportPasswordRequiredError('The KeePass password is incorrect or the database is damaged.');
  }

  const result = emptyImportResult();
  const recycleBinUuid = database.meta.recycleBinUuid;
  for (const entry of database.getDefaultGroup().allEntries()) {
    try {
      const parentName = entry.parentGroup?.name ?? '';
      if (parentName.toLocaleLowerCase() === 'history' ||
        parentName.toLocaleLowerCase() === 'recycle bin' ||
        entry.parentGroup?.uuid.equals(recycleBinUuid)) {
        continue;
      }
      const value = entry.fields.get('otp');
      const uri = value instanceof kdbxweb.ProtectedValue ? value.getText() :
        typeof value === 'string' ? value : '';
      if (!uri.startsWith('otpauth://') && !uri.startsWith('motp://')) {
        continue;
      }
      const parsed = parseOtpUri(uri);
      if (parsed.pinRequiredLength > 0) {
        result.failures.push(`${parsed.authenticator.issuer}: a PIN is required.`);
        continue;
      }
      addImportedAuthenticator(result, parsed.authenticator, parentName);
    } catch (error) {
      result.failures.push(`Entry: ${errorText(error)}`);
    }
  }
  ensureImportHasAccounts(result);
  return result;
}

