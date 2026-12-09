import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { curves, promptAction } from '@kit.ArkUI';
import { resourceManager } from '@kit.LocalizationKit';
import { AuthenticatorRecord, utf8Bytes, VaultData } from '../../model/otp';
import { AppPreferences, AuthenticatorCardLayout, AuthenticatorCardSize, AuthenticatorSortMode, AuthenticatorViewMode, ThemeMode, VaultStore } from '../../model/store';
import { DEFAULT_ICON_KEYS, SVG_ICON_KEYS } from '../../model/iconcatalog';
import { hasDarkIcon, iconKeyForIssuer, isDefaultIconKey } from '../../model/iconresolver';
import { ExternalImportFormat, labelForFormat } from '../../model/imports';
import { countResourceName, formatLocalizedText, languageForLocale } from '../Localization';
import { sha1 } from '@noble/hashes/legacy.js';
import * as AccountActions from '../actions/AccountActions';
import * as AccountIconActions from '../actions/AccountIconActions';
import { type IndexPageContext } from './IndexTypes';
import { pageBackgroundColor } from './SystemAppearance';
import { PAGE_TRANSITION_DURATION } from './PageMotion';

export function language(page: IndexPageContext): 'zh' | 'en' {
    // Reading the revision makes resource lookups reactive to configuration updates.
    const revision = page.localeRevision;
    try {
      const context = page.getUIContext().getHostContext() as common.UIAbilityContext;
      return languageForLocale(context.resourceManager.getConfigurationSync().locale);
    } catch (error) {
      console.error(`Unable to read system locale; falling back to English: ${JSON.stringify(error)}`);
      return 'en';
    }
  }

export function tr(page: IndexPageContext, name: string, values: Array<string | number> = []): string {
    const currentLanguage = language(page);
    const context = page.getUIContext().getHostContext() as common.UIAbilityContext;
    if (page.translatedResources === null || page.translatedLanguage !== currentLanguage) {
      const config = context.resourceManager.getOverrideConfiguration();
      config.locale = currentLanguage === 'zh' ? 'zh-Hans' : 'en';
      page.translatedResources = context.resourceManager.getOverrideResourceManager(config);
      page.translatedLanguage = currentLanguage;
    }
    return formatLocalizedText(page.translatedResources.getStringByNameSync(name), values);
  }

export function trCount(page: IndexPageContext, name: string, counts: Array<number>, values: Array<string | number>): string {
    return tr(page, countResourceName(name, language(page), counts), values);
  }

export function importFormatLabel(page: IndexPageContext, format: ExternalImportFormat): string {
    return format === 'uri-list' ? tr(page, 'uri_list_label') : labelForFormat(format);
  }

export function animateUiTransition(page: IndexPageContext, update: () => void): void {
    try {
      page.getUIContext().animateTo({
        duration: 350,
        curve: curves.springMotion(0.35, 1, 0)
      }, update);
    } catch (error) {
      console.error(`Unable to animate UI transition: ${JSON.stringify(error)}`);
      update();
    }
  }

export function fadeTransition(page: IndexPageContext): TransitionEffect {
    return TransitionEffect.OPACITY.animation({
      duration: 350,
      curve: curves.springMotion(0.35, 1, 0)
    });
  }

export function animatePageTransition(page: IndexPageContext, update: () => void): void {
    try {
      page.getUIContext().animateTo({
        duration: PAGE_TRANSITION_DURATION,
        curve: Curve.Linear
      }, update);
    } catch (error) {
      console.error(`Unable to animate page transition: ${JSON.stringify(error)}`);
      update();
    }
  }

export function pageFadeTransition(): TransitionEffect {
    return TransitionEffect.OPACITY.animation({
      duration: PAGE_TRANSITION_DURATION,
      curve: Curve.Linear
    });
  }

export async function initialize(page: IndexPageContext): Promise<void> {
    try {
      if (page.context === null) {
        throw new Error('Unable to access the application context.');
      }
      page.store = await VaultStore.open(page.context);
      page.vault = await page.store.load();
      const themeMode = await page.store.loadThemeMode();
      applyTheme(page, themeMode);
      const preferences = await page.store.loadAppPreferences();
      page.viewMode = 'default';
      page.sortMode = preferences.sortMode;
      page.codeGroupSize = preferences.codeGroupSize;
      page.showUsernames = preferences.showUsernames;
      page.tapToCopy = preferences.tapToCopy;
      page.lockOrdering = preferences.lockOrdering;
      page.cardSize = preferences.cardSize;
      page.cardLayout = preferences.cardLayout;
      page.iconPacks = await page.store.loadIconPacks();
    } catch (error) {
      showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export function refreshSystemTheme(page: IndexPageContext): void {
    if (page.context === null) {
      throw new Error('Unable to access the application context.');
    }
    page.darkMode = page.context.resourceManager.getConfigurationSync().colorMode === resourceManager.ColorMode.DARK;
  }

export function applyTheme(page: IndexPageContext, mode: ThemeMode): void {
    if (page.context === null) {
      throw new Error('Unable to access the application context.');
    }
    const colorMode = mode === 'dark' ? ConfigurationConstant.ColorMode.COLOR_MODE_DARK :
      mode === 'light' ? ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT :
        ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
    page.context.getApplicationContext().setColorMode(colorMode);
    page.themeMode = mode;
    if (mode === 'system') {
      refreshSystemTheme(page);
    } else {
      page.darkMode = mode === 'dark';
    }
  }

export const BOTTOM_BAR_CONTENT_OFFSET: number = 112;

export function showBottomTabs(selectedTabIndex: number, settingsPage: string, showGuide: boolean): boolean {
    return !showGuide && (selectedTabIndex !== 1 || settingsPage === 'main');
  }

export function pageColor(page: IndexPageContext): string {
    return pageBackgroundColor(page.darkMode);
  }

export function surfaceColor(page: IndexPageContext): string {
    return page.darkMode ? '#202327' : '#FFFFFF';
  }

export function primaryTextColor(page: IndexPageContext): string {
    return page.darkMode ? '#E8EAED' : '#202124';
  }

export function secondaryTextColor(page: IndexPageContext): string {
    return page.darkMode ? '#BDC1C6' : '#5F6368';
  }

export function primaryColor(page: IndexPageContext): string {
    return page.darkMode ? '#7AB8FF' : '#0024D5';
  }

export function iconTealColor(page: IndexPageContext): string {
    return page.darkMode ? '#00B48F' : '#007A63';
  }

export function iconCyanColor(page: IndexPageContext): string {
    return page.darkMode ? '#00A9EB' : '#00759A';
  }

export function iconRoseColor(page: IndexPageContext): string {
    return page.darkMode ? '#F06473' : '#B33950';
  }

export function iconPurpleColor(page: IndexPageContext): string {
    return page.darkMode ? '#D69AB9' : '#954F72';
  }

export function iconGoldColor(page: IndexPageContext): string {
    return page.darkMode ? '#F5D34C' : '#806500';
  }

export function accentSoftColor(page: IndexPageContext): string {
    return page.darkMode ? '#173A63' : '#DCEBFA';
  }

export function onAccentSoftColor(page: IndexPageContext): string {
    return page.darkMode ? '#E1F0FF' : '#003B71';
  }

export async function saveVault(page: IndexPageContext, vault: VaultData = page.vault): Promise<void> {
    if (page.store === null) {
      throw new Error('The local data store is not ready yet.');
    }
    page.vault = await page.store.save(vault);
    if (page.vault.authenticators.length === 0) {
      page.searchText = '';
    }
    page.iconSourceCache.clear();
  }

export function showToast(page: IndexPageContext, message: string): void {
    try {
      page.getUIContext().getPromptAction().showToast({
        message, duration: 4000, showMode: promptAction.ToastShowMode.TOP_MOST
      });
    } catch (error) {
      console.error('Unable to show toast; displaying an alert instead.');
      page.getUIContext().showAlertDialog({
        message,
        confirm: { value: tr(page, 'ui_000'), action: () => {} }
      });
    }
  }

export function customIconSource(page: IndexPageContext, iconValue: string): string {
    if (!iconValue.startsWith('@')) {
      return '';
    }
    const id = iconValue.substring(1);
    const cached = page.iconSourceCache.get(id);
    if (cached !== undefined) {
      return cached;
    }
    const icon = page.vault.customIcons.find((item) => item.id === id);
    if (icon === undefined || icon.data.length === 0) {
      return '';
    }
    const source = AccountIconActions.iconImageSource(page, icon.data);
    page.iconSourceCache.set(id, source);
    return source;
  }

export function defaultIconSource(page: IndexPageContext, iconKey: string) {
    const key = isDefaultIconKey(iconKey) ? iconKey : 'default';
    const fileName = page.darkMode && hasDarkIcon(key) ? `${key}_dark` : key;
    const extension = SVG_ICON_KEYS.includes(key) ? 'svg' : 'png';
    return $rawfile(`icons/${fileName}.${extension}`);
  }

export function defaultIconKey(page: IndexPageContext, item: AuthenticatorRecord): string {
    if (item.icon.length > 0 && !item.icon.startsWith('@') && isDefaultIconKey(item.icon)) {
      return item.icon;
    }
    return iconKeyForIssuer(item.issuer);
  }

export function filteredDefaultIconKeys(page: IndexPageContext): Array<string> {
    const query = page.iconSearchText.trim().toLocaleLowerCase();
    return DEFAULT_ICON_KEYS.filter((key) => query.length === 0 || key.includes(query));
  }

export function customIconId(page: IndexPageContext, data: string): string {
    const digest = sha1(utf8Bytes(data)) as Uint8Array;
    let id = '';
    for (let index = 0; index < 4; index++) {
      const byte = digest[index];
      if (byte !== undefined) {
        id += byte.toString(16).padStart(2, '0');
      }
    }
    return id;
  }

export function visibleAuthenticators(page: IndexPageContext): Array<AuthenticatorRecord> {
    const query = page.searchText.trim().toLocaleLowerCase();
    const filtered = page.vault.authenticators
      .filter((item) => page.selectedCategoryId.length === 0 ||
        (page.selectedCategoryId === '__uncategorized__' ? item.categoryId.length === 0 :
          item.categoryId === page.selectedCategoryId))
      .filter((item) => query.length === 0 ||
        item.issuer.toLocaleLowerCase().includes(query) ||
        item.username.toLocaleLowerCase().includes(query));
    switch (page.sortMode) {
      case 'za':
        return filtered.sort((left, right) => right.issuer.localeCompare(left.issuer));
      case 'mostCopied':
        return filtered.sort((left, right) => right.copyCount - left.copyCount ||
          left.issuer.localeCompare(right.issuer));
      case 'leastCopied':
        return filtered.sort((left, right) => left.copyCount - right.copyCount ||
          left.issuer.localeCompare(right.issuer));
      case 'custom':
        return filtered.sort((left, right) => left.ranking - right.ranking);
      default:
        return filtered.sort((left, right) => left.issuer.localeCompare(right.issuer));
    }
  }

export async function saveAppPreferences(page: IndexPageContext, viewMode: AuthenticatorViewMode = page.viewMode,
    sortMode: AuthenticatorSortMode = page.sortMode, codeGroupSize: number = page.codeGroupSize,
    showUsernames: boolean = page.showUsernames, tapToCopy: boolean = page.tapToCopy,
    lockOrdering: boolean = page.lockOrdering, cardSize: AuthenticatorCardSize = page.cardSize,
    cardLayout: AuthenticatorCardLayout = page.cardLayout): Promise<void> {
    try {
      if (page.store === null) {
        throw new Error('The local data store is not ready yet.');
      }
      const preferences: AppPreferences = {
        viewMode, sortMode, codeGroupSize, showUsernames, tapToCopy, lockOrdering, cardSize, cardLayout
      };
      await page.store.saveAppPreferences(preferences);
      page.viewMode = viewMode;
      page.sortMode = sortMode;
      page.codeGroupSize = codeGroupSize;
      page.showUsernames = showUsernames;
      page.tapToCopy = tapToCopy;
      page.lockOrdering = lockOrdering;
      page.cardSize = cardSize;
      page.cardLayout = cardLayout;
    } catch (error) {
      showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export async function saveCardPreferences(page: IndexPageContext, cardSize: AuthenticatorCardSize,
    cardLayout: AuthenticatorCardLayout): Promise<void> {
    await saveAppPreferences(page, page.viewMode, page.sortMode, page.codeGroupSize,
      page.showUsernames, page.tapToCopy, page.lockOrdering, cardSize, cardLayout);
  }

export function titleForCategory(page: IndexPageContext): string {
    if (page.selectedCategoryId.length === 0) {
      return tr(page, 'ui_001');
    }
    if (page.selectedCategoryId === '__uncategorized__') {
      return tr(page, 'ui_002');
    }
    const category = page.vault.categories.find((item) => item.id === page.selectedCategoryId);
    return category === undefined ? tr(page, 'ui_001') : category.name;
  }
