import { EXTERNAL_IMPORT_OPTIONS, ExternalImportOption } from '../../model/imports';
import { sheetHandle as buildSheetHandle } from './HomeScreen';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as ImportActions from '../actions/ImportActions';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function addMenuSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = false));
      Column() {
        buildSheetHandle(page);
        Row() {
          Blank().width(40);
          Text(IndexStateHelpers.tr(page, 'ui_084'))
            .layoutWeight(1)
            .fontSize(24)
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
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = false));
        }
        .width('100%')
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
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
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
        Row() {
          Blank().width(40);
          Text(IndexStateHelpers.tr(page, 'ui_090'))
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
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showImportMenu = false));
        }
        .width('100%')
        .margin({ bottom: 12 });
        Scroll() {
          Column() {
            Text('Stratum')
              .width('100%')
              .height(48)
              .padding({ left: 12, right: 12 })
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
                .padding({ left: 12, right: 12 })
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
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring);
      }
      .width('100%')
      .height('65%')
      .padding({ left: 20, right: 20, bottom: 16 })
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }
