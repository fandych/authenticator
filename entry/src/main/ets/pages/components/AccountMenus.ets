import { AuthenticatorRecord } from '../../model/otp';
import { sheetHandle as buildSheetHandle } from './HomeScreen';
import { uiIcon } from './UiIcon';
import { SortOption } from '../shared/IndexTypes';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as AuthenticatorPresentation from './AuthenticatorDisplay';
import * as AccountActions from '../actions/AccountActions';
import * as AccountIconActions from '../actions/AccountIconActions';
import * as QrCodeActions from '../actions/QrCodeActions';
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
        }
        .width(226)
        .padding({ top: 4, bottom: 4 })
        .backgroundColor(page.darkMode ? '#292D32' : '#E9EFF7')
        .borderRadius(4)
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
export function accountMenuSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = ''));
      Column() {
        buildSheetHandle(page);
        Text(IndexStateHelpers.tr(page, 'ui_093'))
          .width('100%')
          .fontSize(24)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .textAlign(TextAlign.Center)
          .margin({ bottom: 12 });
        ForEach(page.vault.authenticators.filter((item: AuthenticatorRecord) => item.id === page.accountMenuId),
          (item: AuthenticatorRecord) => {
            Row({ space: 20 }) {
              uiIcon('mdi-pencil-outline.svg', 24, () => IndexStateHelpers.primaryColor(page));
              Text(IndexStateHelpers.tr(page, 'ui_094')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = '');
              AuthenticatorActions.openEditEditor(page, item);
            });
            Row({ space: 20 }) {
              uiIcon('mdi-image-outline.svg', 24, () => IndexStateHelpers.iconPurpleColor(page));
              Text(IndexStateHelpers.tr(page, 'ui_095')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = '');
              AccountIconActions.openIconPicker(page, item);
            });
            Row({ space: 20 }) {
              uiIcon('mdi-folder-outline.svg', 24, () => IndexStateHelpers.iconGoldColor(page));
              Text(IndexStateHelpers.tr(page, 'ui_096')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              page.assignmentCategoryName = '';
              IndexStateHelpers.animateUiTransition(page, () => page.categoryAssignmentId = item.id);
              IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = '');
            });
            Row({ space: 20 }) {
              uiIcon('qr-code.svg', 24, () => IndexStateHelpers.iconCyanColor(page));
              Text(IndexStateHelpers.tr(page, 'ui_097')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
            }
            .width('100%')
            .height(56)
            .onClick(() => {
              IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = '');
              QrCodeActions.openQrCode(page, item);
            });
            if (page.sortMode === 'custom') {
              Row({ space: 20 }) {
                uiIcon('mdi-swap-vertical.svg', 24, () => IndexStateHelpers.iconTealColor(page));
                Text(IndexStateHelpers.tr(page, 'ui_098')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
              }
              .width('100%')
              .height(56)
              .onClick(() => {
                IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = '');
                if (page.lockOrdering) {
                  IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_006'));
                } else {
                  IndexStateHelpers.animateUiTransition(page, () => page.reorderId = item.id);
                }
              });
            }
            Row({ space: 20 }) {
              uiIcon('mdi-delete-outline.svg', 24, () => IndexStateHelpers.iconRoseColor(page));
              Text(IndexStateHelpers.tr(page, 'ui_099')).fontSize(18).fontColor('#BA1A1A');
            }
            .width('100%')
            .height(56)
            .onClick(() => AccountActions.requestDelete(page, item));
          }, (item: AuthenticatorRecord) => item.id);
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 16 })
      .backgroundColor(IndexStateHelpers.pageColor(page))
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function reorderSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.reorderId = ''));
      Column() {
        buildSheetHandle(page);
        Text(IndexStateHelpers.tr(page, 'ui_098'))
          .width('100%')
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .textAlign(TextAlign.Center)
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
      .backgroundColor(IndexStateHelpers.pageColor(page))
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }
