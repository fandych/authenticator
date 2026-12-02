import { AuthenticatorViewMode } from '../../model/store';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as AuthenticatorPresentation from './AuthenticatorDisplay';
import * as IconPackActions from '../actions/IconPackActions';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function generalSettingsContent(page: IndexPageContext) {
    Scroll() {
      Column({ space: 0 }) {
        Text(IndexStateHelpers.tr(page, 'ui_104'))
          .width('100%')
          .fontSize(16)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .padding({ left: 16, top: 12, bottom: 8 });
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'ui_105'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text(IndexStateHelpers.tr(page, 'ui_106'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          Toggle({ type: ToggleType.Switch, isOn: page.tapToCopy })
            .selectedColor(IndexStateHelpers.primaryColor(page))
            .onChange((value: boolean) => IndexStateHelpers.saveAppPreferences(page, page.viewMode, page.sortMode,
              page.codeGroupSize, page.showUsernames, value));
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'ui_107'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text(IndexStateHelpers.tr(page, 'ui_108'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          Toggle({ type: ToggleType.Switch, isOn: page.showUsernames })
            .selectedColor(IndexStateHelpers.primaryColor(page))
            .onChange((value: boolean) => IndexStateHelpers.saveAppPreferences(page, page.viewMode, page.sortMode,
              page.codeGroupSize, value, page.tapToCopy));
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Text(IndexStateHelpers.tr(page, 'ui_109'))
          .width('100%')
          .fontSize(16)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .padding({ left: 16, top: 12, bottom: 8 });
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'ui_110'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text(IndexStateHelpers.tr(page, 'ui_111'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          Toggle({ type: ToggleType.Switch, isOn: page.darkMode })
            .selectedColor(IndexStateHelpers.primaryColor(page))
            .onChange(() => AuthenticatorActions.toggleTheme(page));
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Text(IndexStateHelpers.tr(page, 'ui_112'))
          .width('100%')
          .fontSize(16)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .padding({ left: 16, top: 12, bottom: 8 });
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'ui_113'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text(IndexStateHelpers.tr(page, 'ui_114'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          Button(AuthenticatorPresentation.viewModeLabel(page))
            .fontSize(14)
            .backgroundColor('transparent')
            .fontColor(IndexStateHelpers.primaryColor(page))
            .onClick(() => {
              const next: AuthenticatorViewMode = page.viewMode === 'default' ? 'compact' :
                page.viewMode === 'compact' ? 'tile' : 'default';
              IndexStateHelpers.saveAppPreferences(page, next);
            });
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'ui_115'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text(IndexStateHelpers.tr(page, 'ui_116'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          Button(AuthenticatorPresentation.codeGroupLabel(page))
            .fontSize(14)
            .backgroundColor('transparent')
            .fontColor(IndexStateHelpers.primaryColor(page))
            .onClick(() => IndexStateHelpers.saveAppPreferences(page, page.viewMode, page.sortMode, AuthenticatorPresentation.nextCodeGroupSize(page)));
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'ui_117'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text(IndexStateHelpers.tr(page, 'ui_118'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          uiIcon('mdi-chevron-right.svg', 24, () => IndexStateHelpers.secondaryTextColor(page));
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.settingsPage = 'backup'));
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'ui_081'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text(IndexStateHelpers.tr(page, 'ui_119'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          uiIcon('mdi-chevron-right.svg', 24, () => IndexStateHelpers.secondaryTextColor(page));
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.settingsPage = 'categories'));
        Text(IndexStateHelpers.tr(page, 'ui_121'))
          .width('100%')
          .fontSize(16)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .padding({ left: 16, top: 12, bottom: 8 });
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'about_title'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text(IndexStateHelpers.tr(page, 'about_settings_summary'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          uiIcon('mdi-chevron-right.svg', 24, () => IndexStateHelpers.secondaryTextColor(page));
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.settingsPage = 'about'));
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'ui_122'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text(IndexStateHelpers.tr(page, 'ui_123'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          uiIcon('mdi-chevron-right.svg', 24, () => IndexStateHelpers.secondaryTextColor(page));
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .onClick(() => IconPackActions.openPrivacyPolicy(page));
        Text(IndexStateHelpers.tr(page, 'ui_124'))
          .fontSize(12)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .padding({ left: 20, right: 20, top: 12, bottom: 20 });
      }
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto)
    .transition(IndexStateHelpers.fadeTransition(page));
  }
