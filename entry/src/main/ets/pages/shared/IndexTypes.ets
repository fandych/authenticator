import { UIContext } from '@kit.ArkUI';
import { AuthenticatorRecord, AuthenticatorType, OtpAlgorithm, VaultData } from '../../model/otp';
import { AuthenticatorCardLayout, AuthenticatorCardSize, AuthenticatorSortMode, AuthenticatorViewMode, ThemeMode, VaultStore } from '../../model/store';
import { IconPack } from '../../model/iconpack';
import { ExternalImportFormat } from '../../model/imports';
import { resourceManager } from '@kit.LocalizationKit';
import util from '@ohos.util';
import { common } from '@kit.AbilityKit';

export interface IndexPageContext {
  localeRevision: number;
  vault: VaultData;
  darkMode: boolean;
  themeMode: ThemeMode;
  homeScroller: ListScroller;
  nowSeconds: number;
  searchText: string;
  selectedCategoryId: string;
  selectedTabIndex: number;
  showAddMenu: boolean;
  showSortMenu: boolean;
  showImportMenu: boolean;
  showGuide: boolean;
  guideExpandedQuestion: string;
  homeScrollOffset: number;
  reorderId: string;
  categoryAssignmentId: string;
  showAdvancedOptions: boolean;
  showTypeOptions: boolean;
  settingsPage: string;
  appVersion: string;
  viewMode: AuthenticatorViewMode;
  sortMode: AuthenticatorSortMode;
  codeGroupSize: number;
  showUsernames: boolean;
  tapToCopy: boolean;
  lockOrdering: boolean;
  cardSize: AuthenticatorCardSize;
  cardLayout: AuthenticatorCardLayout;
  showEditor: boolean;
  showUriEditor: boolean;
  showPasswordDialog: boolean;
  showRestoreDialog: boolean;
  showDeleteDialog: boolean;
  showMigrationDialog: boolean;
  showIconPicker: boolean;
  showQrCodeDialog: boolean;
  showQrCopyWarning: boolean;
  showUrlExportWarning: boolean;
  showIconPackDeleteDialog: boolean;
  isBackupBusy: boolean;
  isIconPackBusy: boolean;
  editor: AuthenticatorRecord;
  editingId: string;
  uriText: string;
  categoryName: string;
  assignmentCategoryName: string;
  password: string;
  backupAction: string;
  pendingBackupUri: string;
  pendingDeleteId: string;
  pendingRestoreVault: VaultData;
  pendingMigrationAccounts: Array<AuthenticatorRecord>;
  iconPacks: Array<IconPack>;
  iconPickerAuthenticatorId: string;
  selectedIconPackName: string;
  iconSearchText: string;
  iconPickerVisibleCount: number;
  isIconPickerLoading: boolean;
  iconPickerLoadToken: number;
  pendingIconPackDeleteName: string;
  pendingExternalImportFormat: ExternalImportFormat;
  pendingExternalImportUri: string;
  busyMessage: string;
  qrUri: string;
  digitsText: string;
  periodText: string;
  counterText: string;
  store: VaultStore | null;
  context: common.UIAbilityContext | null;
  timerId: number;
  base64Helper: util.Base64Helper;
  iconSourceCache: Map<string, string>;
  translatedResources: resourceManager.ResourceManager | null;
  translatedLanguage: string;
  authenticatorListItem(item: AuthenticatorRecord): void;
  authenticatorSwipeActions(item: AuthenticatorRecord): void;
  getUIContext(): UIContext;
}

export const TYPES: Array<AuthenticatorType> = ['TOTP', 'HOTP', 'mOTP', 'Steam', 'Yandex'];
export const ALGORITHMS: Array<OtpAlgorithm> = ['SHA1', 'SHA256', 'SHA512'];

export interface SortOption {
  mode: AuthenticatorSortMode;
  label: string;
}

export interface ErrorDetails {
  code?: number;
  message?: string;
}

export class LocalizedUiError extends Error {}

