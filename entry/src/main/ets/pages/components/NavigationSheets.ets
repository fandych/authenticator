import { AuthenticatorCategory } from '../../model/otp';
import { EXTERNAL_IMPORT_OPTIONS, ExternalImportOption } from '../../model/imports';
import { sheetHandle as buildSheetHandle } from './HomeScreen';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as ImportActions from '../actions/ImportActions';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function categoryMenuSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showCategoryMenu = false));
      Column() {
        buildSheetHandle(page);
        Text(IndexStateHelpers.tr(page, 'ui_083'))
          .width('100%')
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .textAlign(TextAlign.Center)
          .margin({ bottom: 8 });
        Scroll() {
          Column({ space: 4 }) {
            Row() {
              Text(IndexStateHelpers.tr(page, 'ui_001'))
                .fontSize(16)
                .fontColor(page.selectedCategoryId.length === 0 ? IndexStateHelpers.primaryColor(page) : IndexStateHelpers.primaryTextColor(page))
                .layoutWeight(1);
              if (page.selectedCategoryId.length === 0) {
                uiIcon('check.svg', 18, () => IndexStateHelpers.primaryColor(page));
              }
            }
            .width('100%')
            .height(48)
            .padding({ left: 12, right: 12 })
            .backgroundColor(page.selectedCategoryId.length === 0 ? IndexStateHelpers.accentSoftColor(page) : 'transparent')
            .borderRadius(8)
            .onClick(() => {
              page.selectedCategoryId = '';
              IndexStateHelpers.animateUiTransition(page, () => page.showCategoryMenu = false);
            });
            ForEach(page.vault.categories, (category: AuthenticatorCategory) => {
              Row() {
                Text(category.name)
                  .fontSize(16)
                  .fontColor(page.selectedCategoryId === category.id ? IndexStateHelpers.primaryColor(page) : IndexStateHelpers.primaryTextColor(page))
                  .layoutWeight(1);
                if (page.selectedCategoryId === category.id) {
                  uiIcon('check.svg', 18, () => IndexStateHelpers.primaryColor(page));
                }
              }
              .width('100%')
              .height(48)
              .padding({ left: 12, right: 12 })
              .backgroundColor(page.selectedCategoryId === category.id ? IndexStateHelpers.accentSoftColor(page) : 'transparent')
              .borderRadius(8)
              .onClick(() => {
                page.selectedCategoryId = category.id;
                IndexStateHelpers.animateUiTransition(page, () => page.showCategoryMenu = false);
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
      .backgroundColor(IndexStateHelpers.pageColor(page))
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function addMenuSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = false));
      Column() {
        buildSheetHandle(page);
        Text(IndexStateHelpers.tr(page, 'ui_084'))
          .width('100%')
          .fontSize(24)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .textAlign(TextAlign.Center)
          .margin({ bottom: 12 });
        Row({ space: 20 }) {
          Image($rawfile('qr-code.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.primaryColor(page))
            .supportSvg2(true);
          Text(IndexStateHelpers.tr(page, 'ui_085')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = false);
          AuthenticatorActions.scanOtpUri(page);
        });
        Row({ space: 20 }) {
          Image($rawfile('key.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.iconGoldColor(page))
            .supportSvg2(true);
          Text(IndexStateHelpers.tr(page, 'ui_086')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = false);
          AuthenticatorActions.openNewEditor(page);
        });
        Row({ space: 20 }) {
          Image($rawfile('uri.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.iconCyanColor(page))
            .supportSvg2(true);
          Text(IndexStateHelpers.tr(page, 'ui_087')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = false);
          AuthenticatorActions.openUriEditor(page);
        });
        Row({ space: 20 }) {
          Image($rawfile('uri-list.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.iconCyanColor(page))
            .supportSvg2(true);
          Text(IndexStateHelpers.tr(page, 'ui_076')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = false);
          ImportActions.chooseExternalImport(page, 'uri-list');
        });
        Row({ space: 20 }) {
          Image($rawfile('apps.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.iconPurpleColor(page))
            .supportSvg2(true);
          Text(IndexStateHelpers.tr(page, 'ui_088')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = false);
          ImportActions.chooseOtherFile(page);
        });
        Row({ space: 20 }) {
          Image($rawfile('restore.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.iconTealColor(page))
            .supportSvg2(true);
          Text(IndexStateHelpers.tr(page, 'ui_089')).fontSize(18).fontColor(IndexStateHelpers.primaryTextColor(page));
        }
        .width('100%')
        .height(56)
        .onClick(() => {
          IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = false);
          ImportActions.chooseBackupFile(page);
        });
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
export function importMenuSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showImportMenu = false));
      Column() {
        buildSheetHandle(page);
        Text(IndexStateHelpers.tr(page, 'ui_090'))
          .width('100%')
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .textAlign(TextAlign.Center)
          .margin({ bottom: 12 });
        Scroll() {
          Column() {
            Text('Stratum')
              .width('100%')
              .height(48)
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page))
              .onClick(() => {
                IndexStateHelpers.animateUiTransition(page, () => page.showImportMenu = false);
                page.pendingBackupUri = page.pendingExternalImportUri;
                page.backupAction = 'stratumImport';
                page.password = '';
                IndexStateHelpers.animateUiTransition(page, () => page.showPasswordDialog = true);
              });
            ForEach(EXTERNAL_IMPORT_OPTIONS, (option: ExternalImportOption) => {
              Text(IndexStateHelpers.importFormatLabel(page, option.format))
                .width('100%')
                .height(48)
                .fontSize(16)
                .fontColor(IndexStateHelpers.primaryTextColor(page))
                .onClick(() => {
                  IndexStateHelpers.animateUiTransition(page, () => page.showImportMenu = false);
                  ImportActions.startExternalImport(page, page.pendingExternalImportUri, option.format);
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
      .backgroundColor(IndexStateHelpers.pageColor(page))
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }
