import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function guideContent(page: IndexPageContext) {
    Scroll() {
      Column({ space: 14 }) {
        guideSection(page, 'supported-files', IndexStateHelpers.tr(page, 'guide_supported_files_title'),
          IndexStateHelpers.tr(page, 'guide_supported_files_content'));
        guideSection(page, 'getting-started', IndexStateHelpers.tr(page, 'guide_question_starting'),
          IndexStateHelpers.tr(page, 'ui_157'));
        guideSection(page, 'scan-qr', IndexStateHelpers.tr(page, 'guide_question_scan'),
          IndexStateHelpers.tr(page, 'ui_158'));
        guideSection(page, 'manual-entry', IndexStateHelpers.tr(page, 'guide_question_manual'),
          IndexStateHelpers.tr(page, 'ui_159'));
        guideSection(page, 'uri-entry', IndexStateHelpers.tr(page, 'guide_question_uri'),
          IndexStateHelpers.tr(page, 'ui_160'));
        guideSection(page, 'import', IndexStateHelpers.tr(page, 'guide_import_title'),
          IndexStateHelpers.tr(page, 'ui_161'));
        guideSection(page, 'backup-restore', IndexStateHelpers.tr(page, 'guide_question_backup'),
          IndexStateHelpers.tr(page, 'ui_163'));
        guideSection(page, 'troubleshooting', IndexStateHelpers.tr(page, 'guide_question_usage'),
          IndexStateHelpers.tr(page, 'ui_165'));
        guideSection(page, 'security', IndexStateHelpers.tr(page, 'guide_question_security'),
          IndexStateHelpers.tr(page, 'ui_167'));
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 16 });
    }
    .layoutWeight(1)
    .width('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Auto)
    .edgeEffect(EdgeEffect.Spring)
    .transition(IndexStateHelpers.pageFadeTransition());
  }

@Builder
export function guideSection(page: IndexPageContext, id: string, question: string, answer: string) {
    Column() {
      Row({ space: 12 }) {
        Text(question)
          .layoutWeight(1)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page));
        Image($rawfile('mdi-chevron-right.svg'))
          .width(20)
          .height(20)
          .fillColor(IndexStateHelpers.secondaryTextColor(page))
          .supportSvg2(true)
          .rotate({ angle: page.guideExpandedQuestion === id ? 90 : 0 });
      }
      .width('100%')
      .padding({ top: 14, bottom: 14 })
      .onClick(() => {
        page.guideExpandedQuestion = page.guideExpandedQuestion === id ? '' : id;
      });
      if (page.guideExpandedQuestion === id) {
        Text(answer)
          .width('100%')
          .fontSize(14)
          .lineHeight(23)
          .fontColor(IndexStateHelpers.secondaryTextColor(page))
          .padding({ bottom: 14 });
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 16, right: 16 })
    .backgroundColor(IndexStateHelpers.surfaceColor(page))
    .borderRadius(16)
    .border({ width: 0.5, color: page.darkMode ? '#353A40' : '#D9DDE2', radius: 16 });
  }
