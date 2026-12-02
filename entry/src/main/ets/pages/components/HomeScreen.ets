import { AuthenticatorRecord } from '../../model/otp';
import { authenticatorCard as buildAuthenticatorCard } from './AuthenticatorCard';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as ImportActions from '../actions/ImportActions';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function homeContent(page: IndexPageContext) {
    Column() {
      if (IndexStateHelpers.visibleAuthenticators(page).length === 0) {
        Column({ space: 12 }) {
          uiIcon('mdi-shield-account-outline.svg', 48, () => IndexStateHelpers.primaryColor(page));
          Text(page.vault.authenticators.length === 0 ? IndexStateHelpers.tr(page, 'ui_071') : IndexStateHelpers.tr(page, 'ui_072'))
            .fontSize(24)
            .fontWeight(FontWeight.Regular)
            .fontColor(IndexStateHelpers.primaryTextColor(page));
          Text(page.vault.authenticators.length === 0
            ? IndexStateHelpers.tr(page, 'ui_073')
            : IndexStateHelpers.tr(page, 'ui_074'))
            .fontSize(14)
            .fontColor(IndexStateHelpers.secondaryTextColor(page))
            .textAlign(TextAlign.Center);
          if (page.vault.authenticators.length === 0) {
            Button(IndexStateHelpers.tr(page, 'ui_075'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.primaryColor(page))
              .backgroundColor('transparent')
                .onClick(() => AuthenticatorActions.openGuide(page));
            Button(IndexStateHelpers.tr(page, 'ui_076'))
              .height(44)
              .fontSize(14)
              .fontColor(IndexStateHelpers.primaryColor(page))
              .backgroundColor('transparent')
              .border({ width: 1, color: IndexStateHelpers.primaryColor(page), radius: 8 })
              .onClick(() => ImportActions.chooseExternalImport(page, 'uri-list'));
            Button(IndexStateHelpers.tr(page, 'ui_077'))
              .height(44)
              .fontSize(14)
              .fontColor(IndexStateHelpers.primaryColor(page))
              .backgroundColor('transparent')
              .border({ width: 1, color: IndexStateHelpers.primaryColor(page), radius: 8 })
              .onClick(() => ImportActions.chooseBackupFile(page));
          }
        }
        .layoutWeight(1)
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ left: 32, right: 32, top: 20, bottom: 24 });
      } else if (page.viewMode === 'tile') {
        Grid() {
          ForEach(IndexStateHelpers.visibleAuthenticators(page), (item: AuthenticatorRecord) => {
            GridItem() {
              buildAuthenticatorCard(page, item);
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
          Column({ space: page.viewMode === 'compact' ? 4 : 8 }) {
            ForEach(IndexStateHelpers.visibleAuthenticators(page), (item: AuthenticatorRecord) => {
              buildAuthenticatorCard(page, item);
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
export function bottomBar(page: IndexPageContext) {
    Row() {
      Button() {
        Column() {
          Image($rawfile('filter.svg'))
            .width(26)
            .height(26)
            .fillColor(page.selectedCategoryId.length === 0 ? IndexStateHelpers.primaryColor(page) : IndexStateHelpers.primaryTextColor(page))
            .supportSvg2(true);
        }
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center);
      }
        .layoutWeight(1)
        .height(64)
        .padding(0)
        .backgroundColor('transparent')
        .accessibilityText(IndexStateHelpers.tr(page, 'category_accessibility'))
        .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showCategoryMenu = true));
      Button() {
        uiIcon('mdi-plus.svg', 32, () => page.darkMode ? '#111418' : '#FFFFFF');
      }
        .width(56)
        .height(56)
        .padding(0)
        .backgroundColor(IndexStateHelpers.primaryColor(page))
        .borderRadius(16)
        .accessibilityText(IndexStateHelpers.tr(page, 'ui_078'))
        .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = true))
        .layoutWeight(1);
      Button() {
        Column() {
          Image($rawfile('menu.svg'))
            .width(26)
            .height(26)
            .fillColor(IndexStateHelpers.iconPurpleColor(page))
            .supportSvg2(true);
        }
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center);
      }
        .layoutWeight(1)
        .height(64)
        .padding(0)
        .backgroundColor('transparent')
        .accessibilityText(IndexStateHelpers.tr(page, 'menu_accessibility'))
        .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showMainMenu = true));
    }
    .width('100%')
    .height(84)
    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
    .backgroundColor(IndexStateHelpers.surfaceColor(page));
  }

@Builder
export function sheetHandle(page: IndexPageContext) {
    Row()
      .width(32)
      .height(4)
      .backgroundColor(page.darkMode ? '#737A82' : '#444B50')
      .borderRadius(2)
      .margin({ top: 10, bottom: 18 });
  }

@Builder
export function mainMenuSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showMainMenu = false));
      Column({ space: 4 }) {
        sheetHandle(page);
        Text(IndexStateHelpers.tr(page, 'ui_079'))
          .width('100%')
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .textAlign(TextAlign.Center)
          .margin({ bottom: 8 });
        Row({ space: 20 }) {
          uiIcon('mdi-backup-restore.svg', 24, () => IndexStateHelpers.iconTealColor(page));
          Text(IndexStateHelpers.tr(page, 'ui_080')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
        }
        .width('100%')
        .height(52)
        .onClick(() => {
          IndexStateHelpers.animateUiTransition(page, () => {
            page.showMainMenu = false;
            page.showSettings = true;
            page.settingsPage = 'backup';
          });
        });
        Row({ space: 20 }) {
          uiIcon('mdi-folder-outline.svg', 24, () => IndexStateHelpers.iconGoldColor(page));
          Text(IndexStateHelpers.tr(page, 'ui_081')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
        }
        .width('100%')
        .height(52)
        .onClick(() => {
          IndexStateHelpers.animateUiTransition(page, () => {
            page.showMainMenu = false;
            page.showSettings = true;
            page.settingsPage = 'categories';
          });
        });
        Row({ space: 20 }) {
          uiIcon('mdi-cog-outline.svg', 24, () => IndexStateHelpers.iconCyanColor(page));
          Text(IndexStateHelpers.tr(page, 'ui_082')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
        }
        .width('100%')
        .height(52)
        .onClick(() => {
          IndexStateHelpers.animateUiTransition(page, () => {
            page.showMainMenu = false;
            page.showSettings = true;
            page.settingsPage = 'main';
          });
        });
        Row({ space: 20 }) {
          Image($rawfile('guide.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.primaryColor(page))
            .supportSvg2(true);
          Text(IndexStateHelpers.tr(page, 'ui_075')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
        }
        .width('100%')
        .height(52)
        .onClick(() => {
          IndexStateHelpers.animateUiTransition(page, () => page.showMainMenu = false);
          AuthenticatorActions.openGuide(page);
        });
      }
      .width('100%')
      .height('56%')
      .padding({ left: 20, right: 20, bottom: 12 })
      .backgroundColor(IndexStateHelpers.pageColor(page))
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }
