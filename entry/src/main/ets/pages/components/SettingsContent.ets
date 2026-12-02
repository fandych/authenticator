import { AuthenticatorCategory, AuthenticatorRecord } from '../../model/otp';
import { sheetHandle as buildSheetHandle } from './HomeScreen';
import { generalSettingsContent as buildGeneralSettingsContent } from './GeneralSettings';
import { aboutSettingsContent as buildAboutSettingsContent } from './SettingsSections';
import { categoriesSettingsContent as buildCategoriesSettingsContent } from './SettingsSections';
import { backupSettingsContent as buildBackupSettingsContent } from './SettingsSections';
import { iconPacksContent as buildIconPacksContent } from './SettingsSections';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorPresentation from './AuthenticatorDisplay';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function categoryAssignmentSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.categoryAssignmentId = ''));
      Column() {
        buildSheetHandle(page);
        Row() {
          Blank().width(40);
          Text(IndexStateHelpers.tr(page, 'ui_096'))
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
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.categoryAssignmentId = ''));
        }
        .width('100%')
        .margin({ bottom: 12 });
        ForEach(page.vault.authenticators.filter((item: AuthenticatorRecord) => item.id === page.categoryAssignmentId),
          (item: AuthenticatorRecord) => {
            Row({ space: 8 }) {
              TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_102'), text: page.assignmentCategoryName })
                .layoutWeight(1)
                .height(48)
                .fontSize(16)
                .backgroundColor('transparent')
                .border({ width: 1, color: page.darkMode ? '#737A82' : '#71787E', radius: 8 })
                .padding({ left: 12, right: 12 })
                .onChange((value: string) => page.assignmentCategoryName = value);
              Button(IndexStateHelpers.tr(page, 'ui_084'))
                .height(48)
                .fontSize(14)
                .backgroundColor(IndexStateHelpers.primaryColor(page))
                .fontColor('#FFFFFF')
                .borderRadius(8)
                .onClick(() => AuthenticatorPresentation.createCategoryForAssignment(page, item));
            }
            .width('100%')
            .margin({ bottom: 8 });
            Scroll() {
              Column() {
                Row() {
                  Text(IndexStateHelpers.tr(page, 'ui_002'))
                    .fontSize(18)
                    .fontColor(IndexStateHelpers.primaryTextColor(page))
                    .layoutWeight(1);
                  if (item.categoryId.length === 0) {
                    uiIcon('check.svg', 20, () => IndexStateHelpers.primaryColor(page));
                  }
                }
                .width('100%')
                .height(52)
                .onClick(() => AuthenticatorPresentation.assignCategory(page, item, ''));
                ForEach(page.vault.categories, (category: AuthenticatorCategory) => {
                  Row() {
                    Text(category.name)
                      .fontSize(18)
                      .fontColor(IndexStateHelpers.primaryTextColor(page))
                      .layoutWeight(1);
                    if (item.categoryId === category.id) {
                      uiIcon('check.svg', 20, () => IndexStateHelpers.primaryColor(page));
                    }
                  }
                  .width('100%')
                  .height(52)
                  .onClick(() => AuthenticatorPresentation.assignCategory(page, item, category.id));
                }, (category: AuthenticatorCategory) => category.id);
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .justifyContent(FlexAlign.Start);
            }
            .layoutWeight(1)
            .width('100%')
            .scrollBar(BarState.Auto)
            .scrollable(ScrollDirection.Vertical)
            .initialOffset({ xOffset: 0, yOffset: 0 })
            .align(Alignment.TopStart);
          }, (item: AuthenticatorRecord) => item.id);
      }
      .width('100%')
      .height('62%')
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
export function settingsContent(page: IndexPageContext) {
    Column() {
      Row({ space: 16 }) {
        Button() {
          uiIcon('mdi-arrow-left.svg', 24, () => IndexStateHelpers.primaryTextColor(page));
        }
          .width(48)
          .height(48)
          .padding(0)
          .backgroundColor('transparent')
          .accessibilityText(IndexStateHelpers.tr(page, 'ui_103'))
          .onClick(() => {
            if (page.settingsPage === 'main') {
              IndexStateHelpers.animateUiTransition(page, () => page.showSettings = false);
            } else {
              IndexStateHelpers.animateUiTransition(page, () => page.settingsPage = 'main');
            }
          });
        Text(page.settingsPage === 'categories' ? IndexStateHelpers.tr(page, 'ui_081') : page.settingsPage === 'backup' ? IndexStateHelpers.tr(page, 'ui_080') :
          page.settingsPage === 'icons' ? IndexStateHelpers.tr(page, 'ui_034') :
            page.settingsPage === 'about' ? IndexStateHelpers.tr(page, 'about_title') : IndexStateHelpers.tr(page, 'ui_082'))
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page));
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 });
      if (page.settingsPage === 'categories') {
        buildCategoriesSettingsContent(page);
      } else if (page.settingsPage === 'backup') {
        buildBackupSettingsContent(page);
      } else if (page.settingsPage === 'icons') {
        buildIconPacksContent(page);
      } else if (page.settingsPage === 'about') {
        buildAboutSettingsContent(page);
      } else {
        buildGeneralSettingsContent(page);
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(IndexStateHelpers.pageColor(page))
    .transition(IndexStateHelpers.fadeTransition(page));
  }
