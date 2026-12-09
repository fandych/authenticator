import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as AuthenticatorPresentation from './AuthenticatorDisplay';
import * as IconPackActions from '../actions/IconPackActions';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function settingsSectionTitle(page: IndexPageContext, title: string) {
  Text(title)
    .width('100%')
    .fontSize(13)
    .fontWeight(FontWeight.Medium)
    .fontColor(IndexStateHelpers.secondaryTextColor(page))
    .padding({ left: 20, right: 20, top: 4, bottom: 2 });
}

@Builder
export function settingsDivider(page: IndexPageContext) {
  Blank()
    .width('92%')
    .height(1)
    .align(Alignment.Center)
    .backgroundColor(page.darkMode ? '#343A40' : '#ECEFF2');
}

@Builder
function settingsNavigationRow(page: IndexPageContext, title: string, icon: string, action: () => void) {
  Row({ space: 14 }) {
    uiIcon(icon, 22, () => IndexStateHelpers.primaryColor(page));
    Text(title)
      .fontSize(16)
      .fontColor(IndexStateHelpers.primaryTextColor(page))
      .layoutWeight(1);
    uiIcon('mdi-chevron-right.svg', 20, () => IndexStateHelpers.secondaryTextColor(page));
  }
  .width('100%')
  .alignItems(VerticalAlign.Center)
  .padding({ left: 18, right: 16, top: 16, bottom: 16 })
  .onClick(action);
}

@Builder
export function generalSettingsContent(page: IndexPageContext) {
  Scroll() {
    Column({ space: 16 }) {
      Column({ space: 8 }) {
        settingsSectionTitle(page, IndexStateHelpers.tr(page, 'ui_104'));
        Column({ space: 0 }) {
          Row() {
            Text(IndexStateHelpers.tr(page, 'ui_105'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page))
              .layoutWeight(1);
            Toggle({ type: ToggleType.Switch, isOn: page.tapToCopy })
              .selectedColor(IndexStateHelpers.primaryColor(page))
              .onChange((value: boolean) => IndexStateHelpers.saveAppPreferences(page, page.viewMode, page.sortMode,
                page.codeGroupSize, page.showUsernames, value));
          }
          .width('100%')
          .constraintSize({ minHeight: 54 })
          .padding({ left: 20, right: 20, top: 4, bottom: 4 });
          settingsDivider(page);
          Row() {
            Text(IndexStateHelpers.tr(page, 'ui_107'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page))
              .layoutWeight(1);
            Toggle({ type: ToggleType.Switch, isOn: page.showUsernames })
              .selectedColor(IndexStateHelpers.primaryColor(page))
              .onChange((value: boolean) => IndexStateHelpers.saveAppPreferences(page, page.viewMode, page.sortMode,
                page.codeGroupSize, value, page.tapToCopy));
          }
          .width('100%')
          .constraintSize({ minHeight: 54 })
          .padding({ left: 20, right: 20, top: 4, bottom: 4 });
        }
        .width('100%')
        .backgroundColor(IndexStateHelpers.surfaceColor(page))
        .borderRadius(16);
      }

      Column({ space: 8 }) {
        settingsSectionTitle(page, IndexStateHelpers.tr(page, 'ui_112'));
        Column() {
          Row() {
            Text(IndexStateHelpers.tr(page, 'ui_110'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page))
              .layoutWeight(1);
            Text(IndexStateHelpers.tr(page, page.themeMode === 'system' ? 'theme_system' :
              page.themeMode === 'light' ? 'theme_light' : 'theme_dark'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
            uiIcon('mdi-chevron-right.svg', 20, () => IndexStateHelpers.secondaryTextColor(page));
          }
          .width('100%')
          .constraintSize({ minHeight: 54 })
          .padding({ left: 20, right: 16, top: 4, bottom: 4 })
          .onClick(() => IndexStateHelpers.animatePageTransition(page, () => page.settingsPage = 'theme'));
          settingsDivider(page);
          Row() {
            Text(IndexStateHelpers.tr(page, 'card_style'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page))
              .layoutWeight(1);
            uiIcon('mdi-chevron-right.svg', 20, () => IndexStateHelpers.secondaryTextColor(page));
          }
          .width('100%')
          .constraintSize({ minHeight: 54 })
          .padding({ left: 20, right: 16, top: 4, bottom: 4 })
          .onClick(() => IndexStateHelpers.animatePageTransition(page, () => page.settingsPage = 'card-style'));
          settingsDivider(page);
          Row() {
            Text(IndexStateHelpers.tr(page, 'ui_115'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page))
              .layoutWeight(1);
            Text(AuthenticatorPresentation.codeGroupLabel(page))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
            uiIcon('mdi-chevron-right.svg', 20, () => IndexStateHelpers.secondaryTextColor(page));
          }
          .width('100%')
          .constraintSize({ minHeight: 54 })
          .padding({ left: 20, right: 16, top: 4, bottom: 4 })
          .onClick(() => IndexStateHelpers.animatePageTransition(page, () => page.settingsPage = 'code-group'));
        }
        .width('100%')
        .backgroundColor(IndexStateHelpers.surfaceColor(page))
        .borderRadius(16);
      }

      Column({ space: 8 }) {
        settingsSectionTitle(page, IndexStateHelpers.tr(page, 'settings_data_title'));
        Column() {
          settingsNavigationRow(page, IndexStateHelpers.tr(page, 'ui_081'),
            'mdi-folder-outline.svg', () => IndexStateHelpers.animatePageTransition(page, () => page.settingsPage = 'categories'));
          settingsDivider(page);
          settingsNavigationRow(page, IndexStateHelpers.tr(page, 'ui_117'),
            'mdi-backup-restore.svg', () => IndexStateHelpers.animatePageTransition(page, () => page.settingsPage = 'backup'));
        }
        .width('100%')
        .backgroundColor(IndexStateHelpers.surfaceColor(page))
        .borderRadius(16);
      }

      Column({ space: 8 }) {
        settingsSectionTitle(page, IndexStateHelpers.tr(page, 'ui_121'));
        Column() {
          settingsNavigationRow(page, IndexStateHelpers.tr(page, 'ui_075'),
            'guide.svg', () => AuthenticatorActions.openGuide(page));
          settingsDivider(page);
          settingsNavigationRow(page, IndexStateHelpers.tr(page, 'ui_122'),
            'mdi-shield-account-outline.svg', () => IconPackActions.openPrivacyPolicy(page));
          settingsDivider(page);
          settingsNavigationRow(page, IndexStateHelpers.tr(page, 'about_title'),
            'mdi-cog-outline.svg', () => IndexStateHelpers.animatePageTransition(page, () => page.settingsPage = 'about'));
        }
        .width('100%')
        .backgroundColor(IndexStateHelpers.surfaceColor(page))
        .borderRadius(16);
      }

    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: IndexStateHelpers.BOTTOM_BAR_CONTENT_OFFSET });
  }
  .layoutWeight(1)
  .scrollBar(BarState.Auto)
  .edgeEffect(EdgeEffect.Spring)
  .transition(IndexStateHelpers.pageFadeTransition());
}
