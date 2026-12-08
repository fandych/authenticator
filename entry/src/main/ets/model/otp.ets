import { AuthenticatorCategory, AuthenticatorRecord, AuthenticatorPatch, AuthenticatorType, CustomIcon, OtpAlgorithm, ParsedOtpUri, VaultData } from './otpTypes';
import { categoryIdForName, copyAuthenticator, copyVault, mergeVaults, patchAuthenticator, rankCategories, reorderCategories } from './otpVault';
import { computeMotp, computeOtp, normaliseSecret, toBase32Bytes } from './otpCode';
import { utf8Bytes } from './otpTypes';

export { AuthenticatorCategory, AuthenticatorRecord, AuthenticatorPatch, AuthenticatorType, CustomIcon, OtpAlgorithm, ParsedOtpUri, VaultData } from './otpTypes';
export { categoryIdForName, copyAuthenticator, copyVault, mergeVaults, patchAuthenticator, rankCategories, reorderCategories } from './otpVault';
export { computeMotp, computeOtp, normaliseSecret, toBase32Bytes } from './otpCode';
export { utf8Bytes } from './otpTypes';

export function emptyVault(): VaultData {
  return {
    authenticators: [],
    categories: [],
    customIcons: []
  };
}

export function createAuthenticator(type: AuthenticatorType = 'TOTP'): AuthenticatorRecord {
  return {
    id: `${Date.now()}-${Math.floor(Math.random() * 1000000)}`,
    type,
    issuer: '',
    username: '',
    secret: '',
    pin: '',
    algorithm: 'SHA1',
    digits: defaultDigits(type),
    period: 30,
    counter: 0,
    icon: '',
    categoryId: '',
    ranking: 0,
    copyCount: 0
  };
}

export function defaultDigits(type: AuthenticatorType): number {
  switch (type) {
    case 'Steam':
      return 5;
    case 'Yandex':
      return 8;
    default:
      return 6;
  }
}

export function authenticatorUri(record: AuthenticatorRecord): string {
  const issuer = record.issuer.trim();
  if (issuer.length === 0 || record.secret.length === 0) {
    throw new Error('An issuer and secret are required to create a QR code.');
  }
  if (record.type === 'mOTP') {
    return `motp://${issuer}:${record.username}?secret=${record.secret}`;
  }

  const scheme = record.type === 'HOTP' ? 'hotp' : record.type === 'Yandex' ? 'yaotp' : 'totp';
  const label = record.username.length > 0 ? `${issuer}:${record.username}` : issuer;
  const parameters = [`secret=${record.secret}`, `issuer=${encodeURIComponent(issuer)}`];
  if (record.algorithm !== 'SHA1') {
    parameters.push(`algorithm=${record.algorithm}`);
  }
  if (record.digits !== defaultDigits(record.type)) {
    parameters.push(`digits=${record.digits}`);
  }
  if (record.type === 'TOTP' && record.period !== 30) {
    parameters.push(`period=${record.period}`);
  } else if (record.type === 'HOTP') {
    parameters.push(`counter=${record.counter}`);
  } else if (record.type === 'Steam' && issuer !== 'Steam') {
    parameters.push('steam');
  } else if (record.type === 'Yandex' && record.pin.length > 0) {
    parameters.push(`pin_length=${record.pin.length}`);
  }
  return `otpauth://${scheme}/${encodeURIComponent(label)}?${parameters.join('&')}`;
}

export function exportOtpUriList(records: Array<AuthenticatorRecord>): string {
  if (records.length === 0) {
    throw new Error('There are no accounts to export.');
  }
  const lines: Array<string> = [];
  for (let index = 0; index < records.length; index++) {
    const record = records[index];
    let uri = authenticatorUri(record);
    const label = encodeURIComponent(`${record.issuer.trim()}:${record.username}`);
    if (record.type === 'mOTP') {
      uri = `motp://${label}?secret=${encodeURIComponent(record.secret)}`;
    } else {
      const slash = uri.indexOf('/', 'otpauth://'.length);
      const question = uri.indexOf('?', slash);
      uri = `${uri.substring(0, slash + 1)}${label}${uri.substring(question)}`;
    }
    const parsed = parseOtpUri(uri).authenticator;
    if (parsed.type !== record.type || parsed.issuer !== record.issuer.trim() ||
      parsed.username !== record.username || parsed.secret !== normaliseSecret(record.type, record.secret) ||
      ((record.type === 'TOTP' || record.type === 'HOTP') &&
        (parsed.algorithm !== record.algorithm || parsed.digits !== record.digits)) ||
      (record.type === 'TOTP' && parsed.period !== record.period) ||
      (record.type === 'HOTP' && parsed.counter !== record.counter)) {
      throw new Error(`Account ${index + 1} cannot be fully represented as a URL; use a FUN encrypted backup.`);
    }
    lines.push(uri);
  }
  return `${lines.join('\n')}\n`;
}

export function validateAuthenticator(record: AuthenticatorRecord): AuthenticatorRecord {
  const issuer = record.issuer.trim();
  const username = record.username.trim();
  const secret = normaliseSecret(record.type, record.secret);
  const pin = record.pin.trim();

  if (issuer.length === 0 || issuer.length > 32) {
    throw new Error('Issuer is required and must be 32 characters or fewer.');
  }
  if (username.length > 40) {
    throw new Error('Account name must be 40 characters or fewer.');
  }
  if (record.type === 'TOTP' && (record.digits < 6 || record.digits > 10)) {
    throw new Error('TOTP codes must contain 6 to 10 digits.');
  }
  if (record.type === 'HOTP' && (record.digits < 6 || record.digits > 8)) {
    throw new Error('HOTP codes must contain 6 to 8 digits.');
  }
  if (record.type === 'TOTP' && (!Number.isInteger(record.period) || record.period <= 0)) {
    throw new Error('The time period must be a positive whole number.');
  }
  if (record.type === 'mOTP' && pin.length !== 4) {
    throw new Error('mOTP requires a 4-character PIN.');
  }
  if (record.type === 'Yandex' && (pin.length < 4 || pin.length > 16)) {
    throw new Error('Yandex PINs must contain 4 to 16 characters.');
  }
  if (!Number.isInteger(record.counter) || record.counter < 0) {
    throw new Error('The counter must be a non-negative whole number.');
  }

  const validated = copyAuthenticator(record);
  validated.issuer = issuer;
  validated.username = username;
  validated.secret = secret;
  validated.pin = pin;
  if (record.type !== 'TOTP' && record.type !== 'HOTP') {
    validated.algorithm = 'SHA1';
  }
  return validated;
}

export function parseOtpUri(input: string): ParsedOtpUri {
  const uri = input.trim();
  if (uri.toLowerCase().startsWith('motp://')) {
    const question = uri.indexOf('?');
    if (question < 0) {
      throw new Error('This mOTP URI is missing its secret.');
    }
    const label = decodeURIComponent(uri.substring(7, question));
    const separator = label.indexOf(':');
    if (separator <= 0) {
      throw new Error('This mOTP URI must contain an issuer and account name.');
    }
    const args = parseQuery(uri.substring(question + 1));
    const secret = args.get('secret');
    if (!secret) {
      throw new Error('This mOTP URI is missing its secret.');
    }
    const record = createAuthenticator('mOTP');
    record.issuer = label.substring(0, separator);
    record.username = label.substring(separator + 1);
    record.secret = normaliseSecret('mOTP', secret);
    return { authenticator: record, pinRequiredLength: 4 };
  }

  const prefix = 'otpauth://';
  if (!uri.toLowerCase().startsWith(prefix)) {
    throw new Error('Use an otpauth:// or motp:// URI.');
  }
  const content = uri.substring(prefix.length);
  const slash = content.indexOf('/');
  const question = content.indexOf('?');
  if (slash < 0 || question < slash) {
    throw new Error('This OTP URI is incomplete.');
  }
  const scheme = content.substring(0, slash).toLowerCase();
  const label = decodeURIComponent(content.substring(slash + 1, question)).replace(/\/+$/g, '');
  const args = parseQuery(content.substring(question + 1));

  let issuer = args.get('issuer') ?? '';
  let username = label;
  const labelSplit = label.indexOf(':');
  if (labelSplit >= 0) {
    const labelIssuer = label.substring(0, labelSplit);
    username = label.substring(labelSplit + 1);
    if (issuer.length === 0) {
      issuer = labelIssuer;
    }
  } else if (issuer.length > 0) {
    username = label;
  } else {
    issuer = label;
    username = '';
  }

  const isSteam = scheme === 'totp' &&
    (issuer.toLowerCase() === 'steam' || args.has('steam') || args.get('encoder') === 'steam');
  let type: AuthenticatorType;
  if (scheme === 'hotp') {
    type = 'HOTP';
  } else if (scheme === 'yaotp') {
    type = 'Yandex';
    issuer = 'Yandex';
  } else if (scheme === 'totp' && isSteam) {
    type = 'Steam';
    issuer = issuer || 'Steam';
  } else if (scheme === 'totp') {
    type = 'TOTP';
  } else {
    throw new Error('This OTP URI uses an unsupported code type.');
  }

  const secret = args.get('secret');
  if (!secret) {
    throw new Error('This OTP URI is missing its secret.');
  }
  const record = createAuthenticator(type);
  record.issuer = issuer;
  record.username = username;
  record.secret = normaliseSecret(type, secret);
  if (type === 'TOTP' || type === 'HOTP') {
    const algorithm = (args.get('algorithm') ?? 'SHA1').toUpperCase();
    if (algorithm !== 'SHA1' && algorithm !== 'SHA256' && algorithm !== 'SHA512') {
      throw new Error('This OTP URI uses an unsupported hash algorithm.');
    }
    record.algorithm = algorithm;
    record.digits = parsePositiveNumber(args.get('digits'), record.digits, 'digits');
  }
  if (type === 'TOTP') {
    record.period = parsePositiveNumber(args.get('period'), record.period, 'period');
  }
  if (type === 'HOTP') {
    record.counter = parseNonNegativeNumber(args.get('counter'), 0, 'counter');
  }
  const pinLength = type === 'Yandex'
    ? parsePositiveNumber(args.get('pin_length'), 0, 'PIN length')
    : 0;
  if (type === 'Yandex' && (pinLength < 4 || pinLength > 16)) {
    throw new Error('Yandex PIN length must be between 4 and 16.');
  }
  return { authenticator: record, pinRequiredLength: pinLength };
}

function parseQuery(raw: string): Map<string, string> {
  const values = new Map<string, string>();
  for (const part of raw.split('&')) {
    if (part.length === 0) {
      continue;
    }
    const separator = part.indexOf('=');
    const key = decodeURIComponent((separator < 0 ? part : part.substring(0, separator)).replace(/\+/g, ' '));
    const value = separator < 0 ? '' : decodeURIComponent(part.substring(separator + 1).replace(/\+/g, ' '));
    values.set(key.toLowerCase(), value);
  }
  return values;
}

function parsePositiveNumber(value: string | undefined, defaultValue: number, name: string): number {
  if (value === undefined || value.length === 0) {
    return defaultValue;
  }
  const parsed = Number(value);
  if (!Number.isInteger(parsed) || parsed <= 0) {
    throw new Error(`The ${name} value in this URI is invalid.`);
  }
  return parsed;
}

function parseNonNegativeNumber(value: string | undefined, defaultValue: number, name: string): number {
  if (value === undefined || value.length === 0) {
    return defaultValue;
  }
  const parsed = Number(value);
  if (!Number.isInteger(parsed) || parsed < 0) {
    throw new Error(`The ${name} value in this URI is invalid.`);
  }
  return parsed;
}
