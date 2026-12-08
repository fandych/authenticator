import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as BackupActions from '../actions/BackupActions';
import * as QrCodeActions from '../actions/QrCodeActions';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function qrCodeDialog(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => QrCodeActions.closeQrCode(page));
      Column({ space: 14 }) {
        Text(IndexStateHelpers.tr(page, 'ui_136'))
          .width('100%')
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .textAlign(TextAlign.Center);
        QRCode(page.qrUri)
          .width(260)
          .height(260)
          .padding(12)
          .backgroundColor('#FFFFFF');
        Text(IndexStateHelpers.tr(page, 'ui_137'))
          .width('100%')
          .fontSize(13)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .textAlign(TextAlign.Center);
        Row({ space: 8 }) {
          Button(IndexStateHelpers.tr(page, 'ui_138'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.accentSoftColor(page))
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .borderRadius(14)
            .onClick(() => QrCodeActions.closeQrCode(page));
          Button(IndexStateHelpers.tr(page, 'ui_139'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.primaryColor(page))
            .fontColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showQrCopyWarning = true));
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 20, bottom: 20 })
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function urlExportWarningDialog(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showUrlExportWarning = false));
      Column({ space: 12 }) {
        Text(IndexStateHelpers.tr(page, 'ui_140'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(IndexStateHelpers.primaryTextColor(page));
        Text(IndexStateHelpers.tr(page, 'ui_141'))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page));
        Row({ space: 8 }) {
          Button(IndexStateHelpers.tr(page, 'ui_142'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.accentSoftColor(page))
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .borderRadius(14)
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showUrlExportWarning = false));
          Button(IndexStateHelpers.tr(page, 'ui_143'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.primaryColor(page))
            .fontColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => BackupActions.exportUrlList(page));
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function qrCopyWarningDialog(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showQrCopyWarning = false));
      Column({ space: 12 }) {
        Text(IndexStateHelpers.tr(page, 'ui_144'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(IndexStateHelpers.primaryTextColor(page));
        Text(IndexStateHelpers.tr(page, 'ui_145'))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page));
        Row({ space: 8 }) {
          Button(IndexStateHelpers.tr(page, 'ui_142'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.accentSoftColor(page))
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .borderRadius(14)
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showQrCopyWarning = false));
          Button(IndexStateHelpers.tr(page, 'ui_146'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.primaryColor(page))
            .fontColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => QrCodeActions.copyQrUri(page));
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }
