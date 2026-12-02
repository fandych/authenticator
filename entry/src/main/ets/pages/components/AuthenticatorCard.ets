import { AuthenticatorRecord, AuthenticatorType } from '../../model/otp';
import { authenticatorIcon as buildAuthenticatorIcon } from './AuthenticatorDisplay';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as AuthenticatorPresentation from './AuthenticatorDisplay';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function authenticatorCard(page: IndexPageContext, item: AuthenticatorRecord) {
    if (page.viewMode === 'tile') {
    Column({ space: 6 }) {
      Row() {
        buildAuthenticatorIcon(page, item, 32);
        Blank();
        Button() {
          Image($rawfile('more.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.primaryTextColor(page))
            .supportSvg2(true);
        }
          .width(36)
          .height(36)
          .backgroundColor('transparent')
          .accessibilityText(IndexStateHelpers.tr(page, 'account_menu_accessibility'))
          .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = item.id));
        }
      .width('100%')
      Text(item.issuer)
        .width('100%')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(IndexStateHelpers.primaryTextColor(page))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis });
      if (page.showUsernames && item.username.length > 0) {
        Text(item.username)
          .width('100%')
          .fontSize(12)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis });
      }
      Text(AuthenticatorPresentation.groupedCode(page, item))
        .width('100%')
        .fontSize(22)
        .fontWeight(FontWeight.Medium)
        .fontColor(IndexStateHelpers.primaryTextColor(page));
      if (item.type !== 'HOTP') {
        Row() {
          Row()
            .width(`${AuthenticatorPresentation.countdownPercent(page, item)}%`)
            .height(2)
            .backgroundColor(IndexStateHelpers.primaryColor(page));
        }
        .width('100%')
        .height(2)
        .backgroundColor(page.darkMode ? '#3A4046' : '#DDE3EA');
      }
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 10, bottom: 0 })
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
    .backgroundColor(IndexStateHelpers.surfaceColor(page))
    .borderRadius(8)
    .border({ width: 0.5, color: page.darkMode ? '#353A40' : '#D9DDE2', radius: 8 })
    .clip(true)
    .onClick(() => {
      if (page.tapToCopy) {
        AuthenticatorActions.copyCode(page, item);
      }
    });
    } else if (page.viewMode === 'compact') {
    Column() {
      Row({ space: 8 }) {
        Column() {
          buildAuthenticatorIcon(page, item, 24);
        }
        .width(32)
        .height(32)
        .justifyContent(FlexAlign.Center);
        Column({ space: 2 }) {
          Text(item.issuer)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
          if (page.showUsernames && item.username.length > 0) {
            Text(item.username)
              .fontSize(11)
              .fontColor(IndexStateHelpers.secondaryTextColor(page))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis });
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1);
        Text(AuthenticatorPresentation.groupedCode(page, item))
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page));
        Button() {
          Image($rawfile('more.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.primaryTextColor(page))
            .supportSvg2(true);
        }
          .width(32)
          .height(32)
          .backgroundColor('transparent')
          .accessibilityText(IndexStateHelpers.tr(page, 'account_menu_accessibility'))
          .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = item.id));
      }
      .width('100%')
      if (item.type !== 'HOTP') {
        Row() {
          Row()
            .width(`${AuthenticatorPresentation.countdownPercent(page, item)}%`)
            .height(2)
            .backgroundColor(IndexStateHelpers.primaryColor(page));
        }
        .width('100%')
        .height(2)
        .backgroundColor(page.darkMode ? '#3A4046' : '#DDE3EA')
        .margin({ top: 6 });
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
    .padding({ left: 16, right: 8, top: 8, bottom: 8 })
    .backgroundColor(IndexStateHelpers.surfaceColor(page))
    .borderRadius(8)
    .border({ width: 0.5, color: page.darkMode ? '#353A40' : '#D9DDE2', radius: 8 })
    .clip(true)
    .onClick(() => {
      if (page.tapToCopy) {
        AuthenticatorActions.copyCode(page, item);
      }
    });
    } else {
    Column() {
      Row({ space: 12 }) {
        Column() {
          buildAuthenticatorIcon(page, item, 32);
        }
        .width(32)
        .height(32)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center);
        Column({ space: 1 }) {
          Text(item.issuer)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
          if (page.showUsernames && item.username.length > 0) {
            Text(item.username)
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis });
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1);
        Button() {
          Image($rawfile('more.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.primaryTextColor(page))
            .supportSvg2(true);
        }
          .width(32)
          .height(32)
          .backgroundColor('transparent')
          .accessibilityText(IndexStateHelpers.tr(page, 'account_menu_accessibility'))
          .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = item.id));
      }
      .width('100%')
      .padding({ left: 32, right: 18, top: 16 });
      Row() {
        Text(AuthenticatorPresentation.groupedCode(page, item))
          .fontSize(36)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .letterSpacing(1);
        Blank();
        if (item.type === 'HOTP') {
          Button() {
            uiIcon('mdi-refresh.svg', 24, () => IndexStateHelpers.iconTealColor(page));
          }
            .width(36)
            .height(36)
            .padding(0)
            .backgroundColor('transparent')
            .accessibilityText(IndexStateHelpers.tr(page, 'ui_068'))
            .onClick(() => AuthenticatorActions.copyCode(page, item));
        }
      }
      .width('100%')
      .padding({ left: 76, right: 20, top: 2, bottom: 10 });
      if (item.type !== 'HOTP') {
        Row() {
          Row()
            .width(`${AuthenticatorPresentation.countdownPercent(page, item)}%`)
            .height(2)
            .backgroundColor(IndexStateHelpers.primaryColor(page));
        }
        .width('100%')
        .height(2)
        .backgroundColor(page.darkMode ? '#3A4046' : '#DDE3EA');
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
    .backgroundColor(IndexStateHelpers.surfaceColor(page))
    .borderRadius(8)
    .border({ width: 0.5, color: page.darkMode ? '#353A40' : '#D9DDE2', radius: 8 })
    .clip(true)
    .onClick(() => {
      if (page.tapToCopy) {
        AuthenticatorActions.copyCode(page, item);
      }
    });
    }
  }

export function typeLabel(page: IndexPageContext, type: AuthenticatorType): string {
    switch (type) {
      case 'HOTP':
        return IndexStateHelpers.tr(page, 'ui_069');
      case 'mOTP':
        return 'Mobile-OTP';
      case 'Steam':
        return 'Steam Guard';
      case 'Yandex':
        return 'Yandex OTP';
      default:
        return IndexStateHelpers.tr(page, 'ui_070');
    }
  }
