import { AuthenticatorCategory, AuthenticatorRecord } from '../../model/otp';
import { HdsListItem } from '@kit.UIDesignKit';
import { authenticatorCard as buildAuthenticatorCard } from './AuthenticatorCard';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as AccountActions from '../actions/AccountActions';
import * as ImportActions from '../actions/ImportActions';
import * as QrCodeActions from '../actions/QrCodeActions';
import { type IndexPageContext } from '../shared/IndexTypes';

const CATEGORY_FILTER_SCROLL_THRESHOLD: number = 220;

@Builder
function swipeButton(page: IndexPageContext, icon: string, label: string, color: string, action: () => void) {
  Button() {
    uiIcon(icon, 24, () => '#FFFFFF');
  }
  .width(48)
  .height(48)
  .padding(0)
  .borderRadius(12)
  .backgroundColor(color)
  .accessibilityText(label)
  .onClick(() => {
    page.homeScroller.closeAllSwipeActions();
    action();
  });
}

@Builder
export function authenticatorSwipeActions(page: IndexPageContext, item: AuthenticatorRecord) {
  Row({ space: 4 }) {
    swipeButton(page, 'mdi-pencil-outline.svg', IndexStateHelpers.tr(page, 'ui_094'), '#8B3F65',
      () => AuthenticatorActions.openEditEditor(page, item));
    swipeButton(page, 'mdi-folder-outline.svg', IndexStateHelpers.tr(page, 'ui_096'), '#785800',
      () => {
        page.assignmentCategoryName = '';
        IndexStateHelpers.animateUiTransition(page, () => page.categoryAssignmentId = item.id);
      });
    swipeButton(page, 'qr-code.svg', IndexStateHelpers.tr(page, 'ui_097'), '#005F7A',
      () => QrCodeActions.openQrCode(page, item));
    if (page.sortMode === 'custom') {
      swipeButton(page, 'mdi-swap-vertical.svg', IndexStateHelpers.tr(page, 'ui_098'), '#006B55', () => {
        if (page.lockOrdering) {
          IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_006'));
        } else {
          IndexStateHelpers.animateUiTransition(page, () => page.reorderId = item.id);
        }
      });
    }
    swipeButton(page, 'mdi-delete-outline.svg', IndexStateHelpers.tr(page, 'ui_099'), '#A52D43',
      () => AccountActions.requestDelete(page, item));
  }
  .height('100%')
  .padding({ left: 4, right: 4 })
  .alignItems(VerticalAlign.Center);
}

@Builder
export function homeContent(page: IndexPageContext) {
    Column() {
      if (IndexStateHelpers.visibleAuthenticators(page).length === 0) {
        Scroll() {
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
          .width('100%')
          .constraintSize({ minHeight: '100%' })
          .justifyContent(FlexAlign.Center)
          .padding({ left: 32, right: 32, top: 20, bottom: IndexStateHelpers.BOTTOM_BAR_CONTENT_OFFSET });
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring);
      } else {
        Stack({ alignContent: Alignment.Top }) {
          List({ space: 8, scroller: page.homeScroller }) {
            ForEach(IndexStateHelpers.visibleAuthenticators(page), (item: AuthenticatorRecord) => {
              HdsListItem({
                customItemBuilder: () => {
                  page.authenticatorListItem(item);
                },
                swipeActionOptions: {
                  end: () => { page.authenticatorSwipeActions(item); },
                  edgeEffect: SwipeEdgeEffect.Spring
                }
              });
            }, (item: AuthenticatorRecord) => item.type === 'HOTP'
              ? `${item.id}-${item.counter}-${item.icon}-${item.issuer}`
              : `${item.id}-${item.icon}-${item.issuer}`);
          }
          .width('100%')
          .height('100%')
          .padding({ left: 14, right: 14, top: 16 })
          .contentEndOffset(IndexStateHelpers.BOTTOM_BAR_CONTENT_OFFSET)
          .scrollBar(BarState.Auto)
          .edgeEffect(EdgeEffect.Spring)
          .onScroll((scrollOffset: number) => page.homeScrollOffset = Math.max(0, scrollOffset));
          if (page.vault.categories.length > 0 && page.homeScrollOffset >= CATEGORY_FILTER_SCROLL_THRESHOLD) {
            categoryFilterBar(page);
          }
        }
        .width('100%')
        .layoutWeight(1);
      }
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Start)
    .width('100%');
  }

@Builder
function categoryFilterChip(page: IndexPageContext, categoryId: string, label: string) {
    Button(label)
      .height(36)
      .padding({ left: 16, right: 16 })
      .fontSize(14)
      .fontColor(page.selectedCategoryId === categoryId
        ? IndexStateHelpers.primaryColor(page) : IndexStateHelpers.primaryTextColor(page))
      .backgroundColor(page.selectedCategoryId === categoryId
        ? IndexStateHelpers.accentSoftColor(page) : IndexStateHelpers.surfaceColor(page))
      .borderRadius(18)
      .accessibilityText(label)
      .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.selectedCategoryId = categoryId));
  }

@Builder
export function categoryFilterBar(page: IndexPageContext) {
    Scroll() {
      Row({ space: 8 }) {
        categoryFilterChip(page, '', IndexStateHelpers.tr(page, 'ui_001'));
        categoryFilterChip(page, '__uncategorized__', IndexStateHelpers.tr(page, 'ui_002'));
        ForEach(page.vault.categories, (category: AuthenticatorCategory) => {
          categoryFilterChip(page, category.id, category.name);
        }, (category: AuthenticatorCategory) => category.id);
      }
      .padding({ left: 16, right: 16 });
    }
    .width('100%')
    .height(52)
    .align(Alignment.Top)
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .backgroundColor(page.darkMode ? '#E6111418' : '#E6F1F3F5')
    .zIndex(1);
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
