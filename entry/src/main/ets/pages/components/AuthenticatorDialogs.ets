import { sheetHandle as buildSheetHandle } from './HomeScreen';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorActions from '../actions/AuthenticatorActions';
import * as ImportActions from '../actions/ImportActions';
import * as AccountActions from '../actions/AccountActions';
import * as BackupActions from '../actions/BackupActions';
import { type IndexPageContext } from '../shared/IndexTypes';

@Builder
export function uriEditorSheet(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => {
        IndexStateHelpers.animateUiTransition(page, () => page.showUriEditor = false);
        page.uriText = '';
      });
      Column({ space: 16 }) {
        buildSheetHandle(page);
        Text(IndexStateHelpers.tr(page, 'ui_181'))
          .width('100%')
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .textAlign(TextAlign.Center);
        TextArea({ placeholder: IndexStateHelpers.tr(page, 'ui_182'), text: page.uriText })
          .width('100%')
          .height(120)
          .fontSize(16)
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .backgroundColor('transparent')
          .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
          .padding(16)
          .onChange((value: string) => {
            page.uriText = value;
          });
        Row({ space: 12 }) {
          Button(IndexStateHelpers.tr(page, 'ui_142'))
            .layoutWeight(1)
            .height(48)
            .backgroundColor('transparent')
            .fontColor(IndexStateHelpers.primaryColor(page))
            .onClick(() => {
              IndexStateHelpers.animateUiTransition(page, () => page.showUriEditor = false);
              page.uriText = '';
            });
          Button(IndexStateHelpers.tr(page, 'ui_183'))
            .layoutWeight(1)
            .height(48)
            .backgroundColor(IndexStateHelpers.primaryColor(page))
            .fontColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => AuthenticatorActions.parseOtpUriField(page));
        }
        .width('100%');
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 20 })
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function passwordDialog(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => {
        IndexStateHelpers.animateUiTransition(page, () => page.showPasswordDialog = false);
        page.password = '';
      });
      Column({ space: 12 }) {
        Text(page.backupAction === 'export' ? IndexStateHelpers.tr(page, 'ui_129') :
          page.backupAction === 'externalImport' ? IndexStateHelpers.tr(page, 'import_title', [IndexStateHelpers.importFormatLabel(page, page.pendingExternalImportFormat)]) :
            page.backupAction === 'stratumImport' ? IndexStateHelpers.tr(page, 'ui_184') : IndexStateHelpers.tr(page, 'ui_185'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(IndexStateHelpers.primaryTextColor(page));
        Text(page.backupAction === 'export'
          ? IndexStateHelpers.tr(page, 'ui_186')
          : page.backupAction === 'externalImport'
            ? IndexStateHelpers.tr(page, 'ui_187')
            : page.backupAction === 'stratumImport'
              ? IndexStateHelpers.tr(page, 'ui_188')
              : IndexStateHelpers.tr(page, 'ui_189'))
          .fontSize(13)
          .fontColor(IndexStateHelpers.secondaryTextColor(page));
        TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_190'), text: page.password })
          .type(InputType.Password)
          .height(48)
          .backgroundColor(IndexStateHelpers.pageColor(page))
          .border({ width: 1, color: page.darkMode ? '#343A40' : '#E5E8EB', radius: 14 })
          .onChange((value: string) => page.password = value);
        Row({ space: 8 }) {
          Button(IndexStateHelpers.tr(page, 'ui_142'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.accentSoftColor(page))
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .borderRadius(14)
            .onClick(() => {
              IndexStateHelpers.animateUiTransition(page, () => page.showPasswordDialog = false);
              page.password = '';
            });
          Button(IndexStateHelpers.tr(page, 'ui_191'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.primaryColor(page))
            .fontColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => ImportActions.confirmPassword(page));
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function restoreDialog(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => BackupActions.cancelRestore(page));
      Column({ space: 12 }) {
        Text(IndexStateHelpers.tr(page, 'ui_192'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(IndexStateHelpers.primaryTextColor(page));
        Text(IndexStateHelpers.trCount(page, 'restore_summary', [page.vault.authenticators.length, page.pendingRestoreVault.authenticators.length],
          [page.vault.authenticators.length, page.pendingRestoreVault.authenticators.length]))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page));
        Row({ space: 8 }) {
          Button(IndexStateHelpers.tr(page, 'ui_142'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.accentSoftColor(page))
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .borderRadius(14)
            .onClick(() => BackupActions.cancelRestore(page));
          Button(IndexStateHelpers.tr(page, 'ui_193'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.primaryColor(page))
            .fontColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => BackupActions.acceptRestore(page));
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function deleteDialog(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showDeleteDialog = false));
      Column({ space: 12 }) {
        Text(IndexStateHelpers.tr(page, 'ui_194'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(IndexStateHelpers.primaryTextColor(page));
        Text(IndexStateHelpers.tr(page, 'ui_195'))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page));
        Row({ space: 8 }) {
          Button(IndexStateHelpers.tr(page, 'ui_142'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.accentSoftColor(page))
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .borderRadius(14)
            .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showDeleteDialog = false));
          Button(IndexStateHelpers.tr(page, 'ui_099'))
            .layoutWeight(1)
            .backgroundColor('#B42318')
            .fontColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => AccountActions.confirmDelete(page));
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }

@Builder
export function migrationDialog(page: IndexPageContext) {
    Column() {
      Blank().layoutWeight(1).onClick(() => AccountActions.cancelMigration(page));
      Column({ space: 12 }) {
        Text(IndexStateHelpers.tr(page, 'ui_196'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(IndexStateHelpers.primaryTextColor(page));
        Text(IndexStateHelpers.trCount(page, 'migration_summary', [page.pendingMigrationAccounts.length, AccountActions.newMigrationAccountCount(page)],
          [page.pendingMigrationAccounts.length, AccountActions.newMigrationAccountCount(page)]))
          .fontSize(14)
          .fontColor(IndexStateHelpers.secondaryTextColor(page));
        Row({ space: 8 }) {
          Button(IndexStateHelpers.tr(page, 'ui_142'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.accentSoftColor(page))
            .fontColor(IndexStateHelpers.primaryTextColor(page))
            .borderRadius(14)
            .onClick(() => AccountActions.cancelMigration(page));
          Button(IndexStateHelpers.tr(page, 'ui_197'))
            .layoutWeight(1)
            .backgroundColor(IndexStateHelpers.primaryColor(page))
            .fontColor('#FFFFFF')
            .borderRadius(14)
            .onClick(() => AccountActions.acceptMigration(page));
        }
      }
      .width('100%')
      .padding(22)
      .backgroundColor(IndexStateHelpers.surfaceColor(page))
      .borderRadius({ topLeft: 24, topRight: 24 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000')
    .transition(IndexStateHelpers.fadeTransition(page));
  }
