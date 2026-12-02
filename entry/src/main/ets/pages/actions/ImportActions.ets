import { picker } from '@kit.CoreFileKit';
import { mergeVaults } from '../../model/otp';
import { decryptFunBackup } from '../../model/backup';
import { convertExternalBackup, detectImportFormat, EXTERNAL_IMPORT_OPTIONS, ExternalImportFormat, ImportPasswordRequiredError } from '../../model/imports';
import { localizeErrorMessage } from '../../model/messages';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AccountActions from './AccountActions';
import * as BackupActions from './BackupActions';
import * as FileAccessActions from './FileAccessActions';
import { type IndexPageContext } from '../shared/IndexTypes';

export async function chooseBackupFile(page: IndexPageContext): Promise<void> {
    if (page.isBackupBusy || page.isIconPackBusy) {
      return;
    }
    page.isBackupBusy = true;
    page.busyMessage = 'ui_011';
    try {
      if (page.context === null) {
        throw new Error('Unable to access the application context.');
      }
      const documentPicker = new picker.DocumentViewPicker(page.context);
      const uris = await documentPicker.select({
        fileSuffixFilters: ['funbackup', 'authpro'],
        maxSelectNumber: 1
      });
      if (uris.length === 0) {
        return;
      }
      page.pendingBackupUri = uris[0];
      page.backupAction = 'import';
      page.password = '';
      IndexStateHelpers.animateUiTransition(page, () => page.showPasswordDialog = true);
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    } finally {
      page.isBackupBusy = false;
      page.busyMessage = '';
    }
  }

export async function chooseExternalImport(page: IndexPageContext, format: ExternalImportFormat): Promise<void> {
    if (page.isBackupBusy || page.isIconPackBusy) {
      return;
    }
    let uri = '';
    page.isBackupBusy = true;
    page.busyMessage = 'ui_012';
    try {
      if (page.context === null) {
        throw new Error('Unable to access the application context.');
      }
      const documentPicker = new picker.DocumentViewPicker(page.context);
      const uris = await documentPicker.select({ maxSelectNumber: 1 });
      if (uris.length === 0) {
        return;
      }
      uri = uris[0];
      page.pendingExternalImportFormat = format;
      page.pendingExternalImportUri = uri;
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
      return;
    } finally {
      page.isBackupBusy = false;
      page.busyMessage = '';
    }

    await startExternalImport(page, uri, format);
  }

export async function chooseOtherFile(page: IndexPageContext): Promise<void> {
    if (page.isBackupBusy || page.isIconPackBusy) {
      return;
    }
    let uri = '';
    let detectedFormat: ExternalImportFormat | null = null;
    let bytes: Uint8Array | null = null;
    page.isBackupBusy = true;
    page.busyMessage = 'ui_013';
    try {
      if (page.context === null) {
        throw new Error('Unable to access the application context.');
      }
      const documentPicker = new picker.DocumentViewPicker(page.context);
      const uris = await documentPicker.select({ maxSelectNumber: 1 });
      if (uris.length === 0) {
        return;
      }
      uri = uris[0];
      page.pendingExternalImportUri = uri;
      bytes = FileAccessActions.readFile(page, uri, 32 * 1024 * 1024, IndexStateHelpers.tr(page, 'ui_014'));
      const format = detectImportFormat(bytes);
      if (format === 'stratum') {
        page.pendingBackupUri = uri;
        page.backupAction = 'stratumImport';
        page.password = '';
        IndexStateHelpers.animateUiTransition(page, () => page.showPasswordDialog = true);
      } else if (format === 'unknown') {
        IndexStateHelpers.animateUiTransition(page, () => page.showImportMenu = true);
      } else {
        detectedFormat = format;
      }
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
      uri = '';
    } finally {
      bytes?.fill(0);
      page.isBackupBusy = false;
      page.busyMessage = '';
    }
    if (detectedFormat !== null) {
      await startExternalImport(page, uri, detectedFormat);
    }
  }

export async function startExternalImport(page: IndexPageContext, uri: string, format: ExternalImportFormat): Promise<void> {
    page.pendingExternalImportFormat = format;
    page.pendingExternalImportUri = uri;
    const option = EXTERNAL_IMPORT_OPTIONS.find((item) => item.format === format);
    if (option === undefined) {
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_015'));
      return;
    }
    if (option.passwordPolicy === 'always') {
      page.backupAction = 'externalImport';
      page.password = '';
      IndexStateHelpers.animateUiTransition(page, () => page.showPasswordDialog = true);
      return;
    }
    await runExternalImport(page, uri, format, '', option.passwordPolicy === 'maybe');
  }

export async function runExternalImport(page: IndexPageContext, uri: string, format: ExternalImportFormat, password: string,
    promptOnMissingPassword: boolean): Promise<void> {
    if (page.isBackupBusy || page.isIconPackBusy) {
      return;
    }
    if (uri.length === 0) {
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_016'));
      return;
    }
    page.isBackupBusy = true;
    page.busyMessage = 'reading_format';
    let bytes: Uint8Array | null = null;
    try {
      if (page.store === null) {
        throw new Error('The local data store is not ready yet.');
      }
      bytes = FileAccessActions.readFile(page, uri, 32 * 1024 * 1024, IndexStateHelpers.tr(page, 'ui_014'));
      const converted = await convertExternalBackup(format, bytes, password, page.context ?? undefined);
      const currentSecrets = new Set<string>(page.vault.authenticators.map((item) => item.secret));
      let newAccounts = 0;
      for (const item of converted.vault.authenticators) {
        if (!currentSecrets.has(item.secret)) {
          currentSecrets.add(item.secret);
          newAccounts++;
        }
      }
      await IndexStateHelpers.saveVault(page, mergeVaults(page.vault, converted.vault));
      page.selectedCategoryId = '';
      page.pendingExternalImportUri = '';
      const importedMessage =
        IndexStateHelpers.trCount(page, 'import_result', [newAccounts, converted.vault.authenticators.length - newAccounts],
          [newAccounts, converted.vault.authenticators.length - newAccounts]);
      const failuresMessage = converted.failures.length > 0
        ? IndexStateHelpers.trCount(page, 'import_failures', [converted.failures.length], [converted.failures.length, converted.failures.slice(0, 3).map((failure: string) => localizeErrorMessage(failure, IndexStateHelpers.language(page))).join(IndexStateHelpers.tr(page, 'failure_separator'))]) : '';
      IndexStateHelpers.showToast(page, `${importedMessage}${failuresMessage}`);
    } catch (error) {
      if (promptOnMissingPassword && error instanceof ImportPasswordRequiredError) {
        page.backupAction = 'externalImport';
        page.pendingExternalImportFormat = format;
        page.pendingExternalImportUri = uri;
        page.password = '';
        IndexStateHelpers.animateUiTransition(page, () => page.showPasswordDialog = true);
        if (password.length > 0) {
          IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
        }
      } else {
        IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
      }
    } finally {
      bytes?.fill(0);
      page.isBackupBusy = false;
      page.busyMessage = '';
    }
  }

export function openExportPasswordDialog(page: IndexPageContext): void {
    if (page.isBackupBusy || page.isIconPackBusy) {
      return;
    }
    page.backupAction = 'export';
    page.password = '';
    IndexStateHelpers.animateUiTransition(page, () => page.showPasswordDialog = true);
  }

export async function confirmPassword(page: IndexPageContext): Promise<void> {
    if (page.isBackupBusy || page.isIconPackBusy) {
      return;
    }
    if ((page.backupAction === 'export' || page.backupAction === 'externalImport') &&
      page.password.length === 0) {
      IndexStateHelpers.showToast(page, page.backupAction === 'externalImport'
        ? IndexStateHelpers.tr(page, 'ui_017') : IndexStateHelpers.tr(page, 'ui_018'));
      return;
    }
    const passwordValue = page.password;
    page.password = '';
    IndexStateHelpers.animateUiTransition(page, () => page.showPasswordDialog = false);
    if (page.backupAction === 'import') {
      await restoreFromBackup(page, passwordValue);
    } else if (page.backupAction === 'stratumImport') {
      await BackupActions.restoreStratumFile(page, passwordValue);
    } else if (page.backupAction === 'export') {
      await BackupActions.exportBackup(page, passwordValue);
    } else if (page.backupAction === 'externalImport') {
      await runExternalImport(page, page.pendingExternalImportUri, page.pendingExternalImportFormat,
        passwordValue, true);
    }
  }

export async function restoreFromBackup(page: IndexPageContext, passwordValue: string): Promise<void> {
    if (page.isBackupBusy || page.isIconPackBusy) {
      return;
    }
    page.isBackupBusy = true;
    page.busyMessage = 'ui_019';
    let bytes: Uint8Array | null = null;
    try {
      if (page.pendingBackupUri.length === 0) {
        throw new Error('Choose a backup file first.');
      }
      bytes = FileAccessActions.readFile(page, page.pendingBackupUri);
      page.pendingRestoreVault = await decryptFunBackup(bytes, passwordValue);
      IndexStateHelpers.animateUiTransition(page, () => page.showRestoreDialog = true);
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    } finally {
      bytes?.fill(0);
      page.isBackupBusy = false;
      page.busyMessage = '';
    }
  }
