import { AuthenticatorCategory, AuthenticatorType, OtpAlgorithm } from '../../model/otp';
import { sheetHandle as buildSheetHandle } from './HomeScreen';
import { ALGORITHMS, TYPES } from '../shared/IndexTypes';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as AuthenticatorCardBuilder from './AuthenticatorCard';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function editorContent(page: IndexPageContext) {
    Column() {
      buildSheetHandle(page);
      Text(page.editingId.length === 0 ? IndexStateHelpers.tr(page, 'ui_169') : IndexStateHelpers.tr(page, 'ui_093'))
        .width('100%')
        .fontSize(24)
        .fontWeight(FontWeight.Medium)
        .fontColor(IndexStateHelpers.primaryTextColor(page))
        .textAlign(TextAlign.Center)
        .margin({ bottom: 18 });
      Scroll() {
        Column({ space: 12 }) {
          Button(AuthenticatorCardBuilder.typeLabel(page, page.editor.type))
            .width('100%')
            .height(56)
            .fontSize(16)
            .backgroundColor(IndexStateHelpers.surfaceColor(page))
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showTypeOptions = !page.showTypeOptions));
          if (page.showTypeOptions) {
            Scroll() {
              Row({ space: 8 }) {
                ForEach(TYPES, (type: AuthenticatorType) => {
                  Button(AuthenticatorCardBuilder.typeLabel(page, type))
                    .fontSize(13)
                    .backgroundColor(page.editor.type === type ? IndexStateHelpers.accentSoftColor(page) : IndexStateHelpers.surfaceColor(page))
                    .fontColor(page.editor.type === type ? IndexStateHelpers.onAccentSoftColor(page) : IndexStateHelpers.primaryTextColor(page))
                    .borderRadius(12)
                    .onClick(() => {
                      const digits = type === page.editor.type ? page.editor.digits :
                        type === 'TOTP' || type === 'HOTP' ? 6 : type === 'Steam' ? 5 : type === 'Yandex' ? 8 : 6;
                      AuthenticatorActions.setEditor(page, { type, digits });
                      page.digitsText = String(digits);
                      IndexStateHelpers.animateUiTransition(page, () => page.showTypeOptions = false);
                    });
                }, (type: AuthenticatorType) => type);
              }
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring);
          }
          TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_170'), text: page.editor.issuer })
            .height(56)
            .fontSize(16)
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .backgroundColor(IndexStateHelpers.surfaceColor(page))
            .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => AuthenticatorActions.setEditor(page, { issuer: value }));
          TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_171'), text: page.editor.username })
            .height(56)
            .fontSize(16)
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .backgroundColor(IndexStateHelpers.surfaceColor(page))
            .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => AuthenticatorActions.setEditor(page, { username: value }));
          TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_172'), text: page.editor.secret })
            .height(56)
            .fontSize(16)
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .backgroundColor(IndexStateHelpers.surfaceColor(page))
            .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
            .padding({ left: 16, right: 16 })
            .onChange((value: string) => AuthenticatorActions.setEditor(page, { secret: value }));
          if (page.editor.type === 'mOTP' || page.editor.type === 'Yandex') {
            TextInput({ placeholder: page.editor.type === 'mOTP' ? 'PIN' : 'Yandex PIN', text: page.editor.pin })
              .height(56)
              .fontSize(16)
              .fontColor(IndexStateHelpers.primaryTextColor(page))
              .backgroundColor(IndexStateHelpers.surfaceColor(page))
              .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
              .padding({ left: 16, right: 16 })
              .onChange((value: string) => AuthenticatorActions.setEditor(page, { pin: value }));
          }
          Button(page.showAdvancedOptions ? IndexStateHelpers.tr(page, 'ui_173') : IndexStateHelpers.tr(page, 'ui_174'))
            .width('100%')
            .height(48)
            .fontSize(15)
            .backgroundColor(IndexStateHelpers.surfaceColor(page))
            .fontColor(IndexStateHelpers.primaryColor(page))
            .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showAdvancedOptions = !page.showAdvancedOptions));
          if (page.showAdvancedOptions) {
            TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_175'), text: page.editor.icon })
              .height(56)
              .fontSize(16)
              .backgroundColor(IndexStateHelpers.surfaceColor(page))
              .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
              .padding({ left: 16, right: 16 })
              .transition(IndexStateHelpers.fadeTransition(page))
              .onChange((value: string) => AuthenticatorActions.setEditor(page, { icon: value }));
            if (page.editor.type === 'TOTP' || page.editor.type === 'HOTP') {
              Text(IndexStateHelpers.tr(page, 'ui_176'))
                .fontSize(14)
                .fontColor(IndexStateHelpers.secondaryTextColor(page))
                .transition(IndexStateHelpers.fadeTransition(page));
              Row({ space: 8 }) {
                ForEach(ALGORITHMS, (algorithm: OtpAlgorithm) => {
                  Button(algorithm)
                    .fontSize(13)
                    .backgroundColor(page.editor.algorithm === algorithm ? IndexStateHelpers.accentSoftColor(page) : IndexStateHelpers.surfaceColor(page))
                    .fontColor(page.editor.algorithm === algorithm ? IndexStateHelpers.onAccentSoftColor(page) : IndexStateHelpers.primaryTextColor(page))
                    .onClick(() => AuthenticatorActions.setEditor(page, { algorithm }));
                }, (algorithm: OtpAlgorithm) => algorithm);
              }
              .transition(IndexStateHelpers.fadeTransition(page));
              Row({ space: 8 }) {
                TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_177'), text: page.digitsText })
                  .layoutWeight(1)
                  .height(56)
                  .backgroundColor(IndexStateHelpers.surfaceColor(page))
                  .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
                  .padding({ left: 16, right: 16 })
                  .onChange((value: string) => {
                    page.digitsText = value;
                    AuthenticatorActions.setEditor(page, { digits: Number(value) });
                  });
                if (page.editor.type === 'TOTP') {
                  TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_178'), text: page.periodText })
                    .layoutWeight(1)
                    .height(56)
                    .backgroundColor(IndexStateHelpers.surfaceColor(page))
                    .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
                    .padding({ left: 16, right: 16 })
                    .onChange((value: string) => {
                      page.periodText = value;
                      AuthenticatorActions.setEditor(page, { period: Number(value) });
                    });
                }
              }
              .transition(IndexStateHelpers.fadeTransition(page));
            }
            if (page.editor.type === 'HOTP') {
              TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_179'), text: page.counterText })
                .height(56)
                .backgroundColor(IndexStateHelpers.surfaceColor(page))
                .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
                .padding({ left: 16, right: 16 })
                .transition(IndexStateHelpers.fadeTransition(page))
                .onChange((value: string) => {
                  page.counterText = value;
                  AuthenticatorActions.setEditor(page, { counter: Number(value) });
                });
            }
            Text(IndexStateHelpers.tr(page, 'ui_081'))
              .fontSize(14)
              .fontColor(IndexStateHelpers.secondaryTextColor(page))
              .transition(IndexStateHelpers.fadeTransition(page));
            Scroll() {
              Row({ space: 8 }) {
                Button(IndexStateHelpers.tr(page, 'ui_002'))
                  .backgroundColor(page.editor.categoryId.length === 0 ? IndexStateHelpers.accentSoftColor(page) : IndexStateHelpers.surfaceColor(page))
                  .fontColor(page.editor.categoryId.length === 0 ? IndexStateHelpers.onAccentSoftColor(page) : IndexStateHelpers.primaryTextColor(page))
                  .borderRadius(12)
                  .onClick(() => AuthenticatorActions.setEditor(page, { categoryId: '' }));
                ForEach(page.vault.categories, (category: AuthenticatorCategory) => {
                  Button(category.name)
                    .backgroundColor(page.editor.categoryId === category.id ? IndexStateHelpers.accentSoftColor(page) : IndexStateHelpers.surfaceColor(page))
                    .fontColor(page.editor.categoryId === category.id ? IndexStateHelpers.onAccentSoftColor(page) : IndexStateHelpers.primaryTextColor(page))
                    .borderRadius(12)
                    .onClick(() => AuthenticatorActions.setEditor(page, { categoryId: category.id }));
                }, (category: AuthenticatorCategory) => category.id);
              }
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
            .transition(IndexStateHelpers.fadeTransition(page));
          }
        }
        .width('100%')
        .constraintSize({ minHeight: '100%' })
        .alignItems(HorizontalAlign.Start)
        .justifyContent(FlexAlign.Start)
        .padding({ left: 16, right: 16, bottom: 20 });
      }
      .layoutWeight(1)
      .scrollBar(BarState.Auto)
      .edgeEffect(EdgeEffect.Spring);

      Row({ space: 12 }) {
        Blank();
        Button(IndexStateHelpers.tr(page, 'ui_142'))
          .fontSize(16)
          .backgroundColor('transparent')
          .fontColor(IndexStateHelpers.primaryColor(page))
          .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showEditor = false));
        Button(page.editingId.length === 0 ? IndexStateHelpers.tr(page, 'ui_084') : IndexStateHelpers.tr(page, 'ui_180'))
          .height(48)
          .fontSize(16)
          .backgroundColor(IndexStateHelpers.primaryColor(page))
          .fontColor('#FFFFFF')
          .borderRadius(14)
          .padding({ left: 28, right: 28 })
          .onClick(() => AuthenticatorActions.saveAuthenticator(page));
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 16 });
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16 })
    .backgroundColor(IndexStateHelpers.pageColor(page))
    .borderRadius({ topLeft: 16, topRight: 16 });
  }
