import { picker } from '@kit.CoreFileKit';
import { emptyVault, exportOtpUriList, mergeVaults, utf8Bytes } from '../../model/otp';
import { decryptAuthPro, encryptFunBackup } from '../../model/backup';
import { LocalizedUiError } from '../shared/IndexTypes';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AccountActions from './AccountActions';
import * as FileAccessActions from './FileAccessActions';
import { type IndexPageContext } from '../shared/IndexTypes';

export async function restoreStratumFile(page: IndexPageContext, passwordValue: string): Promise<void> {
    if (page.isBackupBusy || page.isIconPackBusy) {
      return;
    }
    page.isBackupBusy = true;
    page.busyMessage = 'ui_020';
    let bytes: Uint8Array | null = null;
    try {
      if (page.pendingBackupUri.length === 0) {
        throw new Error('Choose a Stratum backup file first.');
      }
      bytes = FileAccessActions.readFile(page, page.pendingBackupUri, 16 * 1024 * 1024, IndexStateHelpers.tr(page, 'ui_021'));
      page.pendingRestoreVault = await decryptAuthPro(bytes, passwordValue);
      IndexStateHelpers.animateUiTransition(page, () => page.showRestoreDialog = true);
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    } finally {
      bytes?.fill(0);
      page.isBackupBusy = false;
      page.busyMessage = '';
    }
  }

export async function acceptRestore(page: IndexPageContext): Promise<void> {
    if (page.isBackupBusy || page.isIconPackBusy) {
      return;
    }
    page.isBackupBusy = true;
    page.busyMessage = 'ui_022';
    try {
      const merged = mergeVaults(page.vault, page.pendingRestoreVault);
      await IndexStateHelpers.saveVault(page, merged);
      page.selectedCategoryId = '';
      IndexStateHelpers.animateUiTransition(page, () => page.showRestoreDialog = false);
      page.pendingRestoreVault = emptyVault();
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_023'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    } finally {
      page.isBackupBusy = false;
      page.busyMessage = '';
    }
  }

export function cancelRestore(page: IndexPageContext): void {
    IndexStateHelpers.animateUiTransition(page, () => page.showRestoreDialog = false);
    page.pendingRestoreVault = emptyVault();
  }

export async function exportBackup(page: IndexPageContext, passwordValue: string): Promise<void> {
    if (page.isBackupBusy || page.isIconPackBusy) {
      return;
    }
    page.isBackupBusy = true;
    page.busyMessage = 'ui_024';
    let bytes: Uint8Array | null = null;
    try {
      if (page.context === null) {
        throw new Error('Unable to access the application context.');
      }
      bytes = await encryptFunBackup(page.vault, passwordValue);
      const documentPicker = new picker.DocumentViewPicker(page.context);
      const uris = await documentPicker.save({
        newFileNames: ['fun-authenticator-backup.funbackup'],
        fileSuffixChoices: [IndexStateHelpers.tr(page, 'backup_file_label')]
      });
      if (uris.length === 0) {
        return;
      }
      FileAccessActions.writeFile(page, uris[0], bytes);
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_025'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    } finally {
      bytes?.fill(0);
      page.isBackupBusy = false;
      page.busyMessage = '';
    }
  }

export async function exportUrlList(page: IndexPageContext): Promise<void> {
    if (page.isBackupBusy || page.isIconPackBusy) {
      return;
    }
    IndexStateHelpers.animateUiTransition(page, () => page.showUrlExportWarning = false);
    page.isBackupBusy = true;
    page.busyMessage = 'ui_026';
    let bytes: Uint8Array | null = null;
    try {
      if (page.context === null) {
        throw new Error('Unable to access the application context.');
      }
      bytes = utf8Bytes(exportOtpUriList(page.vault.authenticators));
      if (bytes.length > 32 * 1024 * 1024) {
        throw new LocalizedUiError(IndexStateHelpers.tr(page, 'ui_027'));
      }
      const documentPicker = new picker.DocumentViewPicker(page.context);
      const uris = await documentPicker.save({
        newFileNames: ['authenticator-urls.txt'],
        fileSuffixChoices: [IndexStateHelpers.tr(page, 'ui_028')]
      });
      if (uris.length === 0) {
        return;
      }
      FileAccessActions.writeFile(page, uris[0], bytes);
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_029'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    } finally {
      bytes?.fill(0);
      page.isBackupBusy = false;
      page.busyMessage = '';
    }
  }
