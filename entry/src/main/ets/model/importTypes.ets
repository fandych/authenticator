import { VaultData } from './otp';

export type ExternalImportFormat =
  'andotp' | 'freeotp' | 'freeotp-plus' | 'aegis' | 'bitwarden' | 'ente' | 'proton' | 'winauth' |
  'twofas' | 'keepass' | 'lastpass' | 'totp-authenticator' | 'authenticator-plus' | 'uri-list';

export type ImportPasswordPolicy = 'never' | 'always' | 'maybe';

export interface ExternalImportOption {
  format: ExternalImportFormat;
  label: string;
  passwordPolicy: ImportPasswordPolicy;
}

export interface ExternalImportResult {
  vault: VaultData;
  failures: Array<string>;
}

export const EXTERNAL_IMPORT_OPTIONS: Array<ExternalImportOption> = [
  { format: 'andotp', label: 'andOTP', passwordPolicy: 'maybe' },
  { format: 'freeotp', label: 'FreeOTP', passwordPolicy: 'always' },
  { format: 'freeotp-plus', label: 'FreeOTP+', passwordPolicy: 'never' },
  { format: 'aegis', label: 'Aegis', passwordPolicy: 'maybe' },
  { format: 'bitwarden', label: 'Bitwarden', passwordPolicy: 'maybe' },
  { format: 'ente', label: 'Ente Auth', passwordPolicy: 'maybe' },
  { format: 'proton', label: 'Proton Authenticator', passwordPolicy: 'never' },
  { format: 'winauth', label: 'WinAuth', passwordPolicy: 'maybe' },
  { format: 'twofas', label: '2FAS', passwordPolicy: 'maybe' },
  { format: 'keepass', label: 'KeePass', passwordPolicy: 'always' },
  { format: 'lastpass', label: 'LastPass Authenticator', passwordPolicy: 'never' },
  { format: 'totp-authenticator', label: 'TOTP Authenticator', passwordPolicy: 'always' },
  { format: 'authenticator-plus', label: 'Authenticator Plus', passwordPolicy: 'always' },
  { format: 'uri-list', label: 'URI list', passwordPolicy: 'never' }
];

export class ImportPasswordRequiredError extends Error {
  constructor(message: string = 'Enter the password for this backup.') {
    super(message);
    this.name = 'ImportPasswordRequiredError';
  }
}

export type DetectedImportFormat = ExternalImportFormat | 'stratum' | 'unknown';

