import { IconPack } from '../../model/iconpack';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as ImportActions from '../actions/ImportActions';
import * as IconPackActions from '../actions/IconPackActions';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function backupSettingsContent(page: IndexPageContext) {
    Scroll() {
      Column({ space: 12 }) {
        Column({ space: 8 }) {
          Button(IndexStateHelpers.tr(page, 'ui_129'))
            .width('100%')
            .height(52)
            .backgroundColor(IndexStateHelpers.primaryColor(page))
            .fontColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => ImportActions.openExportPasswordDialog(page));
          Button(IndexStateHelpers.tr(page, 'ui_130'))
            .width('100%')
            .height(52)
            .backgroundColor('transparent')
            .fontColor(IndexStateHelpers.primaryColor(page))
            .border({ width: 1, color: page.darkMode ? '#45505C' : '#DDE3EA', radius: 14 })
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showUrlExportWarning = true));
        }
        .width('100%')
        .padding(16)
        .backgroundColor(IndexStateHelpers.surfaceColor(page))
        .borderRadius(16);
      }
      .padding({ left: 16, right: 16, top: 12, bottom: 16 });
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto)
    .edgeEffect(EdgeEffect.Spring)
    .transition(IndexStateHelpers.pageFadeTransition());
  }

@Builder
export function iconPacksContent(page: IndexPageContext) {
    Scroll() {
      Column({ space: 12 }) {
        Text(IndexStateHelpers.tr(page, 'ui_131'))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .padding({ left: 20, right: 20, top: 4 });
        Column({ space: 8 }) {
          Button(IndexStateHelpers.tr(page, 'ui_132'))
            .width('100%')
            .height(52)
            .backgroundColor(IndexStateHelpers.primaryColor(page))
            .fontColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => IconPackActions.importIconPack(page));
          Button(IndexStateHelpers.tr(page, 'ui_133'))
            .width('100%')
            .height(52)
            .backgroundColor('transparent')
            .fontColor(IndexStateHelpers.primaryColor(page))
            .border({ width: 1, color: page.darkMode ? '#45505C' : '#DDE3EA', radius: 14 })
            .onClick(() => IconPackActions.openIconPackWebsite(page));
        }
        .width('100%')
        .padding(16)
        .backgroundColor(IndexStateHelpers.surfaceColor(page))
        .borderRadius(16);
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
          .borderRadius(16);
        }, (pack: IconPack) => pack.name);
      }
      .padding({ left: 20, right: 20, top: 16, bottom: 16 });
    }
    .layoutWeight(1)
    .scrollBar(BarState.Auto)
    .edgeEffect(EdgeEffect.Spring)
    .transition(IndexStateHelpers.pageFadeTransition());
  }
