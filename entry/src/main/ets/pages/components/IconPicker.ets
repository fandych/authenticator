import { IconPack, IconPackEntry } from '../../model/iconpack';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AccountIconActions from '../actions/AccountIconActions';
import * as IconPackActions from '../actions/IconPackActions';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function iconPickerSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => AccountIconActions.closeIconPicker(page));
      Column({ space: 10 }) {
        Row() {
          Text(IndexStateHelpers.tr(page, 'ui_147'))
            .fontSize(22)
            .fontWeight(FontWeight.Medium)
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .layoutWeight(1);
          Button() {
            uiIcon('mdi-close.svg', 24, () => IndexStateHelpers.secondaryTextColor(page));
          }
            .width(40)
            .height(40)
            .padding(0)
            .backgroundColor('transparent')
            .accessibilityText(IndexStateHelpers.tr(page, 'ui_148'))
            .onClick(() => AccountIconActions.closeIconPicker(page));
        }
        TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_149'), text: page.iconSearchText })
          .height(48)
          .backgroundColor(IndexStateHelpers.surfaceColor(page))
          .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
          .onChange((value: string) => AccountIconActions.searchIconPicker(page, value));
        Scroll() {
          Row({ space: 8 }) {
            Button(IndexStateHelpers.tr(page, 'ui_059'))
              .fontSize(14)
              .backgroundColor(page.selectedIconPackName.length === 0
                ? IndexStateHelpers.accentSoftColor(page) : IndexStateHelpers.surfaceColor(page))
              .fontColor(page.selectedIconPackName.length === 0
                ? IndexStateHelpers.onAccentSoftColor(page) : IndexStateHelpers.primaryTextColor(page))
              .onClick(() => AccountIconActions.selectIconPack(page, ''));
            ForEach(page.iconPacks, (pack: IconPack) => {
              Button(pack.name)
                .fontSize(14)
                .backgroundColor(page.selectedIconPackName === pack.name
                  ? IndexStateHelpers.accentSoftColor(page) : IndexStateHelpers.surfaceColor(page))
                .fontColor(page.selectedIconPackName === pack.name
                  ? IndexStateHelpers.onAccentSoftColor(page) : IndexStateHelpers.primaryTextColor(page))
                .onClick(() => AccountIconActions.selectIconPack(page, pack.name));
            }, (pack: IconPack) => pack.name);
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .transition(IndexStateHelpers.fadeTransition(page));
        Row({ space: 8 }) {
          Button(IndexStateHelpers.tr(page, 'ui_150'))
            .layoutWeight(1)
            .height(44)
            .backgroundColor(IndexStateHelpers.surfaceColor(page))
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .borderRadius(14)
            .onClick(() => AccountIconActions.resetAccountIcon(page));
          Button(IndexStateHelpers.tr(page, 'ui_151'))
            .layoutWeight(1)
            .height(44)
            .backgroundColor(IndexStateHelpers.surfaceColor(page))
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .borderRadius(14)
            .onClick(() => AccountIconActions.importCustomIconForAccount(page));
        }
        if (!page.isIconPickerLoading) {
          if (page.selectedIconPackName.length === 0 && IndexStateHelpers.filteredDefaultIconKeys(page).length === 0) {
            Text(IndexStateHelpers.tr(page, 'ui_152'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          } else if (page.selectedIconPackName.length > 0 && AccountIconActions.selectedIconEntries(page).length === 0) {
            Text(IndexStateHelpers.tr(page, 'ui_152'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
        }
        if (page.isIconPickerLoading && page.iconPickerVisibleCount === 0) {
          Column({ space: 12 }) {
            LoadingProgress()
              .width(32)
              .height(32)
              .color(IndexStateHelpers.primaryColor(page));
            Text(IndexStateHelpers.tr(page, 'icon_library_loading'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page));
          }
          .layoutWeight(1)
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center);
        } else {
          Scroll() {
            Column() {
              Grid() {
                if (page.selectedIconPackName.length === 0) {
                  ForEach(IndexStateHelpers.filteredDefaultIconKeys(page).slice(0, page.iconPickerVisibleCount),
                    (iconKey: string) => {
                      GridItem() {
                        Column({ space: 6 }) {
                          Image(IndexStateHelpers.defaultIconSource(page, iconKey))
                            .width(48)
                            .height(48)
                            .supportSvg2(true);
                          Text(iconKey)
                            .width('100%')
                            .fontSize(11)
                            .fontColor(IndexStateHelpers.primaryTextColor(page))
                            .maxLines(1)
                            .textOverflow({ overflow: TextOverflow.Ellipsis })
                            .textAlign(TextAlign.Center);
                        }
                        .width('100%')
                        .height(92)
                        .justifyContent(FlexAlign.Center)
                        .padding(6)
                        .backgroundColor(IndexStateHelpers.surfaceColor(page))
                        .borderRadius(14)
                        .onClick(() => AccountIconActions.assignDefaultIcon(page, iconKey));
                      }
                    }, (iconKey: string) => iconKey);
                } else {
                  ForEach(AccountIconActions.selectedIconEntries(page).slice(0, page.iconPickerVisibleCount),
                    (icon: IconPackEntry) => {
                      GridItem() {
                        Column({ space: 6 }) {
                          Image(AccountIconActions.iconImageSource(page, icon.data))
                            .width(48)
                            .height(48);
                          Text(icon.name)
                            .width('100%')
                            .fontSize(11)
                            .fontColor(IndexStateHelpers.primaryTextColor(page))
                            .maxLines(1)
                            .textOverflow({ overflow: TextOverflow.Ellipsis })
                            .textAlign(TextAlign.Center);
                        }
                        .width('100%')
                        .height(92)
                        .justifyContent(FlexAlign.Center)
                        .padding(6)
                        .backgroundColor(IndexStateHelpers.surfaceColor(page))
                        .borderRadius(14)
                        .onClick(() => AccountIconActions.assignCustomIcon(page, icon.data));
                      }
                    }, (icon: IconPackEntry) => icon.name);
                }
              }
              .columnsTemplate('1fr 1fr 1fr 1fr')
              .columnsGap(8)
              .rowsGap(8)
              .width('100%')
              .edgeEffect(EdgeEffect.Spring);
              if (page.isIconPickerLoading) {
                Row({ space: 8 }) {
                  LoadingProgress()
                    .width(24)
                    .height(24)
                    .color(IndexStateHelpers.primaryColor(page));
                  Text(IndexStateHelpers.tr(page, 'icon_library_loading'))
                    .fontSize(13)
                    .fontColor(IndexStateHelpers.secondaryTextColor(page));
                }
                .width('100%')
                .justifyContent(FlexAlign.Center)
                .padding({ top: 16, bottom: 16 });
              }
            }
            .width('100%');
          }
          .layoutWeight(1)
          .scrollBar(BarState.Auto)
          .edgeEffect(EdgeEffect.Spring)
          .onReachEnd(() => AccountIconActions.loadMoreIconPickerItems(page));
        }
      }
      .width('100%')
      .height('76%')
      .padding({ left: 20, right: 20, bottom: 16 })
      .backgroundColor(IndexStateHelpers.pageColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function iconPackDeleteDialog(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showIconPackDeleteDialog = false));
      Column({ space: 12 }) {
        Text(IndexStateHelpers.tr(page, 'ui_153'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(IndexStateHelpers.primaryTextColor(page));
        Text(IndexStateHelpers.tr(page, 'ui_154'))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page));
        Row({ space: 8 }) {
          Button(IndexStateHelpers.tr(page, 'ui_142'))
            .layoutWeight(1)
            .backgroundColor(page.darkMode ? '#374151' : '#EDF1F8')
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .borderRadius(14)
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showIconPackDeleteDialog = false));
          Button(IndexStateHelpers.tr(page, 'ui_099'))
            .layoutWeight(1)
            .backgroundColor('#B42318')
            .fontColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => IconPackActions.confirmIconPackDelete(page));
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(IndexStateHelpers.pageColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }
