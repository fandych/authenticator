import { common, ConfigurationConstant } from '@kit.AbilityKit';
import {
  HdsNavigation,
  HdsNavigationTitleMode,
  HdsTabs,
  HdsTabsController,
  hdsMaterial
} from '@kit.UIDesignKit';
import { resourceManager } from '@kit.LocalizationKit';
import { AuthenticatorRecord, createAuthenticator, emptyVault, VaultData } from '../model/otp';
import { AuthenticatorCardLayout, AuthenticatorCardSize, AuthenticatorSortMode, AuthenticatorViewMode, DEFAULT_CARD_LAYOUT, DEFAULT_CARD_SIZE, ThemeMode, VaultStore } from '../model/store';
import { IconPack } from '../model/iconpack';
import { ExternalImportFormat } from '../model/imports';
import bundleManager from '@ohos.bundle.bundleManager';
import util from '@ohos.util';
import * as IndexStateHelpers from './shared/IndexStateHelpers';
import { titleBarOptions } from './shared/IndexNavigation';
import { searchBar as buildSearchBar } from './components/AuthenticatorDisplay';
import { authenticatorCard as buildAuthenticatorCard } from './components/AuthenticatorCard';
import { homeContent as buildHomeContent } from './components/HomeScreen';
import { authenticatorSwipeActions as buildAuthenticatorSwipeActions } from './components/HomeScreen';
import { addMenuSheet as buildAddMenuSheet } from './components/NavigationSheets';
import { importMenuSheet as buildImportMenuSheet } from './components/NavigationSheets';
import { sortMenu as buildSortMenu } from './components/AccountMenus';
import { reorderSheet as buildReorderSheet } from './components/AccountMenus';
import { categoryAssignmentSheet as buildCategoryAssignmentSheet } from './components/SettingsContent';
import { settingsContent as buildSettingsContent } from './components/SettingsContent';
import { qrCodeDialog as buildQrCodeDialog } from './components/QrDialogs';
import { urlExportWarningDialog as buildUrlExportWarningDialog } from './components/QrDialogs';
import { qrCopyWarningDialog as buildQrCopyWarningDialog } from './components/QrDialogs';
import { iconPickerSheet as buildIconPickerSheet } from './components/IconPicker';
import { iconPackDeleteDialog as buildIconPackDeleteDialog } from './components/IconPicker';
import { guideContent as buildGuideContent } from './components/Guide';
import { editorContent as buildEditorContent } from './components/AuthenticatorEditor';
import { uriEditorSheet as buildUriEditorSheet } from './components/AuthenticatorDialogs';
import { passwordDialog as buildPasswordDialog } from './components/AuthenticatorDialogs';
import { restoreDialog as buildRestoreDialog } from './components/AuthenticatorDialogs';
import { deleteDialog as buildDeleteDialog } from './components/AuthenticatorDialogs';
import { migrationDialog as buildMigrationDialog } from './components/AuthenticatorDialogs';
import * as AccountActions from './actions/AccountActions';
import * as AccountIconActions from './actions/AccountIconActions';
import * as BackupActions from './actions/BackupActions';
import * as QrCodeActions from './actions/QrCodeActions';
import { statusBarDimming, updateStatusBar } from './shared/SystemAppearance';
import { PAGE_TRANSITION_DURATION } from './shared/PageMotion';

@Entry
@Component
struct Index {
  @StorageLink('localeRevision') localeRevision: number = 0;
  @StorageLink('effectiveColorMode') @Watch('onColorModeChange') effectiveColorMode: number = -1;
  @State vault: VaultData = emptyVault();
  @State @Watch('onStatusBarChange') darkMode: boolean = false;
  @State themeMode: ThemeMode = 'system';
  @State nowSeconds: number = Math.floor(Date.now() / 1000);
  @State searchText: string = '';
  @State selectedCategoryId: string = '';
  @State selectedTabIndex: number = 0;
  @State @Watch('onStatusBarChange') showAddMenu: boolean = false;
  @State showSortMenu: boolean = false;
  @State @Watch('onStatusBarChange') showImportMenu: boolean = false;
  @State showGuide: boolean = false;
  @State guideExpandedQuestion: string = '';
  @State homeScrollOffset: number = 0;
  @State @Watch('onStatusBarChange') reorderId: string = '';
  @State @Watch('onStatusBarChange') categoryAssignmentId: string = '';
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
  @State cardSize: AuthenticatorCardSize = DEFAULT_CARD_SIZE;
  @State cardLayout: AuthenticatorCardLayout = DEFAULT_CARD_LAYOUT;
  @State @Watch('onStatusBarChange') showEditor: boolean = false;
  @State @Watch('onStatusBarChange') showUriEditor: boolean = false;
  @State @Watch('onStatusBarChange') showPasswordDialog: boolean = false;
  @State @Watch('onStatusBarChange') showRestoreDialog: boolean = false;
  @State @Watch('onStatusBarChange') showDeleteDialog: boolean = false;
  @State @Watch('onStatusBarChange') showMigrationDialog: boolean = false;
  @State @Watch('onStatusBarChange') showIconPicker: boolean = false;
  @State @Watch('onStatusBarChange') showQrCodeDialog: boolean = false;
  @State @Watch('onStatusBarChange') showQrCopyWarning: boolean = false;
  @State @Watch('onStatusBarChange') showUrlExportWarning: boolean = false;
  @State @Watch('onStatusBarChange') showIconPackDeleteDialog: boolean = false;
  @State @Watch('onStatusBarChange') isBackupBusy: boolean = false;
  @State @Watch('onStatusBarChange') isIconPackBusy: boolean = false;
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
  @State iconPickerVisibleCount: number = 0;
  @State isIconPickerLoading: boolean = false;
  @State iconPickerLoadToken: number = 0;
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
  readonly tabsController: HdsTabsController = new HdsTabsController();
  readonly homeScroller: ListScroller = new ListScroller();
  readonly base64Helper: util.Base64Helper = new util.Base64Helper();
  readonly iconSourceCache: Map<string, string> = new Map<string, string>();
  translatedResources: resourceManager.ResourceManager | null = null;
  translatedLanguage: string = '';

  @Builder
  authenticatorListItem(item: AuthenticatorRecord) {
    ForEach([`${this.cardSize}:${this.cardLayout}`], (style: string) => {
      buildAuthenticatorCard(this, item);
    }, (style: string) => style);
  }

  @Builder
  authenticatorSwipeActions(item: AuthenticatorRecord) {
    buildAuthenticatorSwipeActions(this, item);
  }

  aboutToAppear(): void {
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      IndexStateHelpers.refreshSystemTheme(this);
    } catch (error) {
      console.error(`Unable to read system theme: ${JSON.stringify(error)}`);
    }
    this.onStatusBarChange();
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

  onColorModeChange(): void {
    if (this.themeMode === 'system' &&
      (this.effectiveColorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK ||
        this.effectiveColorMode === ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT)) {
      this.darkMode = this.effectiveColorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    }
  }

  onStatusBarChange(): void {
    const underlyingLayers = this.showEditor ? 0 : Number(this.showAddMenu) + Number(this.showImportMenu) +
      Number(this.reorderId.length > 0) + Number(this.categoryAssignmentId.length > 0);
    const standardLayers = underlyingLayers +
      Number(this.showIconPicker) + Number(this.showQrCodeDialog) +
      Number(this.isBackupBusy || this.isIconPackBusy);
    const strongLayers = Number(this.showUriEditor) +
      Number(this.showPasswordDialog) + Number(this.showRestoreDialog) + Number(this.showDeleteDialog) +
      Number(this.showMigrationDialog) + Number(this.showIconPackDeleteDialog) +
      Number(this.showQrCopyWarning) + Number(this.showUrlExportWarning);
    updateStatusBar(this.darkMode, false, statusBarDimming(standardLayers, strongLayers));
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
      AccountIconActions.closeIconPicker(this);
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
      IndexStateHelpers.animatePageTransition(this, () => this.showEditor = false);
    } else if (this.categoryAssignmentId.length > 0) {
      IndexStateHelpers.animateUiTransition(this, () => this.categoryAssignmentId = '');
    } else if (this.reorderId.length > 0) {
      IndexStateHelpers.animateUiTransition(this, () => this.reorderId = '');
    } else if (this.showSortMenu) {
      IndexStateHelpers.animateUiTransition(this, () => this.showSortMenu = false);
    } else if (this.showGuide) {
      IndexStateHelpers.animatePageTransition(this, () => this.showGuide = false);
    } else if (this.showImportMenu) {
      IndexStateHelpers.animateUiTransition(this, () => this.showImportMenu = false);
    } else if (this.showAddMenu) {
      IndexStateHelpers.animateUiTransition(this, () => this.showAddMenu = false);
    } else if (this.selectedTabIndex === 1 && this.settingsPage !== 'main') {
      IndexStateHelpers.animatePageTransition(this, () => this.settingsPage = 'main');
    } else if (this.selectedTabIndex === 1) {
      this.tabsController.changeIndex(0);
    } else if (this.searchText.length > 0) {
      this.searchText = '';
    } else {
      return false;
    }
    return true;
  }

  pageTransition() {
    PageTransitionEnter({ duration: PAGE_TRANSITION_DURATION, curve: Curve.Linear })
      .opacity(0)
    PageTransitionExit({ duration: PAGE_TRANSITION_DURATION, curve: Curve.Linear })
      .opacity(0)
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      HdsNavigation() {
        Stack() {
          HdsTabs({ controller: this.tabsController }) {
            TabContent() {
              Column() {
                Blank().height(48);
                if (this.vault.authenticators.length > 0) {
                  buildSearchBar(this);
                }
                buildHomeContent(this);
              }
              .width('100%')
              .height('100%')
              .backgroundColor(IndexStateHelpers.pageColor(this));
            }
            .tabBar(BottomTabBarStyle.of($rawfile('home.svg'), IndexStateHelpers.tr(this, 'home_tab'))
              .iconStyle({
                selectedColor: IndexStateHelpers.primaryColor(this),
                unselectedColor: IndexStateHelpers.secondaryTextColor(this)
              }));
            TabContent() {
              if (this.settingsPage === 'main') {
                buildSettingsContent(this);
              }
            }
            .tabBar(BottomTabBarStyle.of($rawfile('mdi-cog-outline.svg'), IndexStateHelpers.tr(this, 'ui_082'))
              .iconStyle({
                selectedColor: IndexStateHelpers.primaryColor(this),
                unselectedColor: IndexStateHelpers.secondaryTextColor(this)
              }));
          }
          .barOverlap(true)
          .animationDuration(PAGE_TRANSITION_DURATION)
          .vertical(false)
          .barPosition(BarPosition.End)
          .barFloatingStyle({
            barWidth: { smallWidth: 180, mediumWidth: 200, largeWidth: 220 },
            barBottomMargin: 20,
            systemMaterialEffect: {
              materialType: hdsMaterial.MaterialType.IMMERSIVE,
              materialLevel: hdsMaterial.MaterialLevel.GENTLE
            }
          })
          .onChange((index: number) => {
            if (index !== this.selectedTabIndex) {
              this.showGuide = false;
            }
            this.selectedTabIndex = index;
          })
          .visibility(IndexStateHelpers.showBottomTabs(this.selectedTabIndex, this.settingsPage, this.showGuide) ?
            Visibility.Visible : Visibility.Hidden);
          if (this.showGuide) {
            Column() {
              Blank().height(48);
              buildGuideContent(this);
            }
            .width('100%')
            .height('100%')
            .backgroundColor(IndexStateHelpers.pageColor(this));
          } else if (this.selectedTabIndex === 1 && this.settingsPage !== 'main') {
            buildSettingsContent(this);
          }
        }
        .width('100%')
        .height('100%');
      }
      .mode(NavigationMode.Stack)
      .bindToScrollable(this.selectedTabIndex === 0 && !this.showGuide ? [this.homeScroller] : [])
      .clip(false)
      .titleBar(titleBarOptions(this))
      .titleMode(HdsNavigationTitleMode.MINI)
      .hideBackButton(!this.showGuide && (this.selectedTabIndex === 0 || this.settingsPage === 'main'))
      .width('100%')
      .height('100%')
      .backgroundColor(IndexStateHelpers.pageColor(this));
      if (this.showAddMenu) {
        buildAddMenuSheet(this);
      }
      if (this.showImportMenu) {
        buildImportMenuSheet(this);
      }
      if (this.showSortMenu) {
        buildSortMenu(this);
      }
      if (this.reorderId.length > 0) {
        buildReorderSheet(this);
      }
      if (this.categoryAssignmentId.length > 0) {
        buildCategoryAssignmentSheet(this);
      }
      if (this.showEditor) {
        Column() {
          Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animatePageTransition(this, () => this.showEditor = false));
          buildEditorContent(this);
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#99000000')
        .transition(IndexStateHelpers.pageFadeTransition());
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
    .height('100%')
    .backgroundColor(IndexStateHelpers.pageColor(this));
  }
}
