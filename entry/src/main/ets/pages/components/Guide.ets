import { sheetHandle as buildSheetHandle } from './HomeScreen';
import { uiIcon } from './UiIcon';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function guideSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showGuide = false));
      Column() {
        buildSheetHandle(page);
        Row() {
          Blank().width(40);
          Text(IndexStateHelpers.tr(page, 'ui_075'))
            .layoutWeight(1)
            .fontSize(22)
            .fontWeight(FontWeight.Medium)
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .textAlign(TextAlign.Center);
          Button() {
            uiIcon('mdi-close.svg', 24, () => IndexStateHelpers.primaryTextColor(page));
          }
          .width(40)
          .height(40)
          .padding(0)
          .backgroundColor('transparent')
          .accessibilityText(IndexStateHelpers.tr(page, 'ui_155'))
          .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showGuide = false));
        }
        .width('100%')
        .padding({ left: 16, right: 16 })
        .margin({ bottom: 12 });
        Scroll() {
          Column({ space: 20 }) {
            guideSection(page, IndexStateHelpers.tr(page, 'ui_156'),
              IndexStateHelpers.tr(page, 'ui_157'));
            guideSection(page, IndexStateHelpers.tr(page, 'ui_085'),
              IndexStateHelpers.tr(page, 'ui_158'));
            guideSection(page, IndexStateHelpers.tr(page, 'ui_086'),
              IndexStateHelpers.tr(page, 'ui_159'));
            guideSection(page, IndexStateHelpers.tr(page, 'ui_087'),
              IndexStateHelpers.tr(page, 'ui_160'));
            guideSection(page, IndexStateHelpers.tr(page, 'ui_014'),
              IndexStateHelpers.tr(page, 'ui_161'));
            guideSection(page, IndexStateHelpers.tr(page, 'ui_162'),
              IndexStateHelpers.tr(page, 'ui_163'));
            guideSection(page, IndexStateHelpers.tr(page, 'ui_164'),
              IndexStateHelpers.tr(page, 'ui_165'));
            guideSection(page, IndexStateHelpers.tr(page, 'ui_166'),
              IndexStateHelpers.tr(page, 'ui_167'));
          }
          .width('100%')
          .padding({ left: 20, right: 20, bottom: 16 });
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Auto);
        Button(IndexStateHelpers.tr(page, 'ui_168'))
          .width('100%')
          .height(48)
          .backgroundColor(IndexStateHelpers.primaryColor(page))
          .fontColor('#FFFFFF')
          .borderRadius(8)
          .margin({ bottom: 20 })
          .onClick(() => {
            IndexStateHelpers.animateUiTransition(page, () => page.showGuide = false);
            IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = true);
          });
      }
      .width('100%')
      .height('82%')
      .backgroundColor(IndexStateHelpers.pageColor(page))
      .borderRadius({ topLeft: 16, topRight: 16 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#66000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function guideSection(page: IndexPageContext, title: string, content: string) {
    Column({ space: 6 }) {
      Text(title)
        .width('100%')
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor(IndexStateHelpers.primaryTextColor(page));
      Text(content)
        .width('100%')
        .fontSize(14)
        .lineHeight(22)
        .fontColor(IndexStateHelpers.secondaryTextColor(page));
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start);
  }
