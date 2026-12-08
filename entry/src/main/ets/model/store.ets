import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { AuthenticatorCategory, AuthenticatorRecord, CustomIcon, emptyVault, validateAuthenticator, VaultData } from './otp';
import { IconPack, IconPackEntry } from './iconpack';

const PREFERENCES_NAME = 'authenticator_vault';
const VAULT_KEY = 'vault';
const APP_PREFERENCES_KEY = 'appPreferences';
const ICON_PACKS_KEY = 'iconPacks';

export type AuthenticatorViewMode = 'default' | 'compact' | 'tile';
export type AuthenticatorSortMode = 'az' | 'za' | 'mostCopied' | 'leastCopied' | 'custom';
export type ThemeMode = 'system' | 'light' | 'dark';
export type AuthenticatorCardSize = 'large' | 'medium' | 'small';
export type AuthenticatorCardLayout = 'layout1' | 'layout2' | 'layout3';

export const DEFAULT_CARD_SIZE: AuthenticatorCardSize = 'medium';
export const DEFAULT_CARD_LAYOUT: AuthenticatorCardLayout = 'layout1';

export function resolveCardSize(value: string | number | boolean | undefined): AuthenticatorCardSize {
  if (value === undefined) {
    return DEFAULT_CARD_SIZE;
  }
  if (value === 'large' || value === 'medium' || value === 'small') {
    return value;
  }
  throw new Error('Stored application preferences are invalid.');
}

export function resolveCardLayout(value: string | number | boolean | undefined): AuthenticatorCardLayout {
  if (value === undefined) {
    return DEFAULT_CARD_LAYOUT;
  }
  if (value === 'layout1' || value === 'layout2' || value === 'layout3') {
    return value;
  }
  throw new Error('Stored application preferences are invalid.');
}

export function parseThemeMode(value: preferences.ValueType): ThemeMode {
  if (value === 'system' || value === 'light' || value === 'dark') {
    return value;
  }
  if (typeof value === 'boolean') {
    return value ? 'dark' : 'light';
  }
  throw new Error('Stored appearance setting has an invalid format.');
}

export function resolveThemeMode(value: preferences.ValueType | undefined,
  legacy: preferences.ValueType | undefined): ThemeMode {
  if (value !== undefined) {
    if (typeof value !== 'string') {
      throw new Error('Stored appearance setting has an invalid format.');
    }
    return parseThemeMode(value);
  }
  if (legacy !== undefined) {
    if (typeof legacy !== 'boolean') {
      throw new Error('Stored appearance setting has an invalid format.');
    }
    return parseThemeMode(legacy);
  }
  return 'system';
}

export interface AppPreferences {
  viewMode: AuthenticatorViewMode;
  sortMode: AuthenticatorSortMode;
  codeGroupSize: number;
  showUsernames: boolean;
  tapToCopy: boolean;
  lockOrdering: boolean;
  cardSize: AuthenticatorCardSize;
  cardLayout: AuthenticatorCardLayout;
}

const DEFAULT_APP_PREFERENCES: AppPreferences = {
  viewMode: 'default',
  sortMode: 'az',
  codeGroupSize: 3,
  showUsernames: true,
  tapToCopy: true,
  lockOrdering: false,
  cardSize: DEFAULT_CARD_SIZE,
  cardLayout: DEFAULT_CARD_LAYOUT
};

export class VaultStore {
  private readonly preferencesStore: preferences.Preferences;

  private constructor(preferencesStore: preferences.Preferences) {
    this.preferencesStore = preferencesStore;
  }

  static async open(context: common.UIAbilityContext): Promise<VaultStore> {
    try {
      const preferencesStore = await preferences.getPreferences(context, PREFERENCES_NAME);
      return new VaultStore(preferencesStore);
    } catch (error) {
      throw new Error(`Unable to open the local data store: ${error}`);
    }
  }

  private async read(key: string, defaultValue: preferences.ValueType): Promise<preferences.ValueType> {
    try {
      return await this.preferencesStore.get(key, defaultValue);
    } catch (error) {
      throw new Error(`Unable to read local data (${key}): ${error}`);
    }
  }

  private async write(key: string, value: preferences.ValueType): Promise<void> {
    try {
      await this.preferencesStore.put(key, value);
      await this.preferencesStore.flush();
    } catch (error) {
      throw new Error(`Unable to save local data (${key}): ${error}`);
    }
  }

  async load(): Promise<VaultData> {
    const storedValue = await this.read(VAULT_KEY, '');
    if (typeof storedValue !== 'string') {
      throw new Error('Stored authenticator data has an invalid format.');
    }
    if (storedValue.length === 0) {
      return emptyVault();
    }

    const saved = JSON.parse(storedValue) as VaultData;
    if (!Array.isArray(saved.authenticators) || !Array.isArray(saved.categories) ||
      !Array.isArray(saved.customIcons)) {
      throw new Error('Stored authenticator data is invalid.');
    }
    return this.validateVault(saved);
  }

  async save(vault: VaultData): Promise<VaultData> {
    const validated = this.validateVault(vault);
    await this.write(VAULT_KEY, JSON.stringify(validated));
    return validated;
  }

  async loadThemeMode(): Promise<ThemeMode> {
    let hasTheme: boolean;
    let hasLegacy: boolean;
    try {
      hasTheme = await this.preferencesStore.has('themeMode');
      hasLegacy = await this.preferencesStore.has('darkMode');
    } catch (error) {
      throw new Error(`Unable to read local data (appearance): ${error}`);
    }
    const value = hasTheme ? await this.read('themeMode', '') : undefined;
    const legacy = !hasTheme && hasLegacy ? await this.read('darkMode', false) : undefined;
    return resolveThemeMode(value, legacy);
  }

  async saveThemeMode(mode: ThemeMode): Promise<void> {
    await this.write('themeMode', mode);
  }

  async loadAppPreferences(): Promise<AppPreferences> {
    const storedValue = await this.read(APP_PREFERENCES_KEY, '');
    if (typeof storedValue !== 'string') {
      throw new Error('Stored application preferences have an invalid format.');
    }
    if (storedValue.length === 0) {
      return {
        viewMode: DEFAULT_APP_PREFERENCES.viewMode,
        sortMode: DEFAULT_APP_PREFERENCES.sortMode,
        codeGroupSize: DEFAULT_APP_PREFERENCES.codeGroupSize,
        showUsernames: DEFAULT_APP_PREFERENCES.showUsernames,
        tapToCopy: DEFAULT_APP_PREFERENCES.tapToCopy,
        lockOrdering: DEFAULT_APP_PREFERENCES.lockOrdering,
        cardSize: DEFAULT_APP_PREFERENCES.cardSize,
        cardLayout: DEFAULT_APP_PREFERENCES.cardLayout
      };
    }

    const parsed: Object = JSON.parse(storedValue);
    if (typeof parsed !== 'object' || parsed === null) {
      throw new Error('Stored application preferences are invalid.');
    }
    const value = parsed as Record<string, string | number | boolean>;
    const viewMode = value['viewMode'];
    const sortMode = value['sortMode'];
    const codeGroupSize = value['codeGroupSize'];
    const showUsernames = value['showUsernames'];
    const tapToCopy = value['tapToCopy'];
    const lockOrdering = value['lockOrdering'];
    if ((viewMode !== 'default' && viewMode !== 'compact' && viewMode !== 'tile') ||
      (sortMode !== 'az' && sortMode !== 'za' && sortMode !== 'mostCopied' &&
        sortMode !== 'leastCopied' && sortMode !== 'custom') ||
      (codeGroupSize !== 0 && codeGroupSize !== 2 && codeGroupSize !== 3 && codeGroupSize !== 4 &&
        codeGroupSize !== -2 && codeGroupSize !== -3) ||
      typeof showUsernames !== 'boolean' || typeof tapToCopy !== 'boolean' ||
      typeof lockOrdering !== 'boolean') {
      throw new Error('Stored application preferences are invalid.');
    }
    const cardSize = resolveCardSize(value['cardSize']);
    const cardLayout = resolveCardLayout(value['cardLayout']);
    return { viewMode, sortMode, codeGroupSize, showUsernames, tapToCopy, lockOrdering, cardSize, cardLayout };
  }

  async saveAppPreferences(value: AppPreferences): Promise<void> {
    if ((value.viewMode !== 'default' && value.viewMode !== 'compact' && value.viewMode !== 'tile') ||
      (value.sortMode !== 'az' && value.sortMode !== 'za' && value.sortMode !== 'mostCopied' &&
        value.sortMode !== 'leastCopied' && value.sortMode !== 'custom') ||
      (value.codeGroupSize !== 0 && value.codeGroupSize !== 2 && value.codeGroupSize !== 3 &&
        value.codeGroupSize !== 4 && value.codeGroupSize !== -2 && value.codeGroupSize !== -3) ||
      typeof value.showUsernames !== 'boolean' || typeof value.tapToCopy !== 'boolean' ||
      typeof value.lockOrdering !== 'boolean' ||
      (value.cardSize !== 'large' && value.cardSize !== 'medium' && value.cardSize !== 'small') ||
      (value.cardLayout !== 'layout1' && value.cardLayout !== 'layout2' && value.cardLayout !== 'layout3')) {
      throw new Error('Application preferences contain an unsupported value.');
    }
    await this.write(APP_PREFERENCES_KEY, JSON.stringify(value));
  }

  async loadIconPacks(): Promise<Array<IconPack>> {
    const storedValue = await this.read(ICON_PACKS_KEY, '');
    if (typeof storedValue !== 'string') {
      throw new Error('Stored icon-pack data has an invalid format.');
    }
    if (storedValue.length === 0) {
      return [];
    }
    const parsed: Object = JSON.parse(storedValue);
    if (!Array.isArray(parsed)) {
      throw new Error('Stored icon-pack data is invalid.');
    }
    return this.validateIconPacks(parsed as Array<IconPack>);
  }

  async saveIconPacks(iconPacks: Array<IconPack>): Promise<void> {
    const validated = this.validateIconPacks(iconPacks);
    await this.write(ICON_PACKS_KEY, JSON.stringify(validated));
  }

  private validateVault(vault: VaultData): VaultData {
    const authenticators = vault.authenticators.map((item: AuthenticatorRecord) => validateAuthenticator(item));
    const categories: Array<AuthenticatorCategory> = [];
    for (const item of vault.categories) {
      const category: AuthenticatorCategory = {
        id: item.id.trim(),
        name: item.name.trim(),
        ranking: item.ranking
      };
      categories.push(category);
    }
    const categoryIds = new Set<string>();
    const categoryNames = new Set<string>();
    for (const category of categories) {
      const normalisedName = category.name.toLocaleLowerCase();
      if (category.id.length === 0 || category.name.length === 0 ||
        categoryIds.has(category.id) || categoryNames.has(normalisedName)) {
        throw new Error('Categories must have unique non-empty names and IDs.');
      }
      categoryIds.add(category.id);
      categoryNames.add(normalisedName);
    }

    const secrets = new Set<string>();
    for (const item of authenticators) {
      if (secrets.has(item.secret)) {
        throw new Error('Authenticator secrets must be unique.');
      }
      if (item.categoryId.length > 0 && !categoryIds.has(item.categoryId)) {
        throw new Error('An authenticator refers to a category that no longer exists.');
      }
      secrets.add(item.secret);
    }

    const customIcons: Array<CustomIcon> = [];
    for (const item of vault.customIcons) {
      const icon: CustomIcon = { id: item.id, data: item.data };
      customIcons.push(icon);
    }
    const result: VaultData = {
      authenticators,
      categories,
      customIcons
    };
    return result;
  }

  private validateIconPacks(iconPacks: Array<IconPack>): Array<IconPack> {
    const names = new Set<string>();
    const validated: Array<IconPack> = [];
    for (const item of iconPacks) {
      if (item === undefined || item === null || typeof item.name !== 'string' ||
        typeof item.description !== 'string' || typeof item.url !== 'string' ||
        !Array.isArray(item.icons)) {
        throw new Error('Stored icon-pack data is invalid.');
      }
      const name = item.name.trim();
      const normalizedName = name.toLocaleLowerCase();
      if (name.length === 0 || item.icons.length === 0 || names.has(normalizedName)) {
        throw new Error('Icon packs must have unique non-empty names and icons.');
      }
      names.add(normalizedName);
      const iconNames = new Set<string>();
      const icons: Array<IconPackEntry> = [];
      for (const icon of item.icons) {
        if (icon === undefined || icon === null || typeof icon.name !== 'string' ||
          typeof icon.data !== 'string') {
          throw new Error('Stored icon-pack entries are invalid.');
        }
        const iconName = icon.name.trim();
        if (iconName.length === 0 || icon.data.length === 0 || iconNames.has(iconName)) {
          throw new Error('Icon packs contain an invalid or duplicate icon.');
        }
        iconNames.add(iconName);
        icons.push({ name: iconName, data: icon.data });
      }
      validated.push({
        name,
        description: item.description,
        url: item.url,
        icons
      });
    }
    return validated;
  }
}
