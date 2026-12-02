import { common } from '@kit.AbilityKit';
import { curves } from '@kit.ArkUI';
import { resourceManager } from '@kit.LocalizationKit';
import { AuthenticatorRecord, createAuthenticator, emptyVault, VaultData } from '../model/otp';
import { AuthenticatorSortMode, AuthenticatorViewMode, VaultStore } from '../model/store';
import { IconPack } from '../model/iconpack';
import { ExternalImportFormat } from '../model/imports';
import bundleManager from '@ohos.bundle.bundleManager';
import util from '@ohos.util';
import * as IndexStateHelpers from './shared/IndexStateHelpers';
import { header as buildHeader } from './components/AuthenticatorDisplay';
import { homeContent as buildHomeContent } from './components/HomeScreen';
import { bottomBar as buildBottomBar } from './components/HomeScreen';
import { mainMenuSheet as buildMainMenuSheet } from './components/HomeScreen';
import { categoryMenuSheet as buildCategoryMenuSheet } from './components/NavigationSheets';
import { addMenuSheet as buildAddMenuSheet } from './components/NavigationSheets';
import { importMenuSheet as buildImportMenuSheet } from './components/NavigationSheets';
import { sortMenu as buildSortMenu } from './components/AccountMenus';
import { accountMenuSheet as buildAccountMenuSheet } from './components/AccountMenus';
import { reorderSheet as buildReorderSheet } from './components/AccountMenus';
import { categoryAssignmentSheet as buildCategoryAssignmentSheet } from './components/SettingsContent';
import { settingsContent as buildSettingsContent } from './components/SettingsContent';
import { qrCodeDialog as buildQrCodeDialog } from './components/QrDialogs';
import { urlExportWarningDialog as buildUrlExportWarningDialog } from './components/QrDialogs';
import { qrCopyWarningDialog as buildQrCopyWarningDialog } from './components/QrDialogs';
import { iconPickerSheet as buildIconPickerSheet } from './components/IconPicker';
import { iconPackDeleteDialog as buildIconPackDeleteDialog } from './components/IconPicker';
import { guideSheet as buildGuideSheet } from './components/Guide';
import { editorContent as buildEditorContent } from './components/AuthenticatorEditor';
import { uriEditorSheet as buildUriEditorSheet } from './components/AuthenticatorDialogs';
import { passwordDialog as buildPasswordDialog } from './components/AuthenticatorDialogs';
import { restoreDialog as buildRestoreDialog } from './components/AuthenticatorDialogs';
import { deleteDialog as buildDeleteDialog } from './components/AuthenticatorDialogs';
import { migrationDialog as buildMigrationDialog } from './components/AuthenticatorDialogs';
import * as AccountActions from './actions/AccountActions';
import * as BackupActions from './actions/BackupActions';
import * as QrCodeActions from './actions/QrCodeActions';

@Entry
@Component
struct Index {
  @StorageLink('localeRevision') localeRevision: number = 0;
  @State vault: VaultData = emptyVault();
  @State darkMode: boolean = false;
  @State nowSeconds: number = Math.floor(Date.now() / 1000);
  @State searchVisible: boolean = false;
  @State searchText: string = '';
  @State selectedCategoryId: string = '';
  @State showSettings: boolean = false;
  @State showCategoryMenu: boolean = false;
  @State showMainMenu: boolean = false;
  @State showAddMenu: boolean = false;
  @State showSortMenu: boolean = false;
  @State showImportMenu: boolean = false;
  @State showGuide: boolean = false;
  @State accountMenuId: string = '';
  @State reorderId: string = '';
  @State categoryAssignmentId: string = '';
  @State showAdvancedOptions: boolean = false;
  @State showTypeOptions: boolean = false;
  @State settingsPage: string = 'main';
  @State appVersion: string = '';
  @State viewMode: AuthenticatorViewMode = 'default';
  @State sortMode: AuthenticatorSortMode = 'az';
  @State codeGroupSize: number = 3;
  @State showUsernames: boolean = true;
  @State tapToCopy: boolean = true;
  @State lockOrdering: boolean = false;
  @State showEditor: boolean = false;
  @State showUriEditor: boolean = false;
  @State showPasswordDialog: boolean = false;
  @State showRestoreDialog: boolean = false;
  @State showDeleteDialog: boolean = false;
  @State showMigrationDialog: boolean = false;
  @State showIconPicker: boolean = false;
  @State showQrCodeDialog: boolean = false;
  @State showQrCopyWarning: boolean = false;
  @State showUrlExportWarning: boolean = false;
  @State showIconPackDeleteDialog: boolean = false;
  @State isBackupBusy: boolean = false;
  @State isIconPackBusy: boolean = false;
  @State editor: AuthenticatorRecord = createAuthenticator();
  @State editingId: string = '';
  @State uriText: string = '';
  @State categoryName: string = '';
  @State assignmentCategoryName: string = '';
  @State password: string = '';
  @State backupAction: string = '';
  @State pendingBackupUri: string = '';
  @State pendingDeleteId: string = '';
  @State pendingRestoreVault: VaultData = emptyVault();
  @State pendingMigrationAccounts: Array<AuthenticatorRecord> = [];
  @State iconPacks: Array<IconPack> = [];
  @State iconPickerAuthenticatorId: string = '';
  @State selectedIconPackName: string = '';
  @State iconSearchText: string = '';
  @State pendingIconPackDeleteName: string = '';
  @State pendingExternalImportFormat: ExternalImportFormat = 'uri-list';
  @State pendingExternalImportUri: string = '';
  @State busyMessage: string = '';
  @State qrUri: string = '';
  @State digitsText: string = '6';
  @State periodText: string = '30';
  @State counterText: string = '0';

  store: VaultStore | null = null;
  context: common.UIAbilityContext | null = null;
  timerId: number = -1;
  readonly base64Helper: util.Base64Helper = new util.Base64Helper();
  readonly iconSourceCache: Map<string, string> = new Map<string, string>();
  translatedResources: resourceManager.ResourceManager | null = null;
  translatedLanguage: string = '';

  aboutToAppear(): void {
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      this.appVersion = bundleManager.getBundleInfoForSelfSync(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT).versionName;
    } catch (error) {
      console.error(`Unable to read the application version: ${JSON.stringify(error)}`);
      this.appVersion = IndexStateHelpers.tr(this, 'about_version_unavailable');
    }
    this.timerId = setInterval(() => {
      this.nowSeconds = Math.floor(Date.now() / 1000);
    }, 1000);
    IndexStateHelpers.initialize(this);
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
      IndexStateHelpers.animateUiTransition(this, () => this.showUrlExportWarning = false);
    } else if (this.showQrCopyWarning) {
      IndexStateHelpers.animateUiTransition(this, () => this.showQrCopyWarning = false);
    } else if (this.showQrCodeDialog) {
      QrCodeActions.closeQrCode(this);
    } else if (this.showIconPackDeleteDialog) {
      IndexStateHelpers.animateUiTransition(this, () => this.showIconPackDeleteDialog = false);
    } else if (this.showIconPicker) {
      IndexStateHelpers.animateUiTransition(this, () => this.showIconPicker = false);
      this.iconPickerAuthenticatorId = '';
    } else if (this.showMigrationDialog) {
      AccountActions.cancelMigration(this);
    } else if (this.showDeleteDialog) {
      IndexStateHelpers.animateUiTransition(this, () => this.showDeleteDialog = false);
    } else if (this.showRestoreDialog) {
      BackupActions.cancelRestore(this);
    } else if (this.showPasswordDialog) {
      IndexStateHelpers.animateUiTransition(this, () => this.showPasswordDialog = false);
      this.password = '';
    } else if (this.showUriEditor) {
      IndexStateHelpers.animateUiTransition(this, () => this.showUriEditor = false);
      this.uriText = '';
    } else if (this.showEditor) {
      IndexStateHelpers.animateUiTransition(this, () => this.showEditor = false);
    } else if (this.categoryAssignmentId.length > 0) {
      IndexStateHelpers.animateUiTransition(this, () => this.categoryAssignmentId = '');
    } else if (this.reorderId.length > 0) {
      IndexStateHelpers.animateUiTransition(this, () => this.reorderId = '');
    } else if (this.accountMenuId.length > 0) {
      IndexStateHelpers.animateUiTransition(this, () => this.accountMenuId = '');
    } else if (this.showSortMenu) {
      IndexStateHelpers.animateUiTransition(this, () => this.showSortMenu = false);
    } else if (this.showGuide) {
      IndexStateHelpers.animateUiTransition(this, () => this.showGuide = false);
    } else if (this.showImportMenu) {
      IndexStateHelpers.animateUiTransition(this, () => this.showImportMenu = false);
    } else if (this.showAddMenu) {
      IndexStateHelpers.animateUiTransition(this, () => this.showAddMenu = false);
    } else if (this.showMainMenu) {
      IndexStateHelpers.animateUiTransition(this, () => this.showMainMenu = false);
    } else if (this.showCategoryMenu) {
      IndexStateHelpers.animateUiTransition(this, () => this.showCategoryMenu = false);
    } else if (this.showSettings) {
      if (this.settingsPage === 'main') {
        IndexStateHelpers.animateUiTransition(this, () => this.showSettings = false);
      } else {
        IndexStateHelpers.animateUiTransition(this, () => this.settingsPage = 'main');
      }
    } else if (this.searchVisible) {
      IndexStateHelpers.animateUiTransition(this, () => this.searchVisible = false);
      this.searchText = '';
    } else {
      return false;
    }
    return true;
  }

  pageTransition() {
    PageTransitionEnter({ duration: 350, curve: curves.springMotion(0.35, 1, 0) })
      .opacity(0)
    PageTransitionExit({ duration: 350, curve: curves.springMotion(0.35, 1, 0) })
      .opacity(0)
  }

  build() {
    Stack() {
      Column() {
        if (this.showSettings) {
          buildSettingsContent(this);
        } else {
          Column() {
            buildHeader(this);
            buildHomeContent(this);
            buildBottomBar(this);
          }
          .width('100%')
          .height('100%')
          .backgroundColor(IndexStateHelpers.pageColor(this))
          .transition(IndexStateHelpers.fadeTransition(this));
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(IndexStateHelpers.pageColor(this));

      if (this.showCategoryMenu) {
        buildCategoryMenuSheet(this);
      }
      if (this.showMainMenu) {
        buildMainMenuSheet(this);
      }
      if (this.showAddMenu) {
        buildAddMenuSheet(this);
      }
      if (this.showImportMenu) {
        buildImportMenuSheet(this);
      }
      if (this.showGuide) {
        buildGuideSheet(this);
      }
      if (this.showSortMenu) {
        buildSortMenu(this);
      }
      if (this.accountMenuId.length > 0) {
        buildAccountMenuSheet(this);
      }
      if (this.reorderId.length > 0) {
        buildReorderSheet(this);
      }
      if (this.categoryAssignmentId.length > 0) {
        buildCategoryAssignmentSheet(this);
      }
      if (this.showEditor) {
        Column() {
          Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(this, () => this.showEditor = false));
          buildEditorContent(this);
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#99000000')
        .transition(IndexStateHelpers.fadeTransition(this));
      }
      if (this.showUriEditor) {
        buildUriEditorSheet(this);
      }
      if (this.showPasswordDialog) {
        buildPasswordDialog(this);
      }
      if (this.showRestoreDialog) {
        buildRestoreDialog(this);
      }
      if (this.showDeleteDialog) {
        buildDeleteDialog(this);
      }
      if (this.showMigrationDialog) {
        buildMigrationDialog(this);
      }
      if (this.showIconPicker) {
        buildIconPickerSheet(this);
      }
      if (this.showIconPackDeleteDialog) {
        buildIconPackDeleteDialog(this);
      }
      if (this.showQrCodeDialog) {
        buildQrCodeDialog(this);
      }
      if (this.showQrCopyWarning) {
        buildQrCopyWarningDialog(this);
      }
      if (this.showUrlExportWarning) {
        buildUrlExportWarningDialog(this);
      }
      if (this.isBackupBusy || this.isIconPackBusy) {
        Column({ space: 12 }) {
          LoadingProgress()
            .width(40)
            .height(40)
            .color(IndexStateHelpers.primaryColor(this));
          Text(this.busyMessage === 'reading_format' ? IndexStateHelpers.tr(this, this.busyMessage, [IndexStateHelpers.importFormatLabel(this, this.pendingExternalImportFormat)]) : IndexStateHelpers.tr(this, this.busyMessage))
            .fontSize(14)
            .fontColor(IndexStateHelpers.primaryTextColor(this));
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('#66000000')
        .transition(IndexStateHelpers.fadeTransition(this))
        .onClick(() => {});
      }
    }
    .width('100%')
    .height('100%');
  }
}
