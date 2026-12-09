import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as AuthenticatorPresentation from './AuthenticatorDisplay';
import { AuthenticatorCardLayout, AuthenticatorCardSize, ThemeMode } from '../../model/store';
import { AuthenticatorRecord } from '../../model/otp';
import { authenticatorCardContent as buildAuthenticatorCardContent } from './AuthenticatorCard';
import { type IndexPageContext } from '../shared/IndexTypes';
import { settingsSectionTitle, settingsDivider } from './GeneralSettings';

@Builder
function selectionRow(options: SelectionRowOptions) {
    Row({ space: 12 }) {
      Column({ space: 4 }) {
        Text(options.label)
          .fontSize(16)
          .fontColor(IndexStateHelpers.primaryTextColor(options.page));
        if (options.example.length > 0) {
          Text(options.example)
            .fontSize(14)
            .fontColor(IndexStateHelpers.secondaryTextColor(options.page));
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1);
      if (options.selected) {
        uiIcon('check.svg', 22, () => IndexStateHelpers.primaryColor(options.page));
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 54 })
    .padding({ left: 20, right: 20, top: 12, bottom: 12 })
    .accessibilitySelected(options.selected)
    .onClick(options.action);
  }

interface SelectionRowOptions {
  page: IndexPageContext;
  label: string;
  selected: boolean;
  action: () => void;
  example: string;
}

@Builder
export function themeSettingsContent(page: IndexPageContext) {
    Scroll() {
      Column() {
        ForEach(['system', 'light', 'dark'], (mode: ThemeMode, index: number) => {
          selectionRow({
            page: page,
            label: IndexStateHelpers.tr(page, `theme_${mode}`),
            selected: page.themeMode === mode,
            action: () => AuthenticatorActions.setTheme(page, mode),
            example: ''
          });
          if (index < 2) {
            settingsDivider(page);
          }
        }, (mode: ThemeMode) => mode);
      }
      .width('100%')
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius(16)
      .margin({ bottom: 16 });
    }
    .padding({ left: 16, right: 16, top: 8 })
    .layoutWeight(1)
    .align(Alignment.Top)
    .scrollBar(BarState.Auto)
    .edgeEffect(EdgeEffect.Spring)
    .transition(IndexStateHelpers.pageFadeTransition());
  }

@Builder
export function codeGroupSettingsContent(page: IndexPageContext) {
    Scroll() {
      Column() {
        ForEach([0, 2, 3, 4, -2, -3], (size: number, index: number) => {
          selectionRow({
            page: page,
            label: AuthenticatorPresentation.codeGroupLabel(page, size),
            selected: page.codeGroupSize === size,
            action: () => IndexStateHelpers.saveAppPreferences(page, page.viewMode, page.sortMode, size),
            example: `${AuthenticatorPresentation.formatGroupedCode('123456', size)}  ·  ${AuthenticatorPresentation.formatGroupedCode('12345678', size)}`
          });
          if (index < 5) {
            settingsDivider(page);
          }
        }, (size: number) => String(size));
      }
      .width('100%')
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius(16)
      .margin({ bottom: 16 });
    }
    .padding({ left: 16, right: 16, top: 8 })
    .layoutWeight(1)
    .align(Alignment.Top)
    .scrollBar(BarState.Auto)
    .edgeEffect(EdgeEffect.Spring)
    .transition(IndexStateHelpers.pageFadeTransition());
  }

function cardPreviewRecord(page: IndexPageContext): AuthenticatorRecord {
  return {
    id: 'preview', type: 'TOTP', issuer: IndexStateHelpers.tr(page, 'card_preview_provider'),
    username: 'name@example.com', secret: '', pin: '', algorithm: 'SHA1', digits: 6, period: 30,
    counter: 0, icon: 'Example', categoryId: '', ranking: 0, copyCount: 0
  };
}

@Builder
export function cardStyleSettingsContent(page: IndexPageContext) {
  Scroll() {
    Column({ space: 12 }) {
      ForEach(['small', 'medium', 'large'], (size: AuthenticatorCardSize) => {
        Column({ space: 12 }) {
          settingsSectionTitle(page, IndexStateHelpers.tr(page, `card_size_${size}`));
          ForEach(['layout3', 'layout2', 'layout1'], (layout: AuthenticatorCardLayout) => {
            Column() {
              buildAuthenticatorCardContent(page, cardPreviewRecord(page), size, layout, true);
              Row() {
                Blank().layoutWeight(1);
                if (page.cardSize === size && page.cardLayout === layout) {
                  uiIcon('check.svg', 20, () => IndexStateHelpers.primaryColor(page));
                }
              }
              .width('100%')
              .height(24)
              .padding({ right: 8 });
            }
            .width('100%')
            .padding(4)
            .border({
              width: page.cardSize === size && page.cardLayout === layout ? 2 : 1,
              color: page.cardSize === size && page.cardLayout === layout ?
                IndexStateHelpers.primaryColor(page) : (page.darkMode ? '#353A40' : '#D9DDE2'),
              radius: 12
            })
            .accessibilityGroup(true)
            .accessibilityText(IndexStateHelpers.tr(page, 'card_preview_accessibility', [
              IndexStateHelpers.tr(page, `card_preview_${layout}`),
              IndexStateHelpers.tr(page, `card_preview_${size}`)
            ]))
            .accessibilitySelected(page.cardSize === size && page.cardLayout === layout)
            .onClick(() => IndexStateHelpers.saveCardPreferences(page, size, layout));
          }, (layout: AuthenticatorCardLayout) => layout);
        }
        .width('100%');
      }, (size: AuthenticatorCardSize) => size);
    }
    .width('100%')
    .margin({ bottom: 16 });
  }
  .padding({ left: 16, right: 16, top: 8 })
  .layoutWeight(1)
  .align(Alignment.Top)
  .scrollBar(BarState.Auto)
  .edgeEffect(EdgeEffect.Spring)
  .transition(IndexStateHelpers.pageFadeTransition());
}
