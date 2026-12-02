import { AuthenticatorCategory } from '../../model/otp';
import { IconPack } from '../../model/iconpack';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as ImportActions from '../actions/ImportActions';
import * as AccountActions from '../actions/AccountActions';
import * as IconPackActions from '../actions/IconPackActions';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function aboutSettingsContent(page: IndexPageContext) {
    Scroll() {
      Column({ space: 0 }) {
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'about_version'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text(page.appVersion)
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'about_developer'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text('Fandy Chen')
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'about_license'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text('GPL-3.0')
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 16, bottom: 16 });
        Row() {
          Column({ space: 4 }) {
            Text(IndexStateHelpers.tr(page, 'about_source'))
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page));
            Text('https://github.com/fandych/authenticator')
              .fontSize(14)
              .fontColor(IndexStateHelpers.primaryColor(page))
              .wordBreak(WordBreak.BREAK_ALL);
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);
          uiIcon('mdi-chevron-right.svg', 24, () => IndexStateHelpers.secondaryTextColor(page));
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ left: 20, right: 20, top: 16, bottom: 16 })
        .onClick(() => AccountActions.openSourceRepository(page));
        Text(IndexStateHelpers.tr(page, 'about_other_information'))
          .width('100%')
          .fontSize(16)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .padding({ left: 16, top: 12, bottom: 8 });
        Text(IndexStateHelpers.tr(page, 'about_description'))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .padding({ left: 20, right: 20, top: 12, bottom: 20 });
      }
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto)
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function categoriesSettingsContent(page: IndexPageContext) {
    Scroll() {
      Column({ space: 12 }) {
        Text(IndexStateHelpers.tr(page, 'ui_119'))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page));
        Row({ space: 8 }) {
          TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_125'), text: page.categoryName })
            .layoutWeight(1)
            .fontSize(16)
            .backgroundColor('transparent')
            .border({ width: 1, color: page.darkMode ? '#737A82' : '#71787E', radius: 4 })
            .padding({ left: 16, right: 16, top: 10, bottom: 10 })
            .onChange((value: string) => page.categoryName = value);
          Button() {
            uiIcon('mdi-plus.svg', 24, () => IndexStateHelpers.onAccentSoftColor(page));
          }
            .width(48)
            .height(48)
            .padding(0)
            .backgroundColor(IndexStateHelpers.accentSoftColor(page))
            .borderRadius(8)
            .accessibilityText(IndexStateHelpers.tr(page, 'ui_126'))
            .onClick(() => AuthenticatorActions.createCategory(page));
        }
        ForEach(page.vault.categories, (category: AuthenticatorCategory) => {
          Row() {
            Text(category.name)
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page))
              .layoutWeight(1);
            Button() {
              uiIcon('mdi-close.svg', 24, () => IndexStateHelpers.secondaryTextColor(page));
            }
              .width(48)
              .height(48)
              .padding(0)
              .backgroundColor('transparent')
              .accessibilityText(IndexStateHelpers.tr(page, 'delete_category', [category.name]))
              .onClick(() => AuthenticatorActions.removeCategory(page, category.id));
          }
          .width('100%')
          .padding({ left: 16, right: 8, top: 8, bottom: 8 })
          .backgroundColor(IndexStateHelpers.surfaceColor(page))
          .borderRadius(8);
        }, (category: AuthenticatorCategory) => category.id);
        if (page.vault.categories.length === 0) {
          Text(IndexStateHelpers.tr(page, 'ui_127'))
            .fontSize(14)
            .fontColor(IndexStateHelpers.secondaryTextColor(page));
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.Start)
      .alignItems(HorizontalAlign.Start)
      .padding({ left: 20, right: 20, top: 16, bottom: 20 });
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto)
    .scrollable(ScrollDirection.Vertical)
    .initialOffset({ xOffset: 0, yOffset: 0 })
    .align(Alignment.TopStart)
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function backupSettingsContent(page: IndexPageContext) {
    Scroll() {
      Column({ space: 14 }) {
        Text(IndexStateHelpers.tr(page, 'ui_128'))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page));
        Button(IndexStateHelpers.tr(page, 'ui_129'))
          .width('100%')
          .height(48)
          .backgroundColor(IndexStateHelpers.primaryColor(page))
          .fontColor('#FFFFFF')
          .borderRadius(8)
          .onClick(() => ImportActions.openExportPasswordDialog(page));
        Button(IndexStateHelpers.tr(page, 'ui_130'))
          .width('100%')
          .height(48)
          .backgroundColor('transparent')
          .fontColor(IndexStateHelpers.primaryColor(page))
          .border({ width: 1, color: IndexStateHelpers.primaryColor(page), radius: 8 })
          .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showUrlExportWarning = true));
      }
      .padding({ left: 20, right: 20, top: 16, bottom: 20 });
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto)
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function iconPacksContent(page: IndexPageContext) {
    Scroll() {
      Column({ space: 12 }) {
        Text(IndexStateHelpers.tr(page, 'ui_131'))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page));
        Button(IndexStateHelpers.tr(page, 'ui_132'))
          .width('100%')
          .height(48)
          .backgroundColor(IndexStateHelpers.primaryColor(page))
          .fontColor('#FFFFFF')
          .borderRadius(8)
          .onClick(() => IconPackActions.importIconPack(page));
        Button(IndexStateHelpers.tr(page, 'ui_133'))
          .width('100%')
          .height(48)
          .backgroundColor('transparent')
          .fontColor(IndexStateHelpers.primaryColor(page))
          .border({ width: 1, color: IndexStateHelpers.primaryColor(page), radius: 24 })
          .onClick(() => IconPackActions.openIconPackWebsite(page));
        if (page.iconPacks.length === 0) {
          Text(IndexStateHelpers.tr(page, 'ui_134'))
            .width('100%')
            .fontSize(14)
            .fontColor(IndexStateHelpers.secondaryTextColor(page))
            .textAlign(TextAlign.Center)
            .padding({ top: 24, bottom: 24 });
        }
        ForEach(page.iconPacks, (pack: IconPack) => {
          Column({ space: 8 }) {
            Row() {
              Text(pack.name)
                .fontSize(17)
                .fontWeight(FontWeight.Medium)
                .fontColor(IndexStateHelpers.primaryTextColor(page))
                .layoutWeight(1);
              Text(IndexStateHelpers.trCount(page, 'icon_count', [pack.icons.length], [pack.icons.length]))
                .fontSize(13)
                .fontColor(IndexStateHelpers.secondaryTextColor(page));
            }
            if (pack.description.length > 0) {
              Text(pack.description)
                .width('100%')
                .fontSize(13)
                .fontColor(IndexStateHelpers.secondaryTextColor(page));
            }
            Row({ space: 8 }) {
              if (pack.url.length > 0) {
                Button(IndexStateHelpers.tr(page, 'ui_135'))
                  .layoutWeight(1)
                  .backgroundColor('transparent')
                  .fontColor(IndexStateHelpers.primaryColor(page))
                  .onClick(() => IconPackActions.openIconPackWebsite(page, pack.url));
              }
              Button(IndexStateHelpers.tr(page, 'ui_099'))
                .layoutWeight(1)
                .backgroundColor('transparent')
                .fontColor(page.darkMode ? '#FFB4AB' : '#BA1A1A')
                .onClick(() => IconPackActions.requestIconPackDelete(page, pack.name));
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor(IndexStateHelpers.surfaceColor(page))
          .borderRadius(8);
        }, (pack: IconPack) => pack.name);
      }
      .padding({ left: 20, right: 20, top: 16, bottom: 20 });
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto)
    .transition(IndexStateHelpers.fadeTransition(page));
  }
