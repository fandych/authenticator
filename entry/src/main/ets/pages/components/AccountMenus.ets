import { AuthenticatorRecord } from '../../model/otp';
import { sheetHandle as buildSheetHandle } from './HomeScreen';
import { uiIcon } from './UiIcon';
import { SortOption } from '../shared/IndexTypes';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as AuthenticatorPresentation from './AuthenticatorDisplay';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function sortMenu(page: IndexPageContext) {
    Column() {
      Row() {
        Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showSortMenu = false));
        Column({ space: 0 }) {
          ForEach(AuthenticatorPresentation.sortOptions(page), (option: SortOption) => {
            Row() {
              Text(option.label)
                .fontSize(16)
                .fontColor(IndexStateHelpers.primaryTextColor(page))
                .layoutWeight(1);
              Text(page.sortMode === option.mode ? '◉' : '○')
                .fontSize(20)
                .fontColor(page.sortMode === option.mode ? IndexStateHelpers.primaryColor(page) : IndexStateHelpers.secondaryTextColor(page));
            }
            .width(226)
            .height(48)
            .padding({ left: 16, right: 16 })
            .onClick(() => {
              IndexStateHelpers.animateUiTransition(page, () => page.showSortMenu = false);
              IndexStateHelpers.saveAppPreferences(page, page.viewMode, option.mode);
            });
          }, (option: SortOption) => option.mode);
          Row().width('100%').height(1).backgroundColor(page.darkMode ? '#454A50' : '#DDE3EA');
          Row() {
            Text(page.lockOrdering ? IndexStateHelpers.tr(page, 'ui_091') : IndexStateHelpers.tr(page, 'ui_092'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page))
              .layoutWeight(1);
            if (page.lockOrdering) {
              uiIcon('check.svg', 20, () => IndexStateHelpers.primaryColor(page));
            }
          }
          .width('100%')
          .height(48)
          .padding({ left: 16, right: 16 })
          .onClick(() => {
            IndexStateHelpers.animateUiTransition(page, () => page.showSortMenu = false);
            IndexStateHelpers.saveAppPreferences(page, page.viewMode, page.sortMode, page.codeGroupSize,
              page.showUsernames, page.tapToCopy, !page.lockOrdering);
          });
          Button(IndexStateHelpers.tr(page, 'ui_142'))
            .width('100%')
            .height(40)
            .backgroundColor('transparent')
            .fontColor(IndexStateHelpers.primaryColor(page))
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showSortMenu = false));
        }
        .width(226)
        .padding({ top: 4, bottom: 4 })
        .backgroundColor(IndexStateHelpers.surfaceColor(page))
        .borderRadius(16)
        .shadow({ radius: 10, color: '#33000000', offsetX: 0, offsetY: 3 });
      }
      .width('100%')
      .padding({ top: 10, right: 4 });
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showSortMenu = false));
    }
    .width('100%')
    .height('100%')
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function reorderSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.reorderId = ''));
      Column() {
        buildSheetHandle(page);
        Row() {
          Blank().width(40);
          Text(IndexStateHelpers.tr(page, 'ui_098'))
            .layoutWeight(1)
            .fontSize(22)
            .fontWeight(FontWeight.Medium)
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .textAlign(TextAlign.Center);
          Button() {
            uiIcon('mdi-close.svg', 24, () => IndexStateHelpers.secondaryTextColor(page));
          }
            .width(40)
            .height(40)
            .padding(0)
            .backgroundColor('transparent')
            .accessibilityText(IndexStateHelpers.tr(page, 'ui_142'))
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.reorderId = ''));
        }
        .width('100%')
        .margin({ bottom: 12 });
        ForEach(page.vault.authenticators.filter((item: AuthenticatorRecord) => item.id === page.reorderId),
          (item: AuthenticatorRecord) => {
            Row({ space: 20 }) {
              uiIcon('mdi-arrow-up.svg', 24, () => IndexStateHelpers.iconTealColor(page));
              Text(IndexStateHelpers.tr(page, 'ui_100')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              IndexStateHelpers.animateUiTransition(page, () => page.reorderId = '');
              AuthenticatorActions.moveAuthenticator(page, item, -1);
            });
            Row({ space: 20 }) {
              uiIcon('mdi-arrow-down.svg', 24, () => IndexStateHelpers.iconTealColor(page));
              Text(IndexStateHelpers.tr(page, 'ui_101')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              IndexStateHelpers.animateUiTransition(page, () => page.reorderId = '');
              AuthenticatorActions.moveAuthenticator(page, item, 1);
            });
          }, (item: AuthenticatorRecord) => item.id);
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 16 })
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }
