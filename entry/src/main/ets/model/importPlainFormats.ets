import { ImportPasswordRequiredError, ExternalImportResult } from './importTypes';
import { TEXT_DECODER, addImportedAuthenticator, asRecord, authenticatorType, base32Encode, emptyImportResult,
  ensureImportHasAccounts, errorText, numberValue, otpAlgorithm, parseJsonObject, stringValue } from './importCommon';
import { createAuthenticator, parseOtpUri, AuthenticatorRecord } from './otp';

export function convertUriList(data: Uint8Array): ExternalImportResult {
  const result = emptyImportResult();
  const lines = TEXT_DECODER.decodeToString(data).replace(/^\uFEFF/, '').split(/\r?\n/);
  for (let index = 0; index < lines.length; index++) {
    const uri = lines[index].trim();
    if (uri.length === 0) {
      continue;
    }
    if (!uri.startsWith('otpauth://') && !uri.startsWith('motp://')) {
      throw new Error(`Line ${index + 1} is not an OTP URI.`);
    }
    try {
      const parsed = parseOtpUri(uri);
      if (parsed.pinRequiredLength > 0) {
        throw new Error(`This entry requires a ${parsed.pinRequiredLength}-character PIN.`);
      }
      addImportedAuthenticator(result, parsed.authenticator);
    } catch (error) {
      result.failures.push(`Line ${index + 1}: ${errorText(error)}`);
    }
  }
  ensureImportHasAccounts(result);
  return result;
}

export function convertFreeOtpPlus(data: Uint8Array): ExternalImportResult {
  const root = parseJsonObject(data, 'FreeOTP+');
  const rawTokens = root['tokens'];
  if (!Array.isArray(rawTokens)) {
    throw new Error('The FreeOTP+ backup does not contain a token list.');
  }
  const result = emptyImportResult();
  for (let index = 0; index < rawTokens.length; index++) {
    try {
      const token = asRecord(rawTokens[index]);
      const secretValue = token['secret'];
      const secret = Array.isArray(secretValue)
        ? base32Encode(new Uint8Array(secretValue.map((value: number) => value & 0xff)))
        : stringValue(secretValue);
      const type = authenticatorType(token['type']);
      if (type !== 'TOTP' && type !== 'HOTP') {
        throw new Error('Unsupported token type.');
      }
      const tokenIssuer = stringValue(token['issuerExt']).trim();
      const label = stringValue(token['label']).trim();
      const account = createAuthenticator(type);
      account.issuer = tokenIssuer.length > 0 ? tokenIssuer : label;
      account.username = tokenIssuer.length > 0 ? label : '';
      account.secret = secret;
      account.algorithm = otpAlgorithm(token['algo']);
      account.digits = numberValue(token['digits'], account.digits);
      account.period = numberValue(token['period'], account.period);
      account.counter = numberValue(token['counter'], 0);
      addImportedAuthenticator(result, account);
    } catch (error) {
      result.failures.push(`Token ${index + 1}: ${errorText(error)}`);
    }
  }
  ensureImportHasAccounts(result);
  return result;
}

export function convertProton(data: Uint8Array): ExternalImportResult {
  const root = parseJsonObject(data, 'Proton Authenticator');
  if (numberValue(root['version'], 0) !== 1 || !Array.isArray(root['entries'])) {
    throw new Error('The Proton Authenticator backup format is unsupported.');
  }
  const result = emptyImportResult();
  const entries = root['entries'] as Array<Object>;
  for (let index = 0; index < entries.length; index++) {
    try {
      const entry = asRecord(entries[index]);
      const content = asRecord(entry['content']);
      const entryType = stringValue(content['entry_type']);
      const uri = stringValue(content['uri']);
      if (entryType !== 'Totp' && entryType !== 'Steam') {
        throw new Error(`Unsupported Proton entry type: ${entryType}.`);
      }
      const name = stringValue(content['name']).trim();
      let account: AuthenticatorRecord;
      if (entryType === 'Steam' && uri.toLocaleLowerCase().startsWith('steam://')) {
        account = createAuthenticator('Steam');
        account.secret = uri.substring('steam://'.length);
        account.issuer = name.length > 0 ? name : 'Steam';
      } else {
        account = parseOtpUri(uri).authenticator;
        if (name.length > 0 && name !== account.username) {
          account.username = name.substring(0, 40);
        }
      }
      addImportedAuthenticator(result, account);
    } catch (error) {
      result.failures.push(`Entry ${index + 1}: ${errorText(error)}`);
    }
  }
  ensureImportHasAccounts(result);
  return result;
}

export function convertLastPass(data: Uint8Array): ExternalImportResult {
  const root = parseJsonObject(data, 'LastPass Authenticator');
  if (numberValue(root['version'], 0) !== 3 || !Array.isArray(root['accounts'])) {
    throw new Error('The LastPass Authenticator backup format is unsupported.');
  }
  const result = emptyImportResult();
  const folderNames = new Map<string, string>();
  const rawFolders = root['folders'];
  if (Array.isArray(rawFolders)) {
    for (const rawFolder of rawFolders as Array<Object>) {
      const folder = asRecord(rawFolder);
      const id = stringValue(folder['id']);
      const name = stringValue(folder['name']).trim();
      if (id.length > 0 && name.length > 0) {
        folderNames.set(id, name);
      }
    }
  }
  const accounts = root['accounts'] as Array<Object>;
  for (let index = 0; index < accounts.length; index++) {
    try {
      const account = asRecord(accounts[index]);
      const item = createAuthenticator('TOTP');
      const username = stringValue(account['userName']).trim();
      const issuer = stringValue(account['issuerName']).trim();
      item.issuer = issuer.length > 0 ? issuer : username;
      item.username = issuer.length > 0 ? username : '';
      item.secret = stringValue(account['secret']);
      item.period = numberValue(account['timeStep'], 30);
      item.digits = numberValue(account['digits'], 6);
      item.algorithm = otpAlgorithm(account['algorithm']);
      const folderData = asRecord(account['folderData']);
      const folderName = folderNames.get(stringValue(folderData['folderId']));
      addImportedAuthenticator(result, item, folderName ?? '');
    } catch (error) {
      result.failures.push(`Account ${index + 1}: ${errorText(error)}`);
    }
  }
  ensureImportHasAccounts(result);
  return result;
}

