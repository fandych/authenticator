import { AuthenticatorCategory } from '../../model/otp';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as AccountActions from '../actions/AccountActions';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function aboutSettingsContent(page: IndexPageContext) {
    Scroll() {
      Column({ space: 16 }) {
        Column() {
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
          Blank().width('92%').height(1).align(Alignment.Center)
            .backgroundColor(page.darkMode ? '#343A40' : '#ECEFF2');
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
          Blank().width('92%').height(1).align(Alignment.Center)
            .backgroundColor(page.darkMode ? '#343A40' : '#ECEFF2');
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
        }
        .width('100%')
        .backgroundColor(IndexStateHelpers.surfaceColor(page))
        .borderRadius(16);

        Column() {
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
            uiIcon('mdi-chevron-right.svg', 20, () => IndexStateHelpers.secondaryTextColor(page));
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
          .padding({ left: 20, right: 16, top: 16, bottom: 16 })
          .backgroundColor(IndexStateHelpers.surfaceColor(page))
          .borderRadius(16)
          .onClick(() => AccountActions.openSourceRepository(page));
        }

        Column({ space: 8 }) {
          Text(IndexStateHelpers.tr(page, 'about_other_information'))
            .width('100%')
            .fontSize(13)
            .fontColor(IndexStateHelpers.secondaryTextColor(page))
            .padding({ left: 20, right: 20, top: 4 });
          Text(IndexStateHelpers.tr(page, 'about_description'))
            .width('100%')
            .fontSize(14)
            .fontColor(IndexStateHelpers.secondaryTextColor(page))
            .padding({ left: 20, right: 20, top: 16, bottom: 16 })
            .backgroundColor(IndexStateHelpers.surfaceColor(page))
            .borderRadius(16);
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 16 });
    }
    .layoutWeight(1)
    .align(Alignment.Top)
    .scrollBar(BarState.Auto)
    .edgeEffect(EdgeEffect.Spring)
    .transition(IndexStateHelpers.pageFadeTransition());
  }

@Builder
export function categoriesSettingsContent(page: IndexPageContext) {
    Column({ space: 12 }) {
      Column({ space: 8 }) {
        Row({ space: 8 }) {
          TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_125'), text: page.categoryName })
            .layoutWeight(1)
            .fontSize(16)
            .backgroundColor('transparent')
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
        .width('100%')
        .padding(8)
        .backgroundColor(IndexStateHelpers.surfaceColor(page))
        .borderRadius(16);
      }
      .width('100%')
      .padding({ left: 20, right: 20 });
      if (page.vault.categories.length > 0) {
        List() {
          ForEach(page.vault.categories, (category: AuthenticatorCategory) => {
            ListItem() {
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
              .padding({ left: 20, right: 12, top: 8, bottom: 8 })
              .backgroundColor(IndexStateHelpers.surfaceColor(page))
              .borderRadius(14);
            }
            .accessibilityText(IndexStateHelpers.tr(page, 'reorder_category_accessibility', [category.name]))
            .margin({ left: 20, right: 20, top: 4, bottom: 4 });
          }, (category: AuthenticatorCategory) => category.id)
            .onMove((fromIndex: number, toIndex: number) => {
              AuthenticatorActions.reorderCategory(page, fromIndex, toIndex);
            });
        }
          .layoutWeight(1)
          .width('100%')
          .editMode(true)
          .contentEndOffset(16)
          .scrollBar(BarState.Auto)
          .edgeEffect(EdgeEffect.Spring);
      } else {
        Text(IndexStateHelpers.tr(page, 'ui_127'))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .padding({ left: 20, right: 20, top: 12 });
      }
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Start)
    .padding({ top: 16, bottom: 20 })
    .transition(IndexStateHelpers.pageFadeTransition());
  }
