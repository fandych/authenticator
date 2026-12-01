import { common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { fileIo, picker } from '@kit.CoreFileKit';
import { scanBarcode, scanCore } from '@kit.ScanKit';
import { curves, promptAction } from '@kit.ArkUI';
import { resourceManager } from '@kit.LocalizationKit';
import { AuthenticatorCategory, AuthenticatorPatch, AuthenticatorRecord, AuthenticatorType, authenticatorUri, categoryIdForName, computeOtp, copyAuthenticator, copyVault, createAuthenticator, emptyVault, exportOtpUriList, mergeVaults, OtpAlgorithm, parseOtpUri, patchAuthenticator, utf8Bytes, validateAuthenticator, VaultData } from '../model/otp';
import { parseGoogleMigrationUri } from '../model/migration';
import { decryptAuthPro, decryptFunBackup, encryptFunBackup } from '../model/backup';
import { AppPreferences, AuthenticatorSortMode, AuthenticatorViewMode, VaultStore } from '../model/store';
import { IconPack, IconPackEntry, parseStratumIconPack } from '../model/iconpack';
import { DEFAULT_ICON_KEYS } from '../model/iconcatalog';
import { hasDarkIcon, iconKeyForIssuer, isDefaultIconKey } from '../model/iconresolver';
import { convertExternalBackup, detectImportFormat, EXTERNAL_IMPORT_OPTIONS, ExternalImportFormat, ExternalImportOption, ImportPasswordRequiredError, labelForFormat } from '../model/imports';
import { localizeErrorMessage } from '../model/messages';
import { countResourceName, formatLocalizedText, languageForLocale } from './Localization';
import { sha1 } from '@noble/hashes/legacy.js';
import bundleManager from '@ohos.bundle.bundleManager';
import util from '@ohos.util';

const TYPES: Array<AuthenticatorType> = ['TOTP', 'HOTP', 'mOTP', 'Steam', 'Yandex'];
const ALGORITHMS: Array<OtpAlgorithm> = ['SHA1', 'SHA256', 'SHA512'];

interface SortOption {
  mode: AuthenticatorSortMode;
  label: string;
}

interface ErrorDetails {
  code?: number;
  message?: string;
}

class LocalizedUiError extends Error {}

@Entry
@Component
struct Index {
  @StorageLink('localeRevision') private localeRevision: number = 0;
  @State private vault: VaultData = emptyVault();
  @State private darkMode: boolean = false;
  @State private nowSeconds: number = Math.floor(Date.now() / 1000);
  @State private searchVisible: boolean = false;
  @State private searchText: string = '';
  @State private selectedCategoryId: string = '';
  @State private showSettings: boolean = false;
  @State private showCategoryMenu: boolean = false;
  @State private showMainMenu: boolean = false;
  @State private showAddMenu: boolean = false;
  @State private showSortMenu: boolean = false;
  @State private showImportMenu: boolean = false;
  @State private showGuide: boolean = false;
  @State private accountMenuId: string = '';
  @State private reorderId: string = '';
  @State private categoryAssignmentId: string = '';
  @State private showAdvancedOptions: boolean = false;
  @State private showTypeOptions: boolean = false;
  @State private settingsPage: string = 'main';
  @State private appVersion: string = '';
  @State private viewMode: AuthenticatorViewMode = 'default';
  @State private sortMode: AuthenticatorSortMode = 'az';
  @State private codeGroupSize: number = 3;
  @State private showUsernames: boolean = true;
  @State private tapToCopy: boolean = true;
  @State private lockOrdering: boolean = false;
  @State private showEditor: boolean = false;
  @State private showUriEditor: boolean = false;
  @State private showPasswordDialog: boolean = false;
  @State private showRestoreDialog: boolean = false;
  @State private showDeleteDialog: boolean = false;
  @State private showMigrationDialog: boolean = false;
  @State private showIconPicker: boolean = false;
  @State private showQrCodeDialog: boolean = false;
  @State private showQrCopyWarning: boolean = false;
  @State private showUrlExportWarning: boolean = false;
  @State private showIconPackDeleteDialog: boolean = false;
  @State private isBackupBusy: boolean = false;
  @State private isIconPackBusy: boolean = false;
  @State private editor: AuthenticatorRecord = createAuthenticator();
  @State private editingId: string = '';
  @State private uriText: string = '';
  @State private categoryName: string = '';
  @State private assignmentCategoryName: string = '';
  @State private password: string = '';
  @State private backupAction: string = '';
  @State private pendingBackupUri: string = '';
  @State private pendingDeleteId: string = '';
  @State private pendingRestoreVault: VaultData = emptyVault();
  @State private pendingMigrationAccounts: Array<AuthenticatorRecord> = [];
  @State private iconPacks: Array<IconPack> = [];
  @State private iconPickerAuthenticatorId: string = '';
  @State private selectedIconPackName: string = '';
  @State private iconSearchText: string = '';
  @State private pendingIconPackDeleteName: string = '';
  @State private pendingExternalImportFormat: ExternalImportFormat = 'uri-list';
  @State private pendingExternalImportUri: string = '';
  @State private busyMessage: string = '';
  @State private qrUri: string = '';
  @State private digitsText: string = '6';
  @State private periodText: string = '30';
  @State private counterText: string = '0';

  private store: VaultStore | null = null;
  private context: common.UIAbilityContext | null = null;
  private timerId: number = -1;
  private readonly base64Helper: util.Base64Helper = new util.Base64Helper();
  private readonly iconSourceCache: Map<string, string> = new Map<string, string>();
  private translatedResources: resourceManager.ResourceManager | null = null;
  private translatedLanguage: string = '';

  private language(): 'zh' | 'en' {
    // Reading the revision makes resource lookups reactive to configuration updates.
    const revision = this.localeRevision;
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      return languageForLocale(context.resourceManager.getConfigurationSync().locale);
    } catch (error) {
      console.error(`Unable to read system locale; falling back to English: ${JSON.stringify(error)}`);
      return 'en';
    }
  }

  private tr(name: string, values: Array<string | number> = []): string {
    const language = this.language();
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    if (this.translatedResources === null || this.translatedLanguage !== language) {
      const config = context.resourceManager.getOverrideConfiguration();
      config.locale = language === 'zh' ? 'zh-Hans' : 'en';
      this.translatedResources = context.resourceManager.getOverrideResourceManager(config);
      this.translatedLanguage = language;
    }
    return formatLocalizedText(this.translatedResources.getStringByNameSync(name), values);
  }

  private trCount(name: string, counts: Array<number>, values: Array<string | number>): string {
    return this.tr(countResourceName(name, this.language(), counts), values);
  }

  private importFormatLabel(format: ExternalImportFormat): string {
    return format === 'uri-list' ? this.tr('uri_list_label') : labelForFormat(format);
  }

  aboutToAppear(): void {
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      this.appVersion = bundleManager.getBundleInfoForSelfSync(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT).versionName;
    } catch (error) {
      console.error(`Unable to read the application version: ${JSON.stringify(error)}`);
      this.appVersion = this.tr('about_version_unavailable');
    }
    this.timerId = setInterval(() => {
      this.nowSeconds = Math.floor(Date.now() / 1000);
    }, 1000);
    this.initialize();
  }

  aboutToDisappear(): void {
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  onBackPress(): boolean {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return true;
    }
    if (this.showUrlExportWarning) {
      this.showUrlExportWarning = false;
    } else if (this.showQrCopyWarning) {
      this.showQrCopyWarning = false;
    } else if (this.showQrCodeDialog) {
      this.closeQrCode();
    } else if (this.showIconPackDeleteDialog) {
      this.showIconPackDeleteDialog = false;
    } else if (this.showIconPicker) {
      this.showIconPicker = false;
      this.iconPickerAuthenticatorId = '';
    } else if (this.showMigrationDialog) {
      this.cancelMigration();
    } else if (this.showDeleteDialog) {
      this.showDeleteDialog = false;
    } else if (this.showRestoreDialog) {
      this.cancelRestore();
    } else if (this.showPasswordDialog) {
      this.showPasswordDialog = false;
      this.password = '';
    } else if (this.showUriEditor) {
      this.showUriEditor = false;
      this.uriText = '';
    } else if (this.showTypeOptions) {
      this.showTypeOptions = false;
    } else if (this.showEditor) {
      this.showEditor = false;
      this.showAdvancedOptions = false;
      this.showTypeOptions = false;
    } else if (this.categoryAssignmentId.length > 0) {
      this.categoryAssignmentId = '';
    } else if (this.reorderId.length > 0) {
      this.reorderId = '';
    } else if (this.accountMenuId.length > 0) {
      this.accountMenuId = '';
    } else if (this.showSortMenu) {
      this.showSortMenu = false;
    } else if (this.showGuide) {
      this.showGuide = false;
    } else if (this.showImportMenu) {
      this.showImportMenu = false;
    } else if (this.showAddMenu) {
      this.showAddMenu = false;
    } else if (this.showMainMenu) {
      this.showMainMenu = false;
    } else if (this.showCategoryMenu) {
      this.showCategoryMenu = false;
    } else if (this.showSettings) {
      if (this.settingsPage !== 'main') {
        this.settingsPage = 'main';
      } else {
        this.showSettings = false;
      }
    } else if (this.searchVisible) {
      this.searchVisible = false;
      this.searchText = '';
    } else {
      return false;
    }
    return true;
  }

  private async initialize(): Promise<void> {
    try {
      if (this.context === null) {
        throw new Error('Unable to access the application context.');
      }
      this.store = await VaultStore.open(this.context);
      this.vault = await this.store.load();
      this.darkMode = await this.store.loadDarkMode();
      const preferences = await this.store.loadAppPreferences();
      this.viewMode = preferences.viewMode;
      this.sortMode = preferences.sortMode;
      this.codeGroupSize = preferences.codeGroupSize;
      this.showUsernames = preferences.showUsernames;
      this.tapToCopy = preferences.tapToCopy;
      this.lockOrdering = preferences.lockOrdering;
      this.iconPacks = await this.store.loadIconPacks();
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private pageColor(): string {
    return this.darkMode ? '#111418' : '#F1F3F5';
  }

  private surfaceColor(): string {
    return this.darkMode ? '#202327' : '#FFFFFF';
  }

  private primaryTextColor(): string {
    return this.darkMode ? '#E8EAED' : '#202124';
  }

  private secondaryTextColor(): string {
    return this.darkMode ? '#BDC1C6' : '#5F6368';
  }

  private primaryColor(): string {
    return this.darkMode ? '#7AB8FF' : '#0024D5';
  }

  private iconTealColor(): string {
    return this.darkMode ? '#00B48F' : '#007A63';
  }

  private iconCyanColor(): string {
    return this.darkMode ? '#00A9EB' : '#00759A';
  }

  private iconRoseColor(): string {
    return this.darkMode ? '#F06473' : '#B33950';
  }

  private iconPurpleColor(): string {
    return this.darkMode ? '#D69AB9' : '#954F72';
  }

  private iconGoldColor(): string {
    return this.darkMode ? '#F5D34C' : '#806500';
  }

  private accentSoftColor(): string {
    return this.darkMode ? '#173A63' : '#DCEBFA';
  }

  private onAccentSoftColor(): string {
    return this.darkMode ? '#E1F0FF' : '#003B71';
  }

  private async saveVault(vault: VaultData = this.vault): Promise<void> {
    if (this.store === null) {
      throw new Error('The local data store is not ready yet.');
    }
    this.vault = await this.store.save(vault);
    this.iconSourceCache.clear();
  }

  private showToast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({
        message, duration: 4000, showMode: promptAction.ToastShowMode.TOP_MOST
      });
    } catch (error) {
      console.error('Unable to show toast; displaying an alert instead.');
      this.getUIContext().showAlertDialog({
        message,
        confirm: { value: this.tr('ui_000'), action: () => {} }
      });
    }
  }

  private customIconSource(iconValue: string): string {
    if (!iconValue.startsWith('@')) {
      return '';
    }
    const id = iconValue.substring(1);
    const cached = this.iconSourceCache.get(id);
    if (cached !== undefined) {
      return cached;
    }
    const icon = this.vault.customIcons.find((item) => item.id === id);
    if (icon === undefined || icon.data.length === 0) {
      return '';
    }
    const source = this.iconImageSource(icon.data);
    this.iconSourceCache.set(id, source);
    return source;
  }

  private defaultIconSource(iconKey: string) {
    const key = isDefaultIconKey(iconKey) ? iconKey : 'default';
    const fileName = this.darkMode && hasDarkIcon(key) ? `${key}_dark` : key;
    return $rawfile(`icons/${fileName}.png`);
  }

  private defaultIconKey(item: AuthenticatorRecord): string {
    if (item.icon.length > 0 && !item.icon.startsWith('@') && isDefaultIconKey(item.icon)) {
      return item.icon;
    }
    return iconKeyForIssuer(item.issuer);
  }

  private filteredDefaultIconKeys(): Array<string> {
    const query = this.iconSearchText.trim().toLocaleLowerCase();
    return DEFAULT_ICON_KEYS.filter((key) => query.length === 0 || key.includes(query));
  }

  private customIconId(data: string): string {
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

  private visibleAuthenticators(): Array<AuthenticatorRecord> {
    const query = this.searchText.trim().toLocaleLowerCase();
    const filtered = this.vault.authenticators
      .filter((item) => this.selectedCategoryId.length === 0 ||
        (this.selectedCategoryId === '__uncategorized__' ? item.categoryId.length === 0 :
          item.categoryId === this.selectedCategoryId))
      .filter((item) => query.length === 0 ||
        item.issuer.toLocaleLowerCase().includes(query) ||
        item.username.toLocaleLowerCase().includes(query));
    switch (this.sortMode) {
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

  private async saveAppPreferences(viewMode: AuthenticatorViewMode = this.viewMode,
    sortMode: AuthenticatorSortMode = this.sortMode, codeGroupSize: number = this.codeGroupSize,
    showUsernames: boolean = this.showUsernames, tapToCopy: boolean = this.tapToCopy,
    lockOrdering: boolean = this.lockOrdering): Promise<void> {
    try {
      if (this.store === null) {
        throw new Error('The local data store is not ready yet.');
      }
      const preferences: AppPreferences = { viewMode, sortMode, codeGroupSize, showUsernames, tapToCopy, lockOrdering };
      await this.store.saveAppPreferences(preferences);
      this.viewMode = viewMode;
      this.sortMode = sortMode;
      this.codeGroupSize = codeGroupSize;
      this.showUsernames = showUsernames;
      this.tapToCopy = tapToCopy;
      this.lockOrdering = lockOrdering;
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private titleForCategory(): string {
    if (this.selectedCategoryId.length === 0) {
      return this.tr('ui_001');
    }
    if (this.selectedCategoryId === '__uncategorized__') {
      return this.tr('ui_002');
    }
    const category = this.vault.categories.find((item) => item.id === this.selectedCategoryId);
    return category === undefined ? this.tr('ui_001') : category.name;
  }

  private openNewEditor(type: AuthenticatorType = 'TOTP'): void {
    this.editingId = '';
    this.editor = createAuthenticator(type);
    this.digitsText = String(this.editor.digits);
    this.periodText = String(this.editor.period);
    this.counterText = String(this.editor.counter);
    this.uriText = '';
    this.showAdvancedOptions = false;
    this.showTypeOptions = false;
    this.showEditor = true;
  }

  private openUriEditor(): void {
    this.uriText = '';
    this.showUriEditor = true;
  }

  private openGuide(): void {
    this.showAddMenu = false;
    this.showGuide = true;
  }

  private openEditEditor(item: AuthenticatorRecord): void {
    this.editingId = item.id;
    this.editor = copyAuthenticator(item);
    this.digitsText = String(item.digits);
    this.periodText = String(item.period);
    this.counterText = String(item.counter);
    this.uriText = '';
    this.showAdvancedOptions = false;
    this.showTypeOptions = false;
    this.showEditor = true;
  }

  private setEditor(patch: AuthenticatorPatch): void {
    this.editor = patchAuthenticator(this.editor, patch);
  }

  private async saveAuthenticator(): Promise<void> {
    try {
      const candidate = copyAuthenticator(this.editor);
      candidate.digits = Number(this.digitsText);
      candidate.period = Number(this.periodText);
      candidate.counter = Number(this.counterText);
      candidate.ranking = this.editingId.length === 0 ? this.vault.authenticators.length : this.editor.ranking;
      const validated = validateAuthenticator(candidate);
      const records: Array<AuthenticatorRecord> = [];
      let replaced = false;
      for (const item of this.vault.authenticators) {
        if (this.editingId.length > 0 && item.id === this.editingId) {
          records.push(validated);
          replaced = true;
        } else {
          records.push(copyAuthenticator(item));
        }
      }
      if (!replaced) {
        records.push(validated);
      }
      await this.saveVault(copyVault(this.vault, records));
      this.showEditor = false;
      this.showToast(this.editingId.length === 0 ? this.tr('ui_003') : this.tr('ui_004'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private async copyCode(item: AuthenticatorRecord): Promise<void> {
    try {
      const code = computeOtp(item, this.nowSeconds);
      const data = pasteboard.createData('text/plain', code);
      await pasteboard.getSystemPasteboard().setData(data);
      const updated: Array<AuthenticatorRecord> = [];
      for (const current of this.vault.authenticators) {
        const copy = copyAuthenticator(current);
        if (current.id === item.id) {
          copy.copyCount++;
          if (item.type === 'HOTP') {
            copy.counter++;
          }
        }
        updated.push(copy);
      }
      await this.saveVault(copyVault(this.vault, updated));
      this.showToast(this.tr('ui_005'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private async moveAuthenticator(item: AuthenticatorRecord, direction: number): Promise<void> {
    if (this.lockOrdering) {
      this.accountMenuId = '';
      this.showToast(this.tr('ui_006'));
      return;
    }
    if (this.sortMode !== 'custom') {
      await this.saveAppPreferences(this.viewMode, 'custom');
      if (!this.isCustomSortMode()) {
        return;
      }
    }
    const ordered = this.vault.authenticators.slice().sort((left, right) => left.ranking - right.ranking);
    const index = ordered.findIndex((current) => current.id === item.id);
    const destination = index + direction;
    if (index < 0 || destination < 0 || destination >= ordered.length) {
      return;
    }
    const current = ordered[index];
    ordered[index] = ordered[destination];
    ordered[destination] = current;
    const ranked: Array<AuthenticatorRecord> = [];
    for (let rank = 0; rank < ordered.length; rank++) {
      const entry = copyAuthenticator(ordered[rank]);
      entry.ranking = rank;
      ranked.push(entry);
    }
    try {
      await this.saveVault(copyVault(this.vault, ranked));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private async createCategory(): Promise<void> {
    const name = this.categoryName.trim();
    if (name.length === 0) {
      this.showToast(this.tr('ui_007'));
      return;
    }
    const category: AuthenticatorCategory = {
      id: categoryIdForName(name),
      name,
      ranking: this.vault.categories.length
    };
    try {
      const categories = this.vault.categories.slice();
      categories.push(category);
      await this.saveVault(copyVault(this.vault, this.vault.authenticators, categories));
      this.categoryName = '';
      this.showToast(this.tr('ui_008'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private async removeCategory(categoryId: string): Promise<void> {
    const categories = this.vault.categories.filter((item) => item.id !== categoryId);
    const authenticators: Array<AuthenticatorRecord> = [];
    for (const item of this.vault.authenticators) {
      const copy = copyAuthenticator(item);
      if (copy.categoryId === categoryId) {
        copy.categoryId = '';
      }
      authenticators.push(copy);
    }
    try {
      await this.saveVault(copyVault(this.vault, authenticators, categories));
      if (this.selectedCategoryId === categoryId) {
        this.selectedCategoryId = '';
      }
      this.showToast(this.tr('ui_009'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private async toggleTheme(): Promise<void> {
    const next = !this.darkMode;
    try {
      if (this.store === null) {
        throw new Error('The local data store is not ready yet.');
      }
      await this.store.saveDarkMode(next);
      this.darkMode = next;
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private async scanOtpUri(): Promise<void> {
    try {
      if (this.context === null) {
        throw new Error('Unable to access the application context.');
      }
      const result = await scanBarcode.startScanForResult(this.context, {
        scanTypes: [scanCore.ScanType.QR_CODE],
        enableAlbum: true
      });
      this.applyOtpUri(result.originalValue);
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private parseOtpUriField(): void {
    this.applyOtpUri(this.uriText);
  }

  private applyOtpUri(uri: string): void {
    try {
      const trimmedUri = uri.trim();
      if (trimmedUri.toLowerCase().startsWith('otpauth-migration://')) {
        this.pendingMigrationAccounts = parseGoogleMigrationUri(trimmedUri);
        this.showUriEditor = false;
        this.uriText = '';
        this.showMigrationDialog = true;
        return;
      }
      const parsed = parseOtpUri(trimmedUri);
      this.editor = parsed.authenticator;
      this.digitsText = String(parsed.authenticator.digits);
      this.periodText = String(parsed.authenticator.period);
      this.counterText = String(parsed.authenticator.counter);
      this.editingId = '';
      this.uriText = '';
      this.showUriEditor = false;
      this.showAdvancedOptions = false;
      this.showTypeOptions = false;
      this.showEditor = true;
      this.showToast(parsed.pinRequiredLength > 0
        ? this.tr('pin_required', [parsed.pinRequiredLength])
        : this.tr('ui_010'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private async chooseBackupFile(): Promise<void> {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return;
    }
    this.isBackupBusy = true;
    this.busyMessage = 'ui_011';
    try {
      if (this.context === null) {
        throw new Error('Unable to access the application context.');
      }
      const documentPicker = new picker.DocumentViewPicker(this.context);
      const uris = await documentPicker.select({
        fileSuffixFilters: ['funbackup', 'authpro'],
        maxSelectNumber: 1
      });
      if (uris.length === 0) {
        return;
      }
      this.pendingBackupUri = uris[0];
      this.backupAction = 'import';
      this.password = '';
      this.showPasswordDialog = true;
    } catch (error) {
      this.showToast(this.errorMessage(error));
    } finally {
      this.isBackupBusy = false;
      this.busyMessage = '';
    }
  }

  private async chooseExternalImport(format: ExternalImportFormat): Promise<void> {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return;
    }
    let uri = '';
    this.isBackupBusy = true;
    this.busyMessage = 'ui_012';
    try {
      if (this.context === null) {
        throw new Error('Unable to access the application context.');
      }
      const documentPicker = new picker.DocumentViewPicker(this.context);
      const uris = await documentPicker.select({ maxSelectNumber: 1 });
      if (uris.length === 0) {
        return;
      }
      uri = uris[0];
      this.pendingExternalImportFormat = format;
      this.pendingExternalImportUri = uri;
    } catch (error) {
      this.showToast(this.errorMessage(error));
      return;
    } finally {
      this.isBackupBusy = false;
      this.busyMessage = '';
    }

    await this.startExternalImport(uri, format);
  }

  private async chooseOtherFile(): Promise<void> {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return;
    }
    let uri = '';
    let detectedFormat: ExternalImportFormat | null = null;
    let bytes: Uint8Array | null = null;
    this.isBackupBusy = true;
    this.busyMessage = 'ui_013';
    try {
      if (this.context === null) {
        throw new Error('Unable to access the application context.');
      }
      const documentPicker = new picker.DocumentViewPicker(this.context);
      const uris = await documentPicker.select({ maxSelectNumber: 1 });
      if (uris.length === 0) {
        return;
      }
      uri = uris[0];
      this.pendingExternalImportUri = uri;
      bytes = this.readFile(uri, 32 * 1024 * 1024, this.tr('ui_014'));
      const format = detectImportFormat(bytes);
      if (format === 'stratum') {
        this.pendingBackupUri = uri;
        this.backupAction = 'stratumImport';
        this.password = '';
        this.showPasswordDialog = true;
      } else if (format === 'unknown') {
        this.showImportMenu = true;
      } else {
        detectedFormat = format;
      }
    } catch (error) {
      this.showToast(this.errorMessage(error));
      uri = '';
    } finally {
      bytes?.fill(0);
      this.isBackupBusy = false;
      this.busyMessage = '';
    }
    if (detectedFormat !== null) {
      await this.startExternalImport(uri, detectedFormat);
    }
  }

  private async startExternalImport(uri: string, format: ExternalImportFormat): Promise<void> {
    this.pendingExternalImportFormat = format;
    this.pendingExternalImportUri = uri;
    const option = EXTERNAL_IMPORT_OPTIONS.find((item) => item.format === format);
    if (option === undefined) {
      this.showToast(this.tr('ui_015'));
      return;
    }
    if (option.passwordPolicy === 'always') {
      this.backupAction = 'externalImport';
      this.password = '';
      this.showPasswordDialog = true;
      return;
    }
    await this.runExternalImport(uri, format, '', option.passwordPolicy === 'maybe');
  }

  private async runExternalImport(uri: string, format: ExternalImportFormat, password: string,
    promptOnMissingPassword: boolean): Promise<void> {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return;
    }
    if (uri.length === 0) {
      this.showToast(this.tr('ui_016'));
      return;
    }
    this.isBackupBusy = true;
    this.busyMessage = 'reading_format';
    let bytes: Uint8Array | null = null;
    try {
      if (this.store === null) {
        throw new Error('The local data store is not ready yet.');
      }
      bytes = this.readFile(uri, 32 * 1024 * 1024, this.tr('ui_014'));
      const converted = await convertExternalBackup(format, bytes, password, this.context ?? undefined);
      const currentSecrets = new Set<string>(this.vault.authenticators.map((item) => item.secret));
      let newAccounts = 0;
      for (const item of converted.vault.authenticators) {
        if (!currentSecrets.has(item.secret)) {
          currentSecrets.add(item.secret);
          newAccounts++;
        }
      }
      await this.saveVault(mergeVaults(this.vault, converted.vault));
      this.selectedCategoryId = '';
      this.pendingExternalImportUri = '';
      const importedMessage =
        this.trCount('import_result', [newAccounts, converted.vault.authenticators.length - newAccounts],
          [newAccounts, converted.vault.authenticators.length - newAccounts]);
      const failuresMessage = converted.failures.length > 0
        ? this.trCount('import_failures', [converted.failures.length], [converted.failures.length, converted.failures.slice(0, 3).map((failure: string) => localizeErrorMessage(failure, this.language())).join(this.tr('failure_separator'))]) : '';
      this.showToast(`${importedMessage}${failuresMessage}`);
    } catch (error) {
      if (promptOnMissingPassword && error instanceof ImportPasswordRequiredError) {
        this.backupAction = 'externalImport';
        this.pendingExternalImportFormat = format;
        this.pendingExternalImportUri = uri;
        this.password = '';
        this.showPasswordDialog = true;
        if (password.length > 0) {
          this.showToast(this.errorMessage(error));
        }
      } else {
        this.showToast(this.errorMessage(error));
      }
    } finally {
      bytes?.fill(0);
      this.isBackupBusy = false;
      this.busyMessage = '';
    }
  }

  private openExportPasswordDialog(): void {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return;
    }
    this.backupAction = 'export';
    this.password = '';
    this.showPasswordDialog = true;
  }

  private async confirmPassword(): Promise<void> {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return;
    }
    if ((this.backupAction === 'export' || this.backupAction === 'externalImport') &&
      this.password.length === 0) {
      this.showToast(this.backupAction === 'externalImport'
        ? this.tr('ui_017') : this.tr('ui_018'));
      return;
    }
    const passwordValue = this.password;
    this.password = '';
    this.showPasswordDialog = false;
    if (this.backupAction === 'import') {
      await this.restoreFromBackup(passwordValue);
    } else if (this.backupAction === 'stratumImport') {
      await this.restoreStratumFile(passwordValue);
    } else if (this.backupAction === 'export') {
      await this.exportBackup(passwordValue);
    } else if (this.backupAction === 'externalImport') {
      await this.runExternalImport(this.pendingExternalImportUri, this.pendingExternalImportFormat,
        passwordValue, true);
    }
  }

  private async restoreFromBackup(passwordValue: string): Promise<void> {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return;
    }
    this.isBackupBusy = true;
    this.busyMessage = 'ui_019';
    let bytes: Uint8Array | null = null;
    try {
      if (this.pendingBackupUri.length === 0) {
        throw new Error('Choose a backup file first.');
      }
      bytes = this.readFile(this.pendingBackupUri);
      this.pendingRestoreVault = await decryptFunBackup(bytes, passwordValue);
      this.showRestoreDialog = true;
    } catch (error) {
      this.showToast(this.errorMessage(error));
    } finally {
      bytes?.fill(0);
      this.isBackupBusy = false;
      this.busyMessage = '';
    }
  }

  private async restoreStratumFile(passwordValue: string): Promise<void> {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return;
    }
    this.isBackupBusy = true;
    this.busyMessage = 'ui_020';
    let bytes: Uint8Array | null = null;
    try {
      if (this.pendingBackupUri.length === 0) {
        throw new Error('Choose a Stratum backup file first.');
      }
      bytes = this.readFile(this.pendingBackupUri, 16 * 1024 * 1024, this.tr('ui_021'));
      this.pendingRestoreVault = await decryptAuthPro(bytes, passwordValue);
      this.showRestoreDialog = true;
    } catch (error) {
      this.showToast(this.errorMessage(error));
    } finally {
      bytes?.fill(0);
      this.isBackupBusy = false;
      this.busyMessage = '';
    }
  }

  private async acceptRestore(): Promise<void> {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return;
    }
    this.isBackupBusy = true;
    this.busyMessage = 'ui_022';
    try {
      const merged = mergeVaults(this.vault, this.pendingRestoreVault);
      await this.saveVault(merged);
      this.selectedCategoryId = '';
      this.showRestoreDialog = false;
      this.pendingRestoreVault = emptyVault();
      this.showToast(this.tr('ui_023'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    } finally {
      this.isBackupBusy = false;
      this.busyMessage = '';
    }
  }

  private cancelRestore(): void {
    this.showRestoreDialog = false;
    this.pendingRestoreVault = emptyVault();
  }

  private async exportBackup(passwordValue: string): Promise<void> {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return;
    }
    this.isBackupBusy = true;
    this.busyMessage = 'ui_024';
    let bytes: Uint8Array | null = null;
    try {
      if (this.context === null) {
        throw new Error('Unable to access the application context.');
      }
      bytes = await encryptFunBackup(this.vault, passwordValue);
      const documentPicker = new picker.DocumentViewPicker(this.context);
      const uris = await documentPicker.save({
        newFileNames: ['fun-authenticator-backup.funbackup'],
        fileSuffixChoices: [this.tr('backup_file_label')]
      });
      if (uris.length === 0) {
        return;
      }
      this.writeFile(uris[0], bytes);
      this.showToast(this.tr('ui_025'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    } finally {
      bytes?.fill(0);
      this.isBackupBusy = false;
      this.busyMessage = '';
    }
  }

  private async exportUrlList(): Promise<void> {
    if (this.isBackupBusy || this.isIconPackBusy) {
      return;
    }
    this.showUrlExportWarning = false;
    this.isBackupBusy = true;
    this.busyMessage = 'ui_026';
    let bytes: Uint8Array | null = null;
    try {
      if (this.context === null) {
        throw new Error('Unable to access the application context.');
      }
      bytes = utf8Bytes(exportOtpUriList(this.vault.authenticators));
      if (bytes.length > 32 * 1024 * 1024) {
        throw new LocalizedUiError(this.tr('ui_027'));
      }
      const documentPicker = new picker.DocumentViewPicker(this.context);
      const uris = await documentPicker.save({
        newFileNames: ['authenticator-urls.txt'],
        fileSuffixChoices: [this.tr('ui_028')]
      });
      if (uris.length === 0) {
        return;
      }
      this.writeFile(uris[0], bytes);
      this.showToast(this.tr('ui_029'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    } finally {
      bytes?.fill(0);
      this.isBackupBusy = false;
      this.busyMessage = '';
    }
  }

  private readFile(uri: string, maximumSize: number = 16 * 1024 * 1024,
    fileType: string = this.tr('ui_030')): Uint8Array {
    try {
      const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        const stat = fileIo.statSync(file.fd);
        if (stat.size <= 0 || stat.size > maximumSize) {
          throw new LocalizedUiError(this.tr('file_empty', [fileType]));
        }
        const buffer = new ArrayBuffer(stat.size);
        const bytesRead = fileIo.readSync(file.fd, buffer);
        if (bytesRead !== stat.size) {
          throw new LocalizedUiError(this.tr('file_incomplete', [fileType]));
        }
        return new Uint8Array(buffer);
      } finally {
        fileIo.closeSync(file);
      }
    } catch (error) {
      throw new LocalizedUiError(this.tr('file_read_error', [fileType, this.errorMessage(error)]));
    }
  }

  private writeFile(uri: string, bytes: Uint8Array): void {
    try {
      const file = fileIo.openSync(uri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        const bytesWritten = fileIo.writeSync(file.fd, bytes.buffer);
        if (bytesWritten !== bytes.length) {
          throw new LocalizedUiError(this.tr('ui_031'));
        }
      } finally {
        fileIo.closeSync(file);
      }
    } catch (error) {
      throw new LocalizedUiError(this.tr('file_write_error', [this.errorMessage(error)]));
    }
  }

  private async importIconPack(): Promise<void> {
    if (this.isIconPackBusy || this.isBackupBusy) {
      return;
    }
    this.isIconPackBusy = true;
    this.busyMessage = 'ui_032';
    try {
      if (this.context === null || this.store === null) {
        throw new Error('The application is not ready to import an icon pack.');
      }
      const documentPicker = new picker.DocumentViewPicker(this.context);
      const uris = await documentPicker.select({ maxSelectNumber: 1 });
      if (uris.length === 0) {
        return;
      }
      this.busyMessage = 'ui_033';
      const bytes = this.readFile(uris[0], 32 * 1024 * 1024, this.tr('ui_034'));
      let pack: IconPack;
      try {
        pack = parseStratumIconPack(bytes);
      } finally {
        bytes.fill(0);
      }
      const updated = this.iconPacks.filter((item) =>
        item.name.toLocaleLowerCase() !== pack.name.toLocaleLowerCase());
      updated.push(pack);
      await this.store.saveIconPacks(updated);
      this.iconPacks = updated;
      this.showToast(this.trCount('icons_imported', [pack.icons.length], [pack.icons.length]));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    } finally {
      this.isIconPackBusy = false;
      this.busyMessage = '';
    }
  }

  private requestIconPackDelete(packName: string): void {
    this.pendingIconPackDeleteName = packName;
    this.showIconPackDeleteDialog = true;
  }

  private async confirmIconPackDelete(): Promise<void> {
    if (this.isIconPackBusy || this.isBackupBusy) {
      return;
    }
    if (this.store === null) {
      this.showToast(this.tr('ui_035'));
      return;
    }
    this.isIconPackBusy = true;
    this.busyMessage = 'ui_036';
    try {
      const updated = this.iconPacks.filter((item) => item.name !== this.pendingIconPackDeleteName);
      await this.store.saveIconPacks(updated);
      this.iconPacks = updated;
      this.showIconPackDeleteDialog = false;
      this.pendingIconPackDeleteName = '';
      this.showToast(this.tr('ui_037'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    } finally {
      this.isIconPackBusy = false;
      this.busyMessage = '';
    }
  }

  private async openIconPackWebsite(url: string = 'https://stratumauth.com/icon-packs'): Promise<void> {
    try {
      if (this.context === null) {
        throw new Error('Unable to access the application context.');
      }
      if (!url.startsWith('https://') && !url.startsWith('http://')) {
        throw new Error('This icon-pack source is not a valid web address.');
      }
      await this.context.startAbility({ action: 'ohos.want.action.viewData', uri: url });
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private async openPrivacyPolicy(): Promise<void> {
    try {
      if (this.context === null) {
        throw new Error('Unable to access the application context.');
      }
      await this.context.startAbility({
        action: 'ohos.want.action.viewData',
        uri: 'https://agreement-drcn.hispace.dbankcloud.cn/index.html?lang=zh&agreementId=2092872494661817600'
      });
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private async openSourceRepository(): Promise<void> {
    try {
      if (this.context === null) {
        throw new Error('Unable to access the application context.');
      }
      await this.context.startAbility({
        action: 'ohos.want.action.viewData',
        uri: 'https://github.com/fandych/authenticator'
      });
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private openIconPicker(item: AuthenticatorRecord): void {
    this.iconPickerAuthenticatorId = item.id;
    this.selectedIconPackName = '';
    this.iconSearchText = '';
    this.showIconPicker = true;
  }

  private openQrCode(item: AuthenticatorRecord): void {
    try {
      this.qrUri = authenticatorUri(item);
      this.accountMenuId = '';
      this.showQrCodeDialog = true;
    } catch (error) {
      this.accountMenuId = '';
      this.showToast(this.errorMessage(error));
    }
  }

  private closeQrCode(): void {
    this.showQrCopyWarning = false;
    this.showQrCodeDialog = false;
    this.qrUri = '';
  }

  private async copyQrUri(): Promise<void> {
    try {
      const data = pasteboard.createData('text/plain', this.qrUri);
      await pasteboard.getSystemPasteboard().setData(data);
      this.showQrCopyWarning = false;
      this.showToast(this.tr('ui_038'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private selectedIconEntries(): Array<IconPackEntry> {
    const pack = this.iconPacks.find((item) => item.name === this.selectedIconPackName);
    const query = this.iconSearchText.trim().toLocaleLowerCase();
    return pack === undefined ? [] : pack.icons.filter((item) =>
      query.length === 0 || item.name.toLocaleLowerCase().includes(query));
  }

  private iconImageSource(data: string): string {
    const subtype = data.startsWith('iVBORw0KGgo') ? 'png' :
      data.startsWith('/9j/') ? 'jpeg' :
      data.startsWith('UklGR') ? 'webp' :
        data.startsWith('Qk') ? 'bmp' :
          data.startsWith('AAAAAGZ0eXB') || data.startsWith('AAAAGGZ0eXB') ? 'heif' : '';
    if (subtype.length === 0) {
      throw new Error('The selected file is not a supported image.');
    }
    return `data:image/${subtype};base64,${data}`;
  }

  private async assignDefaultIcon(iconKey: string): Promise<void> {
    if (!isDefaultIconKey(iconKey)) {
      this.showToast(this.tr('ui_039'));
      return;
    }
    await this.saveAccountIcon(iconKey);
  }

  private async assignCustomIcon(data: string): Promise<void> {
    await this.saveAccountIcon(`@${this.customIconId(data)}`, data);
  }

  private async saveAccountIcon(iconValue: string, customIconData?: string,
    successMessage: string = this.tr('ui_040')): Promise<void> {
    try {
      const item = this.vault.authenticators.find((current) =>
        current.id === this.iconPickerAuthenticatorId);
      if (item === undefined) {
        throw new Error('The selected authenticator no longer exists.');
      }
      const authenticators = this.vault.authenticators.map((current) => {
        const copy = copyAuthenticator(current);
        if (copy.id === item.id) {
          copy.icon = iconValue;
        }
        return copy;
      });
      const updated = copyVault(this.vault, authenticators);
      if (customIconData !== undefined) {
        const id = iconValue.substring(1);
        if (!updated.customIcons.some((icon) => icon.id === id)) {
          updated.customIcons.push({ id, data: customIconData });
        }
      }
      await this.saveVault(updated);
      this.showIconPicker = false;
      this.iconPickerAuthenticatorId = '';
      this.showToast(successMessage);
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private async resetAccountIcon(): Promise<void> {
    await this.saveAccountIcon('', undefined, this.tr('ui_041'));
  }

  private async importCustomIconForAccount(): Promise<void> {
    if (this.isIconPackBusy || this.isBackupBusy) {
      return;
    }
    this.isIconPackBusy = true;
    this.busyMessage = 'ui_042';
    try {
      if (this.context === null) {
        throw new Error('Unable to access the application context.');
      }
      const documentPicker = new picker.DocumentViewPicker(this.context);
      const uris = await documentPicker.select({
        fileSuffixFilters: ['png', 'jpg', 'jpeg', 'webp', 'bmp'],
        maxSelectNumber: 1
      });
      if (uris.length === 0) {
        return;
      }
      this.busyMessage = 'ui_043';
      const bytes = this.readFile(uris[0], 10 * 1024 * 1024, this.tr('ui_044'));
      try {
        const data = this.base64Helper.encodeToStringSync(bytes);
        this.iconImageSource(data);
        await this.assignCustomIcon(data);
      } finally {
        bytes.fill(0);
      }
    } catch (error) {
      this.showToast(this.errorMessage(error));
    } finally {
      this.isIconPackBusy = false;
      this.busyMessage = '';
    }
  }

  private requestDelete(item: AuthenticatorRecord): void {
    this.pendingDeleteId = item.id;
    this.accountMenuId = '';
    this.showDeleteDialog = true;
  }

  private async confirmDelete(): Promise<void> {
    try {
      const authenticators: Array<AuthenticatorRecord> = [];
      for (const item of this.vault.authenticators) {
        if (item.id !== this.pendingDeleteId) {
          const copy = copyAuthenticator(item);
          copy.ranking = authenticators.length;
          authenticators.push(copy);
        }
      }
      await this.saveVault(copyVault(this.vault, authenticators));
      this.showDeleteDialog = false;
      this.showToast(this.tr('ui_045'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private newMigrationAccountCount(): number {
    let count = 0;
    for (const item of this.pendingMigrationAccounts) {
      if (!this.vault.authenticators.some((existing) => existing.secret === item.secret)) {
        count++;
      }
    }
    return count;
  }

  private async acceptMigration(): Promise<void> {
    try {
      const records: Array<AuthenticatorRecord> = [];
      const knownSecrets = new Set<string>();
      for (const item of this.vault.authenticators) {
        const copy = copyAuthenticator(item);
        records.push(copy);
        knownSecrets.add(copy.secret);
      }
      let added = 0;
      for (const item of this.pendingMigrationAccounts) {
        if (!knownSecrets.has(item.secret)) {
          const copy = copyAuthenticator(item);
          copy.ranking = records.length;
          records.push(copy);
          knownSecrets.add(copy.secret);
          added++;
        }
      }
      if (added === 0) {
        this.showToast(this.tr('ui_046'));
      } else {
        await this.saveVault(copyVault(this.vault, records));
        this.showToast(this.trCount('migration_imported', [added], [added]));
      }
      this.showMigrationDialog = false;
      this.showEditor = false;
      this.pendingMigrationAccounts = [];
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private cancelMigration(): void {
    this.showMigrationDialog = false;
    this.pendingMigrationAccounts = [];
  }

  private errorMessage(error: Object): string {
    if (error instanceof LocalizedUiError) {
      return error.message;
    }
    if (error instanceof SyntaxError) {
      return this.tr('ui_047');
    }
    const details = error as ErrorDetails;
    const message = details?.message;
    const localized = typeof message === 'string' && message.length > 0
      ? localizeErrorMessage(message, this.language()) : this.tr('ui_048');
    if (typeof details?.code === 'number' && Number.isFinite(details.code)) {
      return this.tr('error_code', [localized, details.code]);
    }
    return localized;
  }

  private countdownPeriod(item: AuthenticatorRecord): number {
    if (item.type === 'mOTP') {
      return 30;
    }
    if (item.type === 'Steam' || item.type === 'Yandex') {
      return 30;
    }
    return item.period;
  }

  private countdownPercent(item: AuthenticatorRecord): number {
    if (item.type === 'HOTP') {
      return 100;
    }
    const period = this.countdownPeriod(item);
    return Math.max(0, Math.min(100, ((period - (this.nowSeconds % period)) / period) * 100));
  }

  private accountCode(item: AuthenticatorRecord): string {
    return computeOtp(item, this.nowSeconds);
  }

  private groupedCode(item: AuthenticatorRecord): string {
    const code = this.accountCode(item);
    if (this.codeGroupSize === 0) {
      return code;
    }
    const groupSize = this.codeGroupSize > 0 ? this.codeGroupSize :
      Math.ceil(code.length / (this.codeGroupSize === -2 ? 2 : 3));
    const groups: Array<string> = [];
    for (let index = 0; index < code.length; index += groupSize) {
      groups.push(code.substring(index, Math.min(index + groupSize, code.length)));
    }
    return groups.join(' ');
  }

  private async assignCategory(item: AuthenticatorRecord, categoryId: string): Promise<void> {
    const authenticators = this.vault.authenticators.map((current: AuthenticatorRecord) => {
      const copy = copyAuthenticator(current);
      if (copy.id === item.id) {
        copy.categoryId = categoryId;
      }
      return copy;
    });
    try {
      await this.saveVault(copyVault(this.vault, authenticators));
      this.categoryAssignmentId = '';
      this.accountMenuId = '';
      this.showToast(this.tr('ui_049'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private async createCategoryForAssignment(item: AuthenticatorRecord): Promise<void> {
    const name = this.assignmentCategoryName.trim();
    if (name.length === 0) {
      this.showToast(this.tr('ui_007'));
      return;
    }
    if (this.vault.categories.some((category) => category.name.toLocaleLowerCase() === name.toLocaleLowerCase())) {
      this.showToast(this.tr('ui_050'));
      return;
    }
    const category: AuthenticatorCategory = {
      id: categoryIdForName(name),
      name,
      ranking: this.vault.categories.length
    };
    const categories = this.vault.categories.concat([category]);
    const authenticators = this.vault.authenticators.map((current: AuthenticatorRecord) => {
      const copy = copyAuthenticator(current);
      if (copy.id === item.id) {
        copy.categoryId = category.id;
      }
      return copy;
    });
    try {
      await this.saveVault(copyVault(this.vault, authenticators, categories));
      this.assignmentCategoryName = '';
      this.categoryAssignmentId = '';
      this.showToast(this.tr('ui_051'));
    } catch (error) {
      this.showToast(this.errorMessage(error));
    }
  }

  private sortOptions(): Array<SortOption> {
    return [
      { mode: 'az', label: this.tr('ui_052') },
      { mode: 'za', label: this.tr('ui_053') },
      { mode: 'mostCopied', label: this.tr('ui_054') },
      { mode: 'leastCopied', label: this.tr('ui_055') },
      { mode: 'custom', label: this.tr('ui_056') }
    ];
  }

  private isCustomSortMode(): boolean {
    return this.sortMode === 'custom';
  }

  private viewModeLabel(): string {
    switch (this.viewMode) {
      case 'compact':
        return this.tr('ui_057');
      case 'tile':
        return this.tr('ui_058');
      default:
        return this.tr('ui_059');
    }
  }

  private codeGroupLabel(): string {
    switch (this.codeGroupSize) {
      case 0:
        return this.tr('ui_060');
      case 2:
        return this.tr('ui_061');
      case 4:
        return this.tr('ui_062');
      case -2:
        return this.tr('ui_063');
      case -3:
        return this.tr('ui_064');
      default:
        return this.tr('ui_065');
    }
  }

  private nextCodeGroupSize(): number {
    switch (this.codeGroupSize) {
      case 0:
        return 2;
      case 2:
        return 3;
      case 3:
        return 4;
      case 4:
        return -2;
      case -2:
        return -3;
      default:
        return 0;
    }
  }

  @Builder
  private uiIcon(name: string, size: number, color: () => string) {
    Image($rawfile(name))
      .width(size)
      .height(size)
      .fillColor(color())
      .supportSvg2(true);
  }

  @Builder
  private header() {
    Row({ space: 12 }) {
      if (this.searchVisible) {
        TextInput({ placeholder: this.tr('ui_066'), text: this.searchText })
          .layoutWeight(1)
          .fontSize(18)
          .backgroundColor('transparent')
          .fontColor(this.primaryTextColor())
          .onChange((value: string) => this.searchText = value);
        Button() {
          this.uiIcon('mdi-close.svg', 24, () => this.primaryTextColor());
        }
          .width(40)
          .height(40)
          .padding(0)
          .backgroundColor('transparent')
          .accessibilityText(this.tr('ui_067'))
          .onClick(() => this.closeSearch());
      } else {
        Text(this.titleForCategory())
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor())
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
        Button() {
          Image($rawfile('search.svg'))
            .width(24)
            .height(24)
            .fillColor(this.primaryColor())
            .supportSvg2(true);
        }
          .width(40)
          .height(40)
          .backgroundColor('transparent')
          .accessibilityText(this.tr('search_accessibility'))
          .onClick(() => {
            this.searchVisible = true;
            this.searchText = '';
          });
        Button() {
          Image($rawfile('filter.svg'))
            .width(24)
            .height(24)
            .fillColor(this.iconTealColor())
            .supportSvg2(true);
        }
          .width(40)
          .height(40)
          .backgroundColor('transparent')
          .accessibilityText(this.tr('sort_accessibility'))
          .onClick(() => this.showSortMenu = true);
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 8 })
    .backgroundColor(this.surfaceColor());
  }

  private closeSearch(): void {
    this.searchVisible = false;
    this.searchText = '';
  }

  @Builder
  private authenticatorIcon(item: AuthenticatorRecord, size: number) {
    if (this.customIconSource(item.icon).length > 0) {
      Image(this.customIconSource(item.icon))
        .width(size)
        .height(size);
    } else if (item.icon.length > 0 && !item.icon.startsWith('@') && !isDefaultIconKey(item.icon)) {
      Text(item.icon.substring(0, 1).toUpperCase())
        .fontSize(size * 0.65)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.primaryTextColor());
    } else {
      Image(this.defaultIconSource(this.defaultIconKey(item)))
        .width(size)
        .height(size);
    }
  }

  @Builder
  private authenticatorCard(item: AuthenticatorRecord) {
    if (this.viewMode === 'tile') {
    Column({ space: 6 }) {
      Row() {
        this.authenticatorIcon(item, 32);
        Blank();
        Button() {
          Image($rawfile('more.svg'))
            .width(24)
            .height(24)
            .fillColor(this.primaryTextColor())
            .supportSvg2(true);
        }
          .width(36)
          .height(36)
          .backgroundColor('transparent')
          .accessibilityText(this.tr('account_menu_accessibility'))
          .onClick(() => this.accountMenuId = item.id);
        }
      .width('100%')
      Text(item.issuer)
        .width('100%')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.primaryTextColor())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis });
      if (this.showUsernames && item.username.length > 0) {
        Text(item.username)
          .width('100%')
          .fontSize(12)
          .fontColor(this.secondaryTextColor())
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
      }
      Text(this.groupedCode(item))
        .width('100%')
        .fontSize(22)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.primaryTextColor());
      if (item.type !== 'HOTP') {
        Row() {
          Row()
            .width(`${this.countdownPercent(item)}%`)
            .height(2)
            .backgroundColor(this.primaryColor());
        }
        .width('100%')
        .height(2)
        .backgroundColor(this.darkMode ? '#3A4046' : '#DDE3EA');
      }
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 10, bottom: 0 })
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
    .backgroundColor(this.surfaceColor())
    .borderRadius(8)
    .border({ width: 0.5, color: this.darkMode ? '#353A40' : '#D9DDE2', radius: 8 })
    .clip(true)
    .onClick(() => {
      if (this.tapToCopy) {
        this.copyCode(item);
      }
    });
    } else if (this.viewMode === 'compact') {
    Column() {
      Row({ space: 8 }) {
        Column() {
          this.authenticatorIcon(item, 24);
        }
        .width(32)
        .height(32)
        .justifyContent(FlexAlign.Center);
        Column({ space: 2 }) {
          Text(item.issuer)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.primaryTextColor())
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
          if (this.showUsernames && item.username.length > 0) {
            Text(item.username)
              .fontSize(11)
              .fontColor(this.secondaryTextColor())
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis });
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1);
        Text(this.groupedCode(item))
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor());
        Button() {
          Image($rawfile('more.svg'))
            .width(24)
            .height(24)
            .fillColor(this.primaryTextColor())
            .supportSvg2(true);
        }
          .width(32)
          .height(32)
          .backgroundColor('transparent')
          .accessibilityText(this.tr('account_menu_accessibility'))
          .onClick(() => this.accountMenuId = item.id);
      }
      .width('100%')
      if (item.type !== 'HOTP') {
        Row() {
          Row()
            .width(`${this.countdownPercent(item)}%`)
            .height(2)
            .backgroundColor(this.primaryColor());
        }
        .width('100%')
        .height(2)
        .backgroundColor(this.darkMode ? '#3A4046' : '#DDE3EA')
        .margin({ top: 6 });
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
    .padding({ left: 16, right: 8, top: 8, bottom: 8 })
    .backgroundColor(this.surfaceColor())
    .borderRadius(8)
    .border({ width: 0.5, color: this.darkMode ? '#353A40' : '#D9DDE2', radius: 8 })
    .clip(true)
    .onClick(() => {
      if (this.tapToCopy) {
        this.copyCode(item);
      }
    });
    } else {
    Column() {
      Row({ space: 12 }) {
        Column() {
          this.authenticatorIcon(item, 32);
        }
        .width(32)
        .height(32)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center);
        Column({ space: 1 }) {
          Text(item.issuer)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.primaryTextColor())
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
          if (this.showUsernames && item.username.length > 0) {
            Text(item.username)
              .fontSize(14)
              .fontColor(this.secondaryTextColor())
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis });
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1);
        Button() {
          Image($rawfile('more.svg'))
            .width(24)
            .height(24)
            .fillColor(this.primaryTextColor())
            .supportSvg2(true);
        }
          .width(32)
          .height(32)
          .backgroundColor('transparent')
          .accessibilityText(this.tr('account_menu_accessibility'))
          .onClick(() => this.accountMenuId = item.id);
      }
      .width('100%')
      .padding({ left: 32, right: 18, top: 16 });
      Row() {
        Text(this.groupedCode(item))
          .fontSize(36)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor())
          .letterSpacing(1);
        Blank();
        if (item.type === 'HOTP') {
          Button() {
            this.uiIcon('mdi-refresh.svg', 24, () => this.iconTealColor());
          }
            .width(36)
            .height(36)
            .padding(0)
            .backgroundColor('transparent')
            .accessibilityText(this.tr('ui_068'))
            .onClick(() => this.copyCode(item));
        }
      }
      .width('100%')
      .padding({ left: 76, right: 20, top: 2, bottom: 10 });
      if (item.type !== 'HOTP') {
        Row() {
          Row()
            .width(`${this.countdownPercent(item)}%`)
            .height(2)
            .backgroundColor(this.primaryColor());
        }
        .width('100%')
        .height(2)
        .backgroundColor(this.darkMode ? '#3A4046' : '#DDE3EA');
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
    .backgroundColor(this.surfaceColor())
    .borderRadius(8)
    .border({ width: 0.5, color: this.darkMode ? '#353A40' : '#D9DDE2', radius: 8 })
    .clip(true)
    .onClick(() => {
      if (this.tapToCopy) {
        this.copyCode(item);
      }
    });
    }
  }

  private typeLabel(type: AuthenticatorType): string {
    switch (type) {
      case 'HOTP':
        return this.tr('ui_069');
      case 'mOTP':
        return 'Mobile-OTP';
      case 'Steam':
        return 'Steam Guard';
      case 'Yandex':
        return 'Yandex OTP';
      default:
        return this.tr('ui_070');
    }
  }

  @Builder
  private homeContent() {
    Column() {
      if (this.visibleAuthenticators().length === 0) {
        Column({ space: 12 }) {
          this.uiIcon('mdi-shield-account-outline.svg', 48, () => this.primaryColor());
          Text(this.vault.authenticators.length === 0 ? this.tr('ui_071') : this.tr('ui_072'))
            .fontSize(24)
            .fontWeight(FontWeight.Regular)
            .fontColor(this.primaryTextColor());
          Text(this.vault.authenticators.length === 0
            ? this.tr('ui_073')
            : this.tr('ui_074'))
            .fontSize(14)
            .fontColor(this.secondaryTextColor())
            .textAlign(TextAlign.Center);
          if (this.vault.authenticators.length === 0) {
            Button(this.tr('ui_075'))
              .fontSize(14)
              .fontColor(this.primaryColor())
              .backgroundColor('transparent')
                .onClick(() => this.openGuide());
            Button(this.tr('ui_076'))
              .height(44)
              .fontSize(14)
              .fontColor(this.primaryColor())
              .backgroundColor('transparent')
              .border({ width: 1, color: this.primaryColor(), radius: 8 })
              .onClick(() => this.chooseExternalImport('uri-list'));
            Button(this.tr('ui_077'))
              .height(44)
              .fontSize(14)
              .fontColor(this.primaryColor())
              .backgroundColor('transparent')
              .border({ width: 1, color: this.primaryColor(), radius: 8 })
              .onClick(() => this.chooseBackupFile());
          }
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ left: 32, right: 32, top: 20, bottom: 24 });
      } else if (this.viewMode === 'tile') {
        Grid() {
          ForEach(this.visibleAuthenticators(), (item: AuthenticatorRecord) => {
            GridItem() {
              this.authenticatorCard(item);
            }
          }, (item: AuthenticatorRecord) => `${item.id}-${item.icon}-${item.issuer}`);
        }
        .columnsTemplate('1fr 1fr')
        .columnsGap(8)
        .rowsGap(8)
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 14, right: 14, top: 8, bottom: 12 })
        .scrollBar(BarState.Auto);
      } else {
        Scroll() {
          Column({ space: this.viewMode === 'compact' ? 4 : 8 }) {
            ForEach(this.visibleAuthenticators(), (item: AuthenticatorRecord) => {
              this.authenticatorCard(item);
            }, (item: AuthenticatorRecord) => item.type === 'HOTP'
              ? `${item.id}-${item.counter}-${item.icon}-${item.issuer}`
              : `${item.id}-${item.icon}-${item.issuer}`);
          }
          .width('100%')
          .constraintSize({ minHeight: '100%' })
          .alignItems(HorizontalAlign.Start)
          .justifyContent(FlexAlign.Start)
          .padding({ left: 14, right: 14, top: 8, bottom: 12 });
        }
        .layoutWeight(1)
        .scrollBar(BarState.Auto);
      }
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
    .width('100%');
  }

  @Builder
  private bottomBar() {
    Row() {
      Button() {
        Column() {
          Image($rawfile('filter.svg'))
            .width(26)
            .height(26)
            .fillColor(this.selectedCategoryId.length === 0 ? this.primaryColor() : this.primaryTextColor())
            .supportSvg2(true);
        }
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center);
      }
        .layoutWeight(1)
        .height(64)
        .padding(0)
        .backgroundColor('transparent')
        .accessibilityText(this.tr('category_accessibility'))
        .onClick(() => this.showCategoryMenu = true);
      Button() {
        this.uiIcon('mdi-plus.svg', 32, () => this.darkMode ? '#111418' : '#FFFFFF');
      }
        .width(56)
        .height(56)
        .padding(0)
        .backgroundColor(this.primaryColor())
        .borderRadius(16)
        .accessibilityText(this.tr('ui_078'))
        .onClick(() => this.showAddMenu = true)
        .layoutWeight(1);
      Button() {
        Column() {
          Image($rawfile('menu.svg'))
            .width(26)
            .height(26)
            .fillColor(this.iconPurpleColor())
            .supportSvg2(true);
        }
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center);
      }
        .layoutWeight(1)
        .height(64)
        .padding(0)
        .backgroundColor('transparent')
        .accessibilityText(this.tr('menu_accessibility'))
        .onClick(() => this.showMainMenu = true);
    }
    .width('100%')
    .height(84)
    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
    .backgroundColor(this.surfaceColor());
  }

  @Builder
  private sheetHandle() {
    Row()
      .width(32)
      .height(4)
      .backgroundColor(this.darkMode ? '#737A82' : '#444B50')
      .borderRadius(2)
      .margin({ top: 10, bottom: 18 });
  }

  @Builder
  private mainMenuSheet() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.showMainMenu = false);
      Column({ space: 4 }) {
        this.sheetHandle();
        Text(this.tr('ui_079'))
          .width('100%')
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor())
          .textAlign(TextAlign.Center)
          .margin({ bottom: 8 });
        Row({ space: 20 }) {
          this.uiIcon('mdi-backup-restore.svg', 24, () => this.iconTealColor());
          Text(this.tr('ui_080')).fontSize(18).fontColor(this.primaryTextColor());
        }
        .width('100%')
        .height(52)
        .onClick(() => {
          this.showMainMenu = false;
          this.showSettings = true;
          this.settingsPage = 'backup';
        });
        Row({ space: 20 }) {
          this.uiIcon('mdi-folder-outline.svg', 24, () => this.iconGoldColor());
          Text(this.tr('ui_081')).fontSize(18).fontColor(this.primaryTextColor());
        }
        .width('100%')
        .height(52)
        .onClick(() => {
          this.showMainMenu = false;
          this.showSettings = true;
          this.settingsPage = 'categories';
        });
        Row({ space: 20 }) {
          this.uiIcon('mdi-cog-outline.svg', 24, () => this.iconCyanColor());
          Text(this.tr('ui_082')).fontSize(18).fontColor(this.primaryTextColor());
        }
        .width('100%')
        .height(52)
        .onClick(() => {
          this.showMainMenu = false;
          this.showSettings = true;
          this.settingsPage = 'main';
        });
        Row({ space: 20 }) {
          Image($rawfile('guide.svg'))
            .width(24)
            .height(24)
            .fillColor(this.primaryColor())
            .supportSvg2(true);
          Text(this.tr('ui_075')).fontSize(18).fontColor(this.primaryTextColor());
        }
        .width('100%')
        .height(52)
        .onClick(() => {
          this.showMainMenu = false;
          this.openGuide();
        });
      }
      .width('100%')
      .height('56%')
      .padding({ left: 20, right: 20, bottom: 12 })
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000');
  }

  @Builder
  private categoryMenuSheet() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.showCategoryMenu = false);
      Column() {
        this.sheetHandle();
        Text(this.tr('ui_083'))
          .width('100%')
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor())
          .textAlign(TextAlign.Center)
          .margin({ bottom: 8 });
        Scroll() {
          Column({ space: 4 }) {
            Row() {
              Text(this.tr('ui_001'))
                .fontSize(16)
                .fontColor(this.selectedCategoryId.length === 0 ? this.primaryColor() : this.primaryTextColor())
                .layoutWeight(1);
              if (this.selectedCategoryId.length === 0) {
                this.uiIcon('check.svg', 18, () => this.primaryColor());
              }
            }
            .width('100%')
            .height(48)
            .padding({ left: 12, right: 12 })
            .backgroundColor(this.selectedCategoryId.length === 0 ? this.accentSoftColor() : 'transparent')
            .borderRadius(8)
            .onClick(() => {
              this.selectedCategoryId = '';
              this.showCategoryMenu = false;
            });
            ForEach(this.vault.categories, (category: AuthenticatorCategory) => {
              Row() {
                Text(category.name)
                  .fontSize(16)
                  .fontColor(this.selectedCategoryId === category.id ? this.primaryColor() : this.primaryTextColor())
                  .layoutWeight(1);
                if (this.selectedCategoryId === category.id) {
                  this.uiIcon('check.svg', 18, () => this.primaryColor());
                }
              }
              .width('100%')
              .height(48)
              .padding({ left: 12, right: 12 })
              .backgroundColor(this.selectedCategoryId === category.id ? this.accentSoftColor() : 'transparent')
              .borderRadius(8)
              .onClick(() => {
                this.selectedCategoryId = category.id;
                this.showCategoryMenu = false;
              });
            }, (category: AuthenticatorCategory) => category.id);
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Auto)
        .scrollable(ScrollDirection.Vertical)
        .initialOffset({ xOffset: 0, yOffset: 0 })
        .align(Alignment.TopStart);
      }
      .width('100%')
      .height('56%')
      .justifyContent(FlexAlign.Start)
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 20, right: 20, bottom: 12 })
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000');
  }

  @Builder
  private addMenuSheet() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.showAddMenu = false);
      Column() {
        this.sheetHandle();
        Text(this.tr('ui_084'))
          .width('100%')
          .fontSize(24)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor())
          .textAlign(TextAlign.Center)
          .margin({ bottom: 12 });
        Row({ space: 20 }) {
          Image($rawfile('qr-code.svg'))
            .width(24)
            .height(24)
            .fillColor(this.primaryColor())
            .supportSvg2(true);
          Text(this.tr('ui_085')).fontSize(18).fontColor(this.primaryTextColor());
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          this.showAddMenu = false;
          this.scanOtpUri();
        });
        Row({ space: 20 }) {
          Image($rawfile('key.svg'))
            .width(24)
            .height(24)
            .fillColor(this.iconGoldColor())
            .supportSvg2(true);
          Text(this.tr('ui_086')).fontSize(18).fontColor(this.primaryTextColor());
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          this.showAddMenu = false;
          this.openNewEditor();
        });
        Row({ space: 20 }) {
          Image($rawfile('uri.svg'))
            .width(24)
            .height(24)
            .fillColor(this.iconCyanColor())
            .supportSvg2(true);
          Text(this.tr('ui_087')).fontSize(18).fontColor(this.primaryTextColor());
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          this.showAddMenu = false;
          this.openUriEditor();
        });
        Row({ space: 20 }) {
          Image($rawfile('uri-list.svg'))
            .width(24)
            .height(24)
            .fillColor(this.iconCyanColor())
            .supportSvg2(true);
          Text(this.tr('ui_076')).fontSize(18).fontColor(this.primaryTextColor());
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          this.showAddMenu = false;
          this.chooseExternalImport('uri-list');
        });
        Row({ space: 20 }) {
          Image($rawfile('apps.svg'))
            .width(24)
            .height(24)
            .fillColor(this.iconPurpleColor())
            .supportSvg2(true);
          Text(this.tr('ui_088')).fontSize(18).fontColor(this.primaryTextColor());
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          this.showAddMenu = false;
          this.chooseOtherFile();
        });
        Row({ space: 20 }) {
          Image($rawfile('restore.svg'))
            .width(24)
            .height(24)
            .fillColor(this.iconTealColor())
            .supportSvg2(true);
          Text(this.tr('ui_089')).fontSize(18).fontColor(this.primaryTextColor());
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          this.showAddMenu = false;
          this.chooseBackupFile();
        });
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 16 })
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000');
  }

  @Builder
  private importMenuSheet() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.showImportMenu = false);
      Column() {
        this.sheetHandle();
        Text(this.tr('ui_090'))
          .width('100%')
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor())
          .textAlign(TextAlign.Center)
          .margin({ bottom: 12 });
        Scroll() {
          Column() {
            Text('Stratum')
              .width('100%')
              .height(48)
              .fontSize(16)
              .fontColor(this.primaryTextColor())
              .onClick(() => {
                this.showImportMenu = false;
                this.pendingBackupUri = this.pendingExternalImportUri;
                this.backupAction = 'stratumImport';
                this.password = '';
                this.showPasswordDialog = true;
              });
            ForEach(EXTERNAL_IMPORT_OPTIONS, (option: ExternalImportOption) => {
              Text(this.importFormatLabel(option.format))
                .width('100%')
                .height(48)
                .fontSize(16)
                .fontColor(this.primaryTextColor())
                .onClick(() => {
                  this.showImportMenu = false;
                  this.startExternalImport(this.pendingExternalImportUri, option.format);
                });
            }, (option: ExternalImportOption) => option.format);
          }
          .width('100%');
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Auto);
      }
      .width('100%')
      .height('65%')
      .padding({ left: 20, right: 20, bottom: 16 })
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000');
  }

  @Builder
  private sortMenu() {
    Column() {
      Row() {
        Blank().layoutWeight(1).onClick(() => this.showSortMenu = false);
        Column({ space: 0 }) {
          ForEach(this.sortOptions(), (option: SortOption) => {
            Row() {
              Text(option.label)
                .fontSize(16)
                .fontColor(this.primaryTextColor())
                .layoutWeight(1);
              Text(this.sortMode === option.mode ? '◉' : '○')
                .fontSize(20)
                .fontColor(this.sortMode === option.mode ? this.primaryColor() : this.secondaryTextColor());
            }
            .width(226)
            .height(48)
            .padding({ left: 16, right: 16 })
            .onClick(() => {
              this.showSortMenu = false;
              this.saveAppPreferences(this.viewMode, option.mode);
            });
          }, (option: SortOption) => option.mode);
          Row().width('100%').height(1).backgroundColor(this.darkMode ? '#454A50' : '#DDE3EA');
          Row() {
            Text(this.lockOrdering ? this.tr('ui_091') : this.tr('ui_092'))
              .fontSize(16)
              .fontColor(this.primaryTextColor())
              .layoutWeight(1);
            if (this.lockOrdering) {
              this.uiIcon('check.svg', 20, () => this.primaryColor());
            }
          }
          .width('100%')
          .height(48)
          .padding({ left: 16, right: 16 })
          .onClick(() => {
            this.showSortMenu = false;
            this.saveAppPreferences(this.viewMode, this.sortMode, this.codeGroupSize,
              this.showUsernames, this.tapToCopy, !this.lockOrdering);
          });
        }
        .width(226)
        .padding({ top: 4, bottom: 4 })
        .backgroundColor(this.darkMode ? '#292D32' : '#E9EFF7')
        .borderRadius(4)
        .shadow({ radius: 10, color: '#33000000', offsetX: 0, offsetY: 3 });
      }
      .width('100%')
      .padding({ top: 10, right: 4 });
      Blank().layoutWeight(1).onClick(() => this.showSortMenu = false);
    }
    .width('100%')
    .height('100%');
  }

  @Builder
  private accountMenuSheet() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.accountMenuId = '');
      Column() {
        this.sheetHandle();
        Text(this.tr('ui_093'))
          .width('100%')
          .fontSize(24)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor())
          .textAlign(TextAlign.Center)
          .margin({ bottom: 12 });
        ForEach(this.vault.authenticators.filter((item: AuthenticatorRecord) => item.id === this.accountMenuId),
          (item: AuthenticatorRecord) => {
            Row({ space: 20 }) {
              this.uiIcon('mdi-pencil-outline.svg', 24, () => this.primaryColor());
              Text(this.tr('ui_094')).fontSize(18).fontColor(this.primaryTextColor());
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              this.accountMenuId = '';
              this.openEditEditor(item);
            });
            Row({ space: 20 }) {
              this.uiIcon('mdi-image-outline.svg', 24, () => this.iconPurpleColor());
              Text(this.tr('ui_095')).fontSize(18).fontColor(this.primaryTextColor());
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              this.accountMenuId = '';
              this.openIconPicker(item);
            });
            Row({ space: 20 }) {
              this.uiIcon('mdi-folder-outline.svg', 24, () => this.iconGoldColor());
              Text(this.tr('ui_096')).fontSize(18).fontColor(this.primaryTextColor());
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              this.assignmentCategoryName = '';
              this.categoryAssignmentId = item.id;
              this.accountMenuId = '';
            });
            Row({ space: 20 }) {
              this.uiIcon('qr-code.svg', 24, () => this.iconCyanColor());
              Text(this.tr('ui_097')).fontSize(18).fontColor(this.primaryTextColor());
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              this.accountMenuId = '';
              this.openQrCode(item);
            });
            if (this.sortMode === 'custom') {
              Row({ space: 20 }) {
                this.uiIcon('mdi-swap-vertical.svg', 24, () => this.iconTealColor());
                Text(this.tr('ui_098')).fontSize(18).fontColor(this.primaryTextColor());
              }
              .width('100%')
              .height(56)
              .onClick(() => {
                this.accountMenuId = '';
                if (this.lockOrdering) {
                  this.showToast(this.tr('ui_006'));
                } else {
                  this.reorderId = item.id;
                }
              });
            }
            Row({ space: 20 }) {
              this.uiIcon('mdi-delete-outline.svg', 24, () => this.iconRoseColor());
              Text(this.tr('ui_099')).fontSize(18).fontColor('#BA1A1A');
            }
            .width('100%')
            .height(56)
            .onClick(() => this.requestDelete(item));
          }, (item: AuthenticatorRecord) => item.id);
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 16 })
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000');
  }

  @Builder
  private reorderSheet() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.reorderId = '');
      Column() {
        this.sheetHandle();
        Text(this.tr('ui_098'))
          .width('100%')
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor())
          .textAlign(TextAlign.Center)
          .margin({ bottom: 12 });
        ForEach(this.vault.authenticators.filter((item: AuthenticatorRecord) => item.id === this.reorderId),
          (item: AuthenticatorRecord) => {
            Row({ space: 20 }) {
              this.uiIcon('mdi-arrow-up.svg', 24, () => this.iconTealColor());
              Text(this.tr('ui_100')).fontSize(18).fontColor(this.primaryTextColor());
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              this.reorderId = '';
              this.moveAuthenticator(item, -1);
            });
            Row({ space: 20 }) {
              this.uiIcon('mdi-arrow-down.svg', 24, () => this.iconTealColor());
              Text(this.tr('ui_101')).fontSize(18).fontColor(this.primaryTextColor());
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              this.reorderId = '';
              this.moveAuthenticator(item, 1);
            });
          }, (item: AuthenticatorRecord) => item.id);
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 16 })
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000');
  }

  @Builder
  private categoryAssignmentSheet() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.categoryAssignmentId = '');
      Column() {
        this.sheetHandle();
        Text(this.tr('ui_096'))
          .width('100%')
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor())
          .textAlign(TextAlign.Center)
          .margin({ bottom: 12 });
        ForEach(this.vault.authenticators.filter((item: AuthenticatorRecord) => item.id === this.categoryAssignmentId),
          (item: AuthenticatorRecord) => {
            Row({ space: 8 }) {
              TextInput({ placeholder: this.tr('ui_102'), text: this.assignmentCategoryName })
                .layoutWeight(1)
                .height(48)
                .fontSize(16)
                .backgroundColor('transparent')
                .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 8 })
                .padding({ left: 12, right: 12 })
                .onChange((value: string) => this.assignmentCategoryName = value);
              Button(this.tr('ui_084'))
                .height(48)
                .fontSize(14)
                .backgroundColor(this.primaryColor())
                .fontColor('#FFFFFF')
                .borderRadius(8)
                .onClick(() => this.createCategoryForAssignment(item));
            }
            .width('100%')
            .margin({ bottom: 8 });
            Scroll() {
              Column() {
                Row() {
                  Text(this.tr('ui_002'))
                    .fontSize(18)
                    .fontColor(this.primaryTextColor())
                    .layoutWeight(1);
                  if (item.categoryId.length === 0) {
                    this.uiIcon('check.svg', 20, () => this.primaryColor());
                  }
                }
                .width('100%')
                .height(52)
                .onClick(() => this.assignCategory(item, ''));
                ForEach(this.vault.categories, (category: AuthenticatorCategory) => {
                  Row() {
                    Text(category.name)
                      .fontSize(18)
                      .fontColor(this.primaryTextColor())
                      .layoutWeight(1);
                    if (item.categoryId === category.id) {
                      this.uiIcon('check.svg', 20, () => this.primaryColor());
                    }
                  }
                  .width('100%')
                  .height(52)
                  .onClick(() => this.assignCategory(item, category.id));
                }, (category: AuthenticatorCategory) => category.id);
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .justifyContent(FlexAlign.Start);
            }
            .layoutWeight(1)
            .width('100%')
            .scrollBar(BarState.Auto)
            .scrollable(ScrollDirection.Vertical)
            .initialOffset({ xOffset: 0, yOffset: 0 })
            .align(Alignment.TopStart);
          }, (item: AuthenticatorRecord) => item.id);
      }
      .width('100%')
      .height('62%')
      .padding({ left: 20, right: 20, bottom: 16 })
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000');
  }

  @Builder
  private settingsContent() {
    Column() {
      Row({ space: 16 }) {
        Button() {
          this.uiIcon('mdi-arrow-left.svg', 24, () => this.primaryTextColor());
        }
          .width(48)
          .height(48)
          .padding(0)
          .backgroundColor('transparent')
          .accessibilityText(this.tr('ui_103'))
          .onClick(() => {
            if (this.settingsPage === 'main') {
              this.showSettings = false;
            } else {
              this.settingsPage = 'main';
            }
          });
        Text(this.settingsPage === 'categories' ? this.tr('ui_081') : this.settingsPage === 'backup' ? this.tr('ui_080') :
          this.settingsPage === 'icons' ? this.tr('ui_034') :
            this.settingsPage === 'about' ? this.tr('about_title') : this.tr('ui_082'))
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor());
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 });
      if (this.settingsPage === 'categories') {
        this.categoriesSettingsContent();
      } else if (this.settingsPage === 'backup') {
        this.backupSettingsContent();
      } else if (this.settingsPage === 'icons') {
        this.iconPacksContent();
      } else if (this.settingsPage === 'about') {
        this.aboutSettingsContent();
      } else {
        this.generalSettingsContent();
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.pageColor());
  }

  @Builder
  private generalSettingsContent() {
    Scroll() {
      Column({ space: 0 }) {
        Text(this.tr('ui_104'))
          .width('100%')
          .fontSize(16)
          .fontColor(this.secondaryTextColor())
          .padding({ left: 16, top: 12, bottom: 8 });
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('ui_105'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text(this.tr('ui_106'))
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          Toggle({ type: ToggleType.Switch, isOn: this.tapToCopy })
            .selectedColor(this.primaryColor())
            .onChange((value: boolean) => this.saveAppPreferences(this.viewMode, this.sortMode,
              this.codeGroupSize, this.showUsernames, value));
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('ui_107'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text(this.tr('ui_108'))
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          Toggle({ type: ToggleType.Switch, isOn: this.showUsernames })
            .selectedColor(this.primaryColor())
            .onChange((value: boolean) => this.saveAppPreferences(this.viewMode, this.sortMode,
              this.codeGroupSize, value, this.tapToCopy));
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Text(this.tr('ui_109'))
          .width('100%')
          .fontSize(16)
          .fontColor(this.secondaryTextColor())
          .padding({ left: 16, top: 12, bottom: 8 });
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('ui_110'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text(this.tr('ui_111'))
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          Toggle({ type: ToggleType.Switch, isOn: this.darkMode })
            .selectedColor(this.primaryColor())
            .onChange(() => this.toggleTheme());
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Text(this.tr('ui_112'))
          .width('100%')
          .fontSize(16)
          .fontColor(this.secondaryTextColor())
          .padding({ left: 16, top: 12, bottom: 8 });
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('ui_113'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text(this.tr('ui_114'))
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          Button(this.viewModeLabel())
            .fontSize(14)
            .backgroundColor('transparent')
            .fontColor(this.primaryColor())
            .onClick(() => {
              const next: AuthenticatorViewMode = this.viewMode === 'default' ? 'compact' :
                this.viewMode === 'compact' ? 'tile' : 'default';
              this.saveAppPreferences(next);
            });
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('ui_115'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text(this.tr('ui_116'))
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          Button(this.codeGroupLabel())
            .fontSize(14)
            .backgroundColor('transparent')
            .fontColor(this.primaryColor())
            .onClick(() => this.saveAppPreferences(this.viewMode, this.sortMode, this.nextCodeGroupSize()));
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('ui_117'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text(this.tr('ui_118'))
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          this.uiIcon('mdi-chevron-right.svg', 24, () => this.secondaryTextColor());
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .onClick(() => this.settingsPage = 'backup');
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('ui_081'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text(this.tr('ui_119'))
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          this.uiIcon('mdi-chevron-right.svg', 24, () => this.secondaryTextColor());
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .onClick(() => this.settingsPage = 'categories');
        Text(this.tr('ui_121'))
          .width('100%')
          .fontSize(16)
          .fontColor(this.secondaryTextColor())
          .padding({ left: 16, top: 12, bottom: 8 });
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('about_title'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text(this.tr('about_settings_summary'))
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          this.uiIcon('mdi-chevron-right.svg', 24, () => this.secondaryTextColor());
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .onClick(() => this.settingsPage = 'about');
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('ui_122'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text(this.tr('ui_123'))
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          this.uiIcon('mdi-chevron-right.svg', 24, () => this.secondaryTextColor());
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .onClick(() => this.openPrivacyPolicy());
        Text(this.tr('ui_124'))
          .fontSize(12)
          .fontColor(this.secondaryTextColor())
          .padding({ left: 20, right: 20, top: 12, bottom: 20 });
      }
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto);
  }

  @Builder
  private aboutSettingsContent() {
    Scroll() {
      Column({ space: 0 }) {
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('about_version'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text(this.appVersion)
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('about_developer'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text('Fandy Chen')
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('about_license'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text('GPL-3.0')
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(this.tr('about_source'))
              .fontSize(16)
              .fontColor(this.primaryTextColor());
            Text('https://github.com/fandych/authenticator')
              .fontSize(14)
              .fontColor(this.primaryColor())
              .wordBreak(WordBreak.BREAK_ALL);
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          this.uiIcon('mdi-chevron-right.svg', 24, () => this.secondaryTextColor());
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .onClick(() => this.openSourceRepository());
        Text(this.tr('about_other_information'))
          .width('100%')
          .fontSize(16)
          .fontColor(this.secondaryTextColor())
          .padding({ left: 16, top: 12, bottom: 8 });
        Text(this.tr('about_description'))
          .fontSize(14)
          .fontColor(this.secondaryTextColor())
          .padding({ left: 20, right: 20, top: 12, bottom: 20 });
      }
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto);
  }

  @Builder
  private categoriesSettingsContent() {
    Scroll() {
      Column({ space: 12 }) {
        Text(this.tr('ui_119'))
          .fontSize(14)
          .fontColor(this.secondaryTextColor());
        Row({ space: 8 }) {
          TextInput({ placeholder: this.tr('ui_125'), text: this.categoryName })
            .layoutWeight(1)
            .fontSize(16)
            .backgroundColor('transparent')
            .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 4 })
            .padding({ left: 16, right: 16, top: 10, bottom: 10 })
            .onChange((value: string) => this.categoryName = value);
          Button() {
            this.uiIcon('mdi-plus.svg', 24, () => this.onAccentSoftColor());
          }
            .width(48)
            .height(48)
            .padding(0)
            .backgroundColor(this.accentSoftColor())
            .borderRadius(8)
            .accessibilityText(this.tr('ui_126'))
            .onClick(() => this.createCategory());
        }
        ForEach(this.vault.categories, (category: AuthenticatorCategory) => {
          Row() {
            Text(category.name)
              .fontSize(16)
              .fontColor(this.primaryTextColor())
              .layoutWeight(1);
            Button() {
              this.uiIcon('mdi-close.svg', 24, () => this.secondaryTextColor());
            }
              .width(48)
              .height(48)
              .padding(0)
              .backgroundColor('transparent')
              .accessibilityText(this.tr('delete_category', [category.name]))
              .onClick(() => this.removeCategory(category.id));
          }
          .width('100%')
          .padding({ left: 16, right: 8, top: 8, bottom: 8 })
          .backgroundColor(this.surfaceColor())
          .borderRadius(8);
        }, (category: AuthenticatorCategory) => category.id);
        if (this.vault.categories.length === 0) {
          Text(this.tr('ui_127'))
            .fontSize(14)
            .fontColor(this.secondaryTextColor());
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.Start)
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 20, right: 20, top: 16, bottom: 20 });
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto)
    .scrollable(ScrollDirection.Vertical)
    .initialOffset({ xOffset: 0, yOffset: 0 })
    .align(Alignment.TopStart);
  }

  @Builder
  private backupSettingsContent() {
    Scroll() {
      Column({ space: 14 }) {
        Text(this.tr('ui_128'))
          .fontSize(14)
          .fontColor(this.secondaryTextColor());
        Button(this.tr('ui_129'))
          .width('100%')
          .height(48)
          .backgroundColor(this.primaryColor())
          .fontColor('#FFFFFF')
          .borderRadius(8)
          .onClick(() => this.openExportPasswordDialog());
        Button(this.tr('ui_130'))
          .width('100%')
          .height(48)
          .backgroundColor('transparent')
          .fontColor(this.primaryColor())
          .border({ width: 1, color: this.primaryColor(), radius: 8 })
          .onClick(() => this.showUrlExportWarning = true);
      }
      .padding({ left: 20, right: 20, top: 16, bottom: 20 });
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto);
  }

  @Builder
  private iconPacksContent() {
    Scroll() {
      Column({ space: 12 }) {
        Text(this.tr('ui_131'))
          .fontSize(14)
          .fontColor(this.secondaryTextColor());
        Button(this.tr('ui_132'))
          .width('100%')
          .height(48)
          .backgroundColor(this.primaryColor())
          .fontColor('#FFFFFF')
          .borderRadius(8)
          .onClick(() => this.importIconPack());
        Button(this.tr('ui_133'))
          .width('100%')
          .height(48)
          .backgroundColor('transparent')
          .fontColor(this.primaryColor())
          .border({ width: 1, color: this.primaryColor(), radius: 24 })
          .onClick(() => this.openIconPackWebsite());
        if (this.iconPacks.length === 0) {
          Text(this.tr('ui_134'))
            .width('100%')
            .fontSize(14)
            .fontColor(this.secondaryTextColor())
            .textAlign(TextAlign.Center)
            .padding({ top: 24, bottom: 24 });
        }
        ForEach(this.iconPacks, (pack: IconPack) => {
          Column({ space: 8 }) {
            Row() {
              Text(pack.name)
                .fontSize(17)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.primaryTextColor())
                .layoutWeight(1);
              Text(this.trCount('icon_count', [pack.icons.length], [pack.icons.length]))
                .fontSize(13)
                .fontColor(this.secondaryTextColor());
            }
            if (pack.description.length > 0) {
              Text(pack.description)
                .width('100%')
                .fontSize(13)
                .fontColor(this.secondaryTextColor());
            }
            Row({ space: 8 }) {
              if (pack.url.length > 0) {
                Button(this.tr('ui_135'))
                  .layoutWeight(1)
                  .backgroundColor('transparent')
                  .fontColor(this.primaryColor())
                  .onClick(() => this.openIconPackWebsite(pack.url));
              }
              Button(this.tr('ui_099'))
                .layoutWeight(1)
                .backgroundColor('transparent')
                .fontColor(this.darkMode ? '#FFB4AB' : '#BA1A1A')
                .onClick(() => this.requestIconPackDelete(pack.name));
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor(this.surfaceColor())
          .borderRadius(8);
        }, (pack: IconPack) => pack.name);
      }
      .padding({ left: 20, right: 20, top: 16, bottom: 20 });
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto);
  }

  @Builder
  private qrCodeDialog() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.closeQrCode());
      Column({ space: 14 }) {
        Text(this.tr('ui_136'))
          .width('100%')
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor())
          .textAlign(TextAlign.Center);
        QRCode(this.qrUri)
          .width(260)
          .height(260)
          .padding(12)
          .backgroundColor('#FFFFFF');
        Text(this.tr('ui_137'))
          .width('100%')
          .fontSize(13)
          .fontColor(this.secondaryTextColor())
          .textAlign(TextAlign.Center);
        Row({ space: 8 }) {
          Button(this.tr('ui_138'))
            .layoutWeight(1)
            .backgroundColor(this.surfaceColor())
            .fontColor(this.primaryTextColor())
            .onClick(() => this.closeQrCode());
          Button(this.tr('ui_139'))
            .layoutWeight(1)
            .backgroundColor(this.primaryColor())
            .fontColor('#FFFFFF')
            .onClick(() => this.showQrCopyWarning = true);
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 20, bottom: 20 })
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000');
  }

  @Builder
  private urlExportWarningDialog() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.showUrlExportWarning = false);
      Column({ space: 12 }) {
        Text(this.tr('ui_140'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.primaryTextColor());
        Text(this.tr('ui_141'))
          .fontSize(14)
          .fontColor(this.secondaryTextColor());
        Row({ space: 8 }) {
          Button(this.tr('ui_142'))
            .layoutWeight(1)
            .backgroundColor(this.surfaceColor())
            .fontColor(this.primaryTextColor())
            .onClick(() => this.showUrlExportWarning = false);
          Button(this.tr('ui_143'))
            .layoutWeight(1)
            .backgroundColor(this.primaryColor())
            .fontColor('#FFFFFF')
            .onClick(() => this.exportUrlList());
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 12, topRight: 12 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000');
  }

  @Builder
  private qrCopyWarningDialog() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.showQrCopyWarning = false);
      Column({ space: 12 }) {
        Text(this.tr('ui_144'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.primaryTextColor());
        Text(this.tr('ui_145'))
          .fontSize(14)
          .fontColor(this.secondaryTextColor());
        Row({ space: 8 }) {
          Button(this.tr('ui_142'))
            .layoutWeight(1)
            .backgroundColor(this.surfaceColor())
            .fontColor(this.primaryTextColor())
            .onClick(() => this.showQrCopyWarning = false);
          Button(this.tr('ui_146'))
            .layoutWeight(1)
            .backgroundColor(this.primaryColor())
            .fontColor('#FFFFFF')
            .onClick(() => this.copyQrUri());
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 12, topRight: 12 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000');
  }

  @Builder
  private iconPickerSheet() {
    Column() {
      Blank().layoutWeight(1).onClick(() => {
        this.showIconPicker = false;
        this.iconPickerAuthenticatorId = '';
      });
      Column({ space: 10 }) {
        Row() {
          Text(this.tr('ui_147'))
            .fontSize(22)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.primaryTextColor())
            .layoutWeight(1);
          Button() {
            this.uiIcon('mdi-close.svg', 24, () => this.secondaryTextColor());
          }
            .width(40)
            .height(40)
            .padding(0)
            .backgroundColor('transparent')
            .accessibilityText(this.tr('ui_148'))
            .onClick(() => {
              this.showIconPicker = false;
              this.iconPickerAuthenticatorId = '';
            });
        }
        TextInput({ placeholder: this.tr('ui_149'), text: this.iconSearchText })
          .height(48)
          .backgroundColor(this.surfaceColor())
          .onChange((value: string) => this.iconSearchText = value);
        Scroll() {
          Row({ space: 8 }) {
            Button(this.tr('ui_059'))
              .fontSize(14)
              .backgroundColor(this.selectedIconPackName.length === 0
                ? this.accentSoftColor() : this.surfaceColor())
              .fontColor(this.selectedIconPackName.length === 0
                ? this.onAccentSoftColor() : this.primaryTextColor())
              .onClick(() => this.selectedIconPackName = '');
            ForEach(this.iconPacks, (pack: IconPack) => {
              Button(pack.name)
                .fontSize(14)
                .backgroundColor(this.selectedIconPackName === pack.name
                  ? this.accentSoftColor() : this.surfaceColor())
                .fontColor(this.selectedIconPackName === pack.name
                  ? this.onAccentSoftColor() : this.primaryTextColor())
                .onClick(() => this.selectedIconPackName = pack.name);
            }, (pack: IconPack) => pack.name);
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off);
        Row({ space: 8 }) {
          Button(this.tr('ui_150'))
            .layoutWeight(1)
            .backgroundColor(this.surfaceColor())
            .fontColor(this.primaryTextColor())
            .onClick(() => this.resetAccountIcon());
          Button(this.tr('ui_151'))
            .layoutWeight(1)
            .backgroundColor(this.surfaceColor())
            .fontColor(this.primaryTextColor())
            .onClick(() => this.importCustomIconForAccount());
        }
        if (this.selectedIconPackName.length === 0) {
          if (this.filteredDefaultIconKeys().length === 0) {
            Text(this.tr('ui_152'))
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
          }
        } else if (this.selectedIconEntries().length === 0) {
          Text(this.tr('ui_152'))
            .fontSize(14)
            .fontColor(this.secondaryTextColor());
        }
        Scroll() {
          Grid() {
            if (this.selectedIconPackName.length === 0) {
              ForEach(this.filteredDefaultIconKeys(), (iconKey: string) => {
                GridItem() {
                  Column({ space: 6 }) {
                    Image(this.defaultIconSource(iconKey))
                      .width(48)
                      .height(48);
                    Text(iconKey)
                      .width('100%')
                      .fontSize(11)
                      .fontColor(this.primaryTextColor())
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .textAlign(TextAlign.Center);
                  }
                  .width('100%')
                  .height(82)
                  .justifyContent(FlexAlign.Center)
                  .onClick(() => this.assignDefaultIcon(iconKey));
                }
              }, (iconKey: string) => iconKey);
            } else {
              ForEach(this.selectedIconEntries(), (icon: IconPackEntry) => {
                GridItem() {
                  Column({ space: 6 }) {
                    Image(this.iconImageSource(icon.data))
                      .width(48)
                      .height(48);
                    Text(icon.name)
                      .width('100%')
                      .fontSize(11)
                      .fontColor(this.primaryTextColor())
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .textAlign(TextAlign.Center);
                  }
                  .width('100%')
                  .height(82)
                  .justifyContent(FlexAlign.Center)
                  .onClick(() => this.assignCustomIcon(icon.data));
                }
              }, (icon: IconPackEntry) => icon.name);
            }
          }
          .columnsTemplate('1fr 1fr 1fr 1fr')
          .columnsGap(8)
          .rowsGap(8)
          .width('100%');
        }
        .layoutWeight(1)
        .scrollBar(BarState.Auto);
      }
      .width('100%')
      .height('76%')
      .padding({ left: 20, right: 20, bottom: 16 })
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000');
  }

  @Builder
  private iconPackDeleteDialog() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.showIconPackDeleteDialog = false);
      Column({ space: 12 }) {
        Text(this.tr('ui_153'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.primaryTextColor());
        Text(this.tr('ui_154'))
          .fontSize(14)
          .fontColor(this.secondaryTextColor());
        Row({ space: 8 }) {
          Button(this.tr('ui_142'))
            .layoutWeight(1)
            .backgroundColor(this.darkMode ? '#374151' : '#EDF1F8')
            .fontColor(this.primaryTextColor())
            .onClick(() => this.showIconPackDeleteDialog = false);
          Button(this.tr('ui_099'))
            .layoutWeight(1)
            .backgroundColor('#B42318')
            .fontColor('#FFFFFF')
            .onClick(() => this.confirmIconPackDelete());
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 12, topRight: 12 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000');
  }

  pageTransition() {
    PageTransitionEnter({ curve: curves.springMotion(0.35, 1, 0) })
      .opacity(0)
    PageTransitionExit({ curve: curves.springMotion(0.35, 1, 0) })
      .opacity(0)
  }

  @Builder
  private guideSection(title: string, content: string) {
    Column({ space: 6 }) {
      Text(title)
        .width('100%')
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.primaryTextColor());
      Text(content)
        .width('100%')
        .fontSize(14)
        .lineHeight(22)
        .fontColor(this.secondaryTextColor());
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start);
  }

  @Builder
  private guideSheet() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.showGuide = false);
      Column() {
        this.sheetHandle();
        Row() {
          Blank().width(40);
          Text(this.tr('ui_075'))
            .layoutWeight(1)
            .fontSize(22)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.primaryTextColor())
            .textAlign(TextAlign.Center);
          Button() {
            this.uiIcon('mdi-close.svg', 24, () => this.primaryTextColor());
          }
          .width(40)
          .height(40)
          .padding(0)
          .backgroundColor('transparent')
          .accessibilityText(this.tr('ui_155'))
          .onClick(() => this.showGuide = false);
        }
        .width('100%')
        .padding({ left: 16, right: 16 })
        .margin({ bottom: 12 });
        Scroll() {
          Column({ space: 20 }) {
            this.guideSection(this.tr('ui_156'),
              this.tr('ui_157'));
            this.guideSection(this.tr('ui_085'),
              this.tr('ui_158'));
            this.guideSection(this.tr('ui_086'),
              this.tr('ui_159'));
            this.guideSection(this.tr('ui_087'),
              this.tr('ui_160'));
            this.guideSection(this.tr('ui_014'),
              this.tr('ui_161'));
            this.guideSection(this.tr('ui_162'),
              this.tr('ui_163'));
            this.guideSection(this.tr('ui_164'),
              this.tr('ui_165'));
            this.guideSection(this.tr('ui_166'),
              this.tr('ui_167'));
          }
          .width('100%')
          .padding({ left: 20, right: 20, bottom: 16 });
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Auto);
        Button(this.tr('ui_168'))
          .width('100%')
          .height(48)
          .backgroundColor(this.primaryColor())
          .fontColor('#FFFFFF')
          .borderRadius(8)
          .margin({ bottom: 20 })
          .onClick(() => {
            this.showGuide = false;
            this.showAddMenu = true;
          });
      }
      .width('100%')
      .height('82%')
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000');
  }

  @Builder
  private editorContent() {
    Column() {
      this.sheetHandle();
      Text(this.editingId.length === 0 ? this.tr('ui_169') : this.tr('ui_093'))
        .width('100%')
        .fontSize(24)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.primaryTextColor())
        .textAlign(TextAlign.Center)
        .margin({ bottom: 18 });
      Scroll() {
        Column({ space: 12 }) {
          Button(this.typeLabel(this.editor.type))
            .width('100%')
            .height(56)
            .fontSize(16)
            .backgroundColor('transparent')
            .fontColor(this.primaryTextColor())
            .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 4 })
            .onClick(() => this.showTypeOptions = !this.showTypeOptions);
          if (this.showTypeOptions) {
            Scroll() {
              Row({ space: 8 }) {
                ForEach(TYPES, (type: AuthenticatorType) => {
                  Button(this.typeLabel(type))
                    .fontSize(13)
                    .backgroundColor(this.editor.type === type ? this.accentSoftColor() : this.surfaceColor())
                    .fontColor(this.editor.type === type ? this.onAccentSoftColor() : this.primaryTextColor())
                    .onClick(() => {
                      const digits = type === this.editor.type ? this.editor.digits :
                        type === 'TOTP' || type === 'HOTP' ? 6 : type === 'Steam' ? 5 : type === 'Yandex' ? 8 : 6;
                      this.setEditor({ type, digits });
                      this.digitsText = String(digits);
                      this.showTypeOptions = false;
                    });
                }, (type: AuthenticatorType) => type);
              }
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off);
          }
          TextInput({ placeholder: this.tr('ui_170'), text: this.editor.issuer })
            .height(56)
            .fontSize(16)
            .fontColor(this.primaryTextColor())
            .backgroundColor('transparent')
            .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 4 })
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => this.setEditor({ issuer: value }));
          TextInput({ placeholder: this.tr('ui_171'), text: this.editor.username })
            .height(56)
            .fontSize(16)
            .fontColor(this.primaryTextColor())
            .backgroundColor('transparent')
            .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 4 })
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => this.setEditor({ username: value }));
          TextInput({ placeholder: this.tr('ui_172'), text: this.editor.secret })
            .height(56)
            .fontSize(16)
            .fontColor(this.primaryTextColor())
            .backgroundColor('transparent')
            .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 4 })
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => this.setEditor({ secret: value }));
          if (this.editor.type === 'mOTP' || this.editor.type === 'Yandex') {
            TextInput({ placeholder: this.editor.type === 'mOTP' ? 'PIN' : 'Yandex PIN', text: this.editor.pin })
              .height(56)
              .fontSize(16)
              .fontColor(this.primaryTextColor())
              .backgroundColor('transparent')
              .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 4 })
              .padding({ left: 16, right: 16 })
              .onChange((value: string) => this.setEditor({ pin: value }));
          }
          Button(this.showAdvancedOptions ? this.tr('ui_173') : this.tr('ui_174'))
            .width('100%')
            .height(48)
            .fontSize(15)
            .backgroundColor('transparent')
            .fontColor(this.primaryColor())
            .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 24 })
            .onClick(() => this.showAdvancedOptions = !this.showAdvancedOptions);
          if (this.showAdvancedOptions) {
            TextInput({ placeholder: this.tr('ui_175'), text: this.editor.icon })
              .height(56)
              .fontSize(16)
              .backgroundColor('transparent')
              .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 4 })
              .padding({ left: 16, right: 16 })
              .onChange((value: string) => this.setEditor({ icon: value }));
            if (this.editor.type === 'TOTP' || this.editor.type === 'HOTP') {
              Text(this.tr('ui_176'))
                .fontSize(14)
                .fontColor(this.secondaryTextColor());
              Row({ space: 8 }) {
                ForEach(ALGORITHMS, (algorithm: OtpAlgorithm) => {
                  Button(algorithm)
                    .fontSize(13)
                    .backgroundColor(this.editor.algorithm === algorithm ? this.accentSoftColor() : this.surfaceColor())
                    .fontColor(this.editor.algorithm === algorithm ? this.onAccentSoftColor() : this.primaryTextColor())
                    .onClick(() => this.setEditor({ algorithm }));
                }, (algorithm: OtpAlgorithm) => algorithm);
              }
              Row({ space: 8 }) {
                TextInput({ placeholder: this.tr('ui_177'), text: this.digitsText })
                  .layoutWeight(1)
                  .height(56)
                  .backgroundColor('transparent')
                  .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 4 })
                  .padding({ left: 16, right: 16 })
                  .onChange((value: string) => {
                    this.digitsText = value;
                    this.setEditor({ digits: Number(value) });
                  });
                if (this.editor.type === 'TOTP') {
                  TextInput({ placeholder: this.tr('ui_178'), text: this.periodText })
                    .layoutWeight(1)
                    .height(56)
                    .backgroundColor('transparent')
                    .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 4 })
                    .padding({ left: 16, right: 16 })
                    .onChange((value: string) => {
                      this.periodText = value;
                      this.setEditor({ period: Number(value) });
                    });
                }
              }
            }
            if (this.editor.type === 'HOTP') {
              TextInput({ placeholder: this.tr('ui_179'), text: this.counterText })
                .height(56)
                .backgroundColor('transparent')
                .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 4 })
                .padding({ left: 16, right: 16 })
                .onChange((value: string) => {
                  this.counterText = value;
                  this.setEditor({ counter: Number(value) });
                });
            }
            Text(this.tr('ui_081'))
              .fontSize(14)
              .fontColor(this.secondaryTextColor());
            Scroll() {
              Row({ space: 8 }) {
                Button(this.tr('ui_002'))
                  .backgroundColor(this.editor.categoryId.length === 0 ? this.accentSoftColor() : this.surfaceColor())
                  .fontColor(this.editor.categoryId.length === 0 ? this.onAccentSoftColor() : this.primaryTextColor())
                  .onClick(() => this.setEditor({ categoryId: '' }));
                ForEach(this.vault.categories, (category: AuthenticatorCategory) => {
                  Button(category.name)
                    .backgroundColor(this.editor.categoryId === category.id ? this.accentSoftColor() : this.surfaceColor())
                    .fontColor(this.editor.categoryId === category.id ? this.onAccentSoftColor() : this.primaryTextColor())
                    .onClick(() => this.setEditor({ categoryId: category.id }));
                }, (category: AuthenticatorCategory) => category.id);
              }
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off);
          }
        }
        .width('100%')
        .constraintSize({ minHeight: '100%' })
        .alignItems(HorizontalAlign.Start)
        .justifyContent(FlexAlign.Start)
        .padding({ left: 16, right: 16, bottom: 20 });
      }
      .layoutWeight(1)
      .scrollBar(BarState.Auto);

      Row({ space: 12 }) {
        Blank();
        Button(this.tr('ui_142'))
          .fontSize(16)
          .backgroundColor('transparent')
          .fontColor(this.primaryColor())
          .onClick(() => this.showEditor = false);
        Button(this.editingId.length === 0 ? this.tr('ui_084') : this.tr('ui_180'))
          .height(48)
          .fontSize(16)
          .backgroundColor(this.primaryColor())
          .fontColor('#FFFFFF')
          .borderRadius(8)
          .padding({ left: 28, right: 28 })
          .onClick(() => this.saveAuthenticator());
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 16 });
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16 })
    .backgroundColor(this.pageColor())
    .borderRadius({ topLeft: 16, topRight: 16 });
  }

  @Builder
  private uriEditorSheet() {
    Column() {
      Blank().layoutWeight(1).onClick(() => {
        this.showUriEditor = false;
        this.uriText = '';
      });
      Column({ space: 16 }) {
        this.sheetHandle();
        Text(this.tr('ui_181'))
          .width('100%')
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.primaryTextColor())
          .textAlign(TextAlign.Center);
        TextArea({ placeholder: this.tr('ui_182'), text: this.uriText })
          .width('100%')
          .height(120)
          .fontSize(16)
          .fontColor(this.primaryTextColor())
          .backgroundColor('transparent')
          .border({ width: 1, color: this.darkMode ? '#737A82' : '#71787E', radius: 4 })
          .padding(16)
          .onChange((value: string) => {
            this.uriText = value;
          });
        Row({ space: 12 }) {
          Button(this.tr('ui_142'))
            .layoutWeight(1)
            .height(48)
            .backgroundColor('transparent')
            .fontColor(this.primaryColor())
            .onClick(() => {
              this.showUriEditor = false;
              this.uriText = '';
            });
          Button(this.tr('ui_183'))
            .layoutWeight(1)
            .height(48)
            .backgroundColor(this.primaryColor())
            .fontColor('#FFFFFF')
            .borderRadius(8)
            .onClick(() => this.parseOtpUriField());
        }
        .width('100%');
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 20 })
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000');
  }

  @Builder
  private passwordDialog() {
    Column() {
      Blank().layoutWeight(1).onClick(() => {
        this.showPasswordDialog = false;
        this.password = '';
      });
      Column({ space: 12 }) {
        Text(this.backupAction === 'export' ? this.tr('ui_129') :
          this.backupAction === 'externalImport' ? this.tr('import_title', [this.importFormatLabel(this.pendingExternalImportFormat)]) :
            this.backupAction === 'stratumImport' ? this.tr('ui_184') : this.tr('ui_185'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.primaryTextColor());
        Text(this.backupAction === 'export'
          ? this.tr('ui_186')
          : this.backupAction === 'externalImport'
            ? this.tr('ui_187')
            : this.backupAction === 'stratumImport'
              ? this.tr('ui_188')
              : this.tr('ui_189'))
          .fontSize(13)
          .fontColor(this.secondaryTextColor());
        TextInput({ placeholder: this.tr('ui_190'), text: this.password })
          .type(InputType.Password)
          .onChange((value: string) => this.password = value);
        Row({ space: 8 }) {
          Button(this.tr('ui_142'))
            .layoutWeight(1)
            .backgroundColor(this.darkMode ? '#374151' : '#EDF1F8')
            .fontColor(this.primaryTextColor())
            .onClick(() => {
              this.showPasswordDialog = false;
              this.password = '';
            });
          Button(this.tr('ui_191'))
            .layoutWeight(1)
            .backgroundColor('#325BEA')
            .fontColor('#FFFFFF')
            .onClick(() => this.confirmPassword());
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 12, topRight: 12 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000');
  }

  @Builder
  private restoreDialog() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.cancelRestore());
      Column({ space: 12 }) {
        Text(this.tr('ui_192'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.primaryTextColor());
        Text(this.trCount('restore_summary', [this.vault.authenticators.length, this.pendingRestoreVault.authenticators.length],
          [this.vault.authenticators.length, this.pendingRestoreVault.authenticators.length]))
          .fontSize(14)
          .fontColor(this.secondaryTextColor());
        Row({ space: 8 }) {
          Button(this.tr('ui_142'))
            .layoutWeight(1)
            .backgroundColor(this.darkMode ? '#374151' : '#EDF1F8')
            .fontColor(this.primaryTextColor())
            .onClick(() => this.cancelRestore());
          Button(this.tr('ui_193'))
            .layoutWeight(1)
            .backgroundColor(this.primaryColor())
            .fontColor('#FFFFFF')
            .onClick(() => this.acceptRestore());
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 12, topRight: 12 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000');
  }

  @Builder
  private deleteDialog() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.showDeleteDialog = false);
      Column({ space: 12 }) {
        Text(this.tr('ui_194'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.primaryTextColor());
        Text(this.tr('ui_195'))
          .fontSize(14)
          .fontColor(this.secondaryTextColor());
        Row({ space: 8 }) {
          Button(this.tr('ui_142'))
            .layoutWeight(1)
            .backgroundColor(this.darkMode ? '#374151' : '#EDF1F8')
            .fontColor(this.primaryTextColor())
            .onClick(() => this.showDeleteDialog = false);
          Button(this.tr('ui_099'))
            .layoutWeight(1)
            .backgroundColor('#B42318')
            .fontColor('#FFFFFF')
            .onClick(() => this.confirmDelete());
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 12, topRight: 12 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000');
  }

  @Builder
  private migrationDialog() {
    Column() {
      Blank().layoutWeight(1).onClick(() => this.cancelMigration());
      Column({ space: 12 }) {
        Text(this.tr('ui_196'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.primaryTextColor());
        Text(this.trCount('migration_summary', [this.pendingMigrationAccounts.length, this.newMigrationAccountCount()],
          [this.pendingMigrationAccounts.length, this.newMigrationAccountCount()]))
          .fontSize(14)
          .fontColor(this.secondaryTextColor());
        Row({ space: 8 }) {
          Button(this.tr('ui_142'))
            .layoutWeight(1)
            .backgroundColor(this.darkMode ? '#374151' : '#EDF1F8')
            .fontColor(this.primaryTextColor())
            .onClick(() => this.cancelMigration());
          Button(this.tr('ui_197'))
            .layoutWeight(1)
            .backgroundColor('#325BEA')
            .fontColor('#FFFFFF')
            .onClick(() => this.acceptMigration());
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(this.pageColor())
      .borderRadius({ topLeft: 12, topRight: 12 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000');
  }

  build() {
    Stack() {
      Column() {
        if (this.showSettings) {
          this.settingsContent();
        } else {
          this.header();
          this.homeContent();
          this.bottomBar();
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.pageColor());

      if (this.showCategoryMenu) {
        this.categoryMenuSheet();
      }
      if (this.showMainMenu) {
        this.mainMenuSheet();
      }
      if (this.showAddMenu) {
        this.addMenuSheet();
      }
      if (this.showImportMenu) {
        this.importMenuSheet();
      }
      if (this.showGuide) {
        this.guideSheet();
      }
      if (this.showSortMenu) {
        this.sortMenu();
      }
      if (this.accountMenuId.length > 0) {
        this.accountMenuSheet();
      }
      if (this.reorderId.length > 0) {
        this.reorderSheet();
      }
      if (this.categoryAssignmentId.length > 0) {
        this.categoryAssignmentSheet();
      }
      if (this.showEditor) {
        Column() {
          Blank().layoutWeight(1).onClick(() => this.showEditor = false);
          this.editorContent();
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#99000000');
      }
      if (this.showUriEditor) {
        this.uriEditorSheet();
      }
      if (this.showPasswordDialog) {
        this.passwordDialog();
      }
      if (this.showRestoreDialog) {
        this.restoreDialog();
      }
      if (this.showDeleteDialog) {
        this.deleteDialog();
      }
      if (this.showMigrationDialog) {
        this.migrationDialog();
      }
      if (this.showIconPicker) {
        this.iconPickerSheet();
      }
      if (this.showIconPackDeleteDialog) {
        this.iconPackDeleteDialog();
      }
      if (this.showQrCodeDialog) {
        this.qrCodeDialog();
      }
      if (this.showQrCopyWarning) {
        this.qrCopyWarningDialog();
      }
      if (this.showUrlExportWarning) {
        this.urlExportWarningDialog();
      }
      if (this.isBackupBusy || this.isIconPackBusy) {
        Column({ space: 12 }) {
          LoadingProgress()
            .width(40)
            .height(40)
            .color(this.primaryColor());
          Text(this.busyMessage === 'reading_format' ? this.tr(this.busyMessage, [this.importFormatLabel(this.pendingExternalImportFormat)]) : this.tr(this.busyMessage))
            .fontSize(14)
            .fontColor(this.primaryTextColor());
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('#66000000')
        .onClick(() => {});
      }
    }
    .width('100%')
    .height('100%');
  }
}
