import { AuthenticatorRecord, AuthenticatorType } from '../../model/otp';
import { AuthenticatorCardLayout, AuthenticatorCardSize } from '../../model/store';
import { authenticatorIcon as buildAuthenticatorIcon } from './AuthenticatorDisplay';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as AccountIconActions from '../actions/AccountIconActions';
import * as AuthenticatorPresentation from './AuthenticatorDisplay';
import { type IndexPageContext } from '../shared/IndexTypes';

function cardValue(size: AuthenticatorCardSize, large: number, medium: number, small: number): number {
  return size === 'large' ? large : size === 'medium' ? medium : small;
}

@Builder
function cardIcon(page: IndexPageContext, item: AuthenticatorRecord, size: AuthenticatorCardSize, preview: boolean) {
  Button() {
    Column() {
      buildAuthenticatorIcon(page, item, cardValue(size, 32, 28, 24));
    }
    .width(cardValue(size, 32, 28, 24))
    .height(cardValue(size, 32, 28, 24))
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center);
  }
  .width(40)
  .height(40)
  .padding(0)
  .backgroundColor('transparent')
  .accessibilityText(IndexStateHelpers.tr(page, 'ui_095'))
  .onClick(() => {
    if (!preview) {
      AccountIconActions.openIconPicker(page, item);
    }
  });
}

@Builder
function cardNames(page: IndexPageContext, item: AuthenticatorRecord, size: AuthenticatorCardSize) {
  Column({ space: 1 }) {
    Text(item.issuer)
      .fontSize(cardValue(size, 16, 15, 14))
      .fontWeight(FontWeight.Medium)
      .fontColor(IndexStateHelpers.primaryTextColor(page))
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis });
    if (page.showUsernames && item.username.length > 0) {
      Text(item.username)
        .fontSize(cardValue(size, 14, 13, 12))
        .fontColor(IndexStateHelpers.secondaryTextColor(page))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis });
    }
  }
  .alignItems(HorizontalAlign.Start)
  .constraintSize({ maxWidth: '100%' })
  .flexShrink(1)
  .layoutWeight(1);
}

@Builder
function cardCodeText(page: IndexPageContext, item: AuthenticatorRecord, size: AuthenticatorCardSize,
  preview: boolean, fill: boolean) {
  Text(preview ? AuthenticatorPresentation.formatGroupedCode('123456', page.codeGroupSize) :
    AuthenticatorPresentation.groupedCode(page, item))
    .fontSize(cardValue(size, 36, 30, 24))
    .maxFontSize(cardValue(size, 36, 30, 24))
    .minFontSize(12)
    .maxLines(1)
    .constraintSize({ maxWidth: !fill && item.type === 'HOTP' ? 'calc(100% - 36vp)' : '100%' })
    .layoutWeight(fill ? 1 : 0)
    .fontWeight(FontWeight.Medium)
    .fontColor(IndexStateHelpers.primaryTextColor(page))
    .letterSpacing(1);
}

@Builder
function cardCodeRefresh(page: IndexPageContext, item: AuthenticatorRecord, preview: boolean) {
  if (item.type === 'HOTP') {
    Button() {
      uiIcon('mdi-refresh.svg', 24, () => IndexStateHelpers.iconTealColor(page));
    }
    .width(36)
    .height(36)
    .padding(0)
    .backgroundColor('transparent')
    .accessibilityText(IndexStateHelpers.tr(page, 'ui_068'))
    .onClick(() => {
      if (!preview) {
        AuthenticatorActions.copyCode(page, item);
      }
    });
  }
}

@Builder
function cardCode(page: IndexPageContext, item: AuthenticatorRecord, size: AuthenticatorCardSize, preview: boolean) {
  Row() {
    cardCodeText(page, item, size, preview, true);
    cardCodeRefresh(page, item, preview);
  }
  .width('100%');
}

@Builder
function compactCardCode(page: IndexPageContext, item: AuthenticatorRecord, size: AuthenticatorCardSize,
  preview: boolean) {
  Row() {
    cardCodeText(page, item, size, preview, false);
    cardCodeRefresh(page, item, preview);
  }
  .constraintSize({ maxWidth: '60%' });
}

@Builder
export function authenticatorCard(page: IndexPageContext, item: AuthenticatorRecord) {
  authenticatorCardContent(page, item, page.cardSize, page.cardLayout, false);
}

@Builder
export function authenticatorCardContent(page: IndexPageContext, item: AuthenticatorRecord,
  size: AuthenticatorCardSize, layout: AuthenticatorCardLayout, preview: boolean) {
  Column() {
    if (layout === 'layout1') {
      Row({ space: cardValue(size, 12, 10, 8) }) {
        cardIcon(page, item, size, preview);
        cardNames(page, item, size);
      }
      .width('100%')
      .padding({ left: cardValue(size, 16, 12, 8), right: 9, top: cardValue(size, 16, 12, 8) });
      Row() {
        cardCode(page, item, size, preview);
      }
      .width('100%')
      .padding({
        left: cardValue(size, 60, 52, 46),
        right: 10,
        top: 2,
        bottom: cardValue(size, 10, 8, 6)
      });
    } else if (layout === 'layout2') {
      Row({ space: cardValue(size, 12, 10, 8) }) {
        cardIcon(page, item, size, preview);
        Column({ space: 2 }) {
          Row({ space: 6 }) {
            Text(item.issuer)
              .fontSize(cardValue(size, 16, 15, 14))
              .fontWeight(FontWeight.Medium)
              .fontColor(IndexStateHelpers.primaryTextColor(page))
              .constraintSize({ maxWidth: '100%' })
              .maxLines(1)
              .flexShrink(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis });
            if (page.showUsernames && item.username.length > 0) {
              Text(item.username)
                .fontSize(cardValue(size, 14, 13, 12))
                .fontColor(IndexStateHelpers.secondaryTextColor(page))
                .maxLines(1)
                .layoutWeight(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis });
            }
          }
          .width('100%');
          cardCode(page, item, size, preview);
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1);
      }
      .width('100%')
      .padding({
        left: cardValue(size, 16, 12, 8),
        right: 10,
        top: cardValue(size, 16, 12, 8),
        bottom: cardValue(size, 10, 8, 6)
      });
    } else {
      Row({ space: cardValue(size, 12, 10, 8) }) {
        cardIcon(page, item, size, preview);
        cardNames(page, item, size);
        compactCardCode(page, item, size, preview);
      }
      .width('100%')
      .padding({
        left: cardValue(size, 16, 12, 8),
        right: 10,
        top: cardValue(size, 16, 12, 8),
        bottom: cardValue(size, 10, 8, 6)
      });
    }
    if (item.type !== 'HOTP') {
      Row() {
        Row()
          .width(`${preview ? 65 : AuthenticatorPresentation.countdownPercent(page, item)}%`)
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
  .hitTestBehavior(preview ? HitTestMode.None : HitTestMode.Default)
  .onClick(() => {
    if (!preview && page.tapToCopy) {
      AuthenticatorActions.copyCode(page, item);
    }
  });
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
