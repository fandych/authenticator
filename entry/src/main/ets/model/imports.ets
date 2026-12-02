import { common } from '@kit.AbilityKit';
import { ExternalImportFormat, EXTERNAL_IMPORT_OPTIONS, ExternalImportResult, ImportPasswordRequiredError,
  ExternalImportOption, DetectedImportFormat } from './importTypes';
import { TEXT_DECODER, looksLikeJson } from './importCommon';
import { convertAndOtp } from './importAndOtp';
import { convertFreeOtp } from './importFreeOtp';
import { convertWinAuth } from './importWinAuth';
import { convertKeePass } from './importKeePass';
import { convertAegis, convertTwoFas } from './importStructuredEncrypted';
import { convertTotpAuthenticator, convertAuthenticatorPlus } from './importEncryptedFiles';
import { convertUriList, convertFreeOtpPlus, convertProton, convertLastPass } from './importPlainFormats';
import { convertBitwarden, convertEnte } from './importBitwardenEnte';

export { ExternalImportFormat, EXTERNAL_IMPORT_OPTIONS, ExternalImportResult, ImportPasswordRequiredError,
  ExternalImportOption, DetectedImportFormat } from './importTypes';

export function detectImportFormat(data: Uint8Array): DetectedImportFormat {
  if (data.length === 0 || data.length > 32 * 1024 * 1024) {
    throw new Error('The selected import file is empty or too large.');
  }
  const prefix = TEXT_DECODER.decodeToString(data.subarray(0, Math.min(data.length, 16)));
  if (prefix.startsWith('AUTHENTICATORPRO') || prefix.startsWith('AuthenticatorPro')) {
    return 'stratum';
  }
  if (data.length >= 4 && data[0] === 0xac && data[1] === 0xed && data[2] === 0 && data[3] === 5) {
    return 'freeotp';
  }
  if (data.length >= 4 && data[0] === 0x03 && data[1] === 0xd9 && data[2] === 0xa2 && data[3] === 0x9a) {
    return 'keepass';
  }
  if (data.length >= 4 && data[0] === 0x50 && data[1] === 0x4b && data[2] === 0x03 && data[3] === 0x04) {
    return 'winauth';
  }
  if (!looksLikeJson(data)) {
    const text = TEXT_DECODER.decodeToString(data).replace(/^\uFEFF/, '').trim();
    return text.startsWith('otpauth://') || text.startsWith('motp://') ? 'uri-list' : 'unknown';
  }
  let parsed: Object;
  try {
    parsed = JSON.parse(TEXT_DECODER.decodeToString(data).replace(/^\uFEFF/, '')) as Object;
  } catch {
    return 'unknown';
  }
  if (Array.isArray(parsed)) {
    if (parsed.length > 0) {
      const first = parsed[0] as Record<string, Object>;
      if (first !== null && typeof first === 'object' && first['secret'] !== undefined &&
        first['type'] !== undefined) {
        return 'andotp';
      }
    }
    return 'unknown';
  }
  if (parsed === null || typeof parsed !== 'object') {
    return 'unknown';
  }
  const root = parsed as Record<string, Object>;
  if (Array.isArray(root['Authenticators'])) return 'stratum';
  if (root['db'] !== undefined && root['version'] !== undefined) return 'aegis';
  if (root['services'] !== undefined || root['servicesEncrypted'] !== undefined) return 'twofas';
  if (root['kdfParams'] !== undefined && root['version'] !== undefined) return 'ente';
  if (root['encrypted'] !== undefined || Array.isArray(root['items'])) return 'bitwarden';
  if (Array.isArray(root['tokens'])) return 'freeotp-plus';
  if (root['version'] === 1 && Array.isArray(root['entries'])) return 'proton';
  if (root['version'] === 3 && Array.isArray(root['accounts'])) return 'lastpass';
  return 'unknown';
}


export function labelForFormat(format: ExternalImportFormat): string {
  const option = EXTERNAL_IMPORT_OPTIONS.find((item) => item.format === format);
  return option === undefined ? format : option.label;
}


export async function convertExternalBackup(format: ExternalImportFormat, data: Uint8Array,
  password: string = '', context?: common.Context): Promise<ExternalImportResult> {
  if (data.length === 0 || data.length > 32 * 1024 * 1024) {
    throw new Error('The selected import file is empty or too large.');
  }
  switch (format) {
    case 'andotp': return await convertAndOtp(data, password);
    case 'freeotp': return await convertFreeOtp(data, password);
    case 'winauth': return await convertWinAuth(data, password);
    case 'keepass': return await convertKeePass(data, password);
    case 'uri-list': return convertUriList(data);
    case 'freeotp-plus': return convertFreeOtpPlus(data);
    case 'aegis': return await convertAegis(data, password);
    case 'twofas': return await convertTwoFas(data, password);
    case 'bitwarden': return await convertBitwarden(data, password);
    case 'ente': return await convertEnte(data, password);
    case 'proton': return convertProton(data);
    case 'lastpass': return convertLastPass(data);
    case 'totp-authenticator': return await convertTotpAuthenticator(data, password);
    case 'authenticator-plus':
      if (context === undefined) {
        throw new Error('The application context is required to read Authenticator Plus backups.');
      }
      return await convertAuthenticatorPlus(data, password, context);
    default: throw new Error(`${labelForFormat(format)} import is not available yet.`);
  }
}
