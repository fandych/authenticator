import { AuthenticatorCategory, AuthenticatorType, OtpAlgorithm, VaultData } from './otp';

interface BackupCustomIcon {
  Id: string;
  Data: string;
}

interface BackupAuthenticator {
  Type: number;
  Icon: string | null;
  Issuer: string;
  Username: string | null;
  Secret: string;
  Pin: string | null;
  Algorithm: number;
  Digits: number;
  Period: number;
  Counter: number;
  Ranking: number;
  CopyCount: number;
}

interface BackupCategory {
  Id: string;
  Name: string;
  Ranking: number;
}

interface BackupAuthenticatorCategory {
  CategoryId: string;
  AuthenticatorSecret: string;
  Ranking: number;
}

export interface BackupDocument {
  Authenticators: Array<BackupAuthenticator>;
  Categories: Array<BackupCategory>;
  AuthenticatorCategories: Array<BackupAuthenticatorCategory>;
  CustomIcons: Array<BackupCustomIcon>;
}

export function createBackupDocument(vault: VaultData): BackupDocument {
  const authenticators: Array<BackupAuthenticator> = [];
  for (const item of vault.authenticators) {
    const backupItem: BackupAuthenticator = {
      Type: numberForType(item.type),
      Icon: item.icon.length > 0 ? item.icon : null,
      Issuer: item.issuer,
      Username: item.username.length > 0 ? item.username : null,
      Secret: item.secret,
      Pin: item.pin.length > 0 ? item.pin : null,
      Algorithm: numberForAlgorithm(item.algorithm),
      Digits: item.digits,
      Period: item.period,
      Counter: item.counter,
      Ranking: item.ranking,
      CopyCount: item.copyCount
    };
    authenticators.push(backupItem);
  }
  const categories: Array<BackupCategory> = [];
  for (const item of vault.categories) {
    const backupCategory: BackupCategory = {
      Id: item.id,
      Name: item.name,
      Ranking: item.ranking
    };
    categories.push(backupCategory);
  }
  const categoryById = new Map<string, AuthenticatorCategory>();
  for (const category of vault.categories) {
    categoryById.set(category.id, category);
  }
  const authenticatorCategories: Array<BackupAuthenticatorCategory> = [];
  for (const item of vault.authenticators) {
    if (item.categoryId.length > 0 && categoryById.has(item.categoryId)) {
      const link: BackupAuthenticatorCategory = {
        CategoryId: item.categoryId,
        AuthenticatorSecret: item.secret,
        Ranking: item.ranking
      };
      authenticatorCategories.push(link);
    }
  }
  const customIcons: Array<BackupCustomIcon> = [];
  for (const item of vault.customIcons) {
    const icon: BackupCustomIcon = { Id: item.id, Data: item.data };
    customIcons.push(icon);
  }
  const document: BackupDocument = {
    Authenticators: authenticators,
    Categories: categories,
    AuthenticatorCategories: authenticatorCategories,
    CustomIcons: customIcons
  };
  return document;
}

function numberForType(type: AuthenticatorType): number {
  switch (type) {
    case 'HOTP':
      return 1;
    case 'TOTP':
      return 2;
    case 'mOTP':
      return 3;
    case 'Steam':
      return 4;
    default:
      return 5;
  }
}

function numberForAlgorithm(algorithm: OtpAlgorithm): number {
  switch (algorithm) {
    case 'SHA256':
      return 1;
    case 'SHA512':
      return 2;
    default:
      return 0;
  }
}
