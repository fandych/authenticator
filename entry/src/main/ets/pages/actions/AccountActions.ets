import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import { AuthenticatorRecord, copyAuthenticator, copyVault } from '../../model/otp';
import { localizeErrorMessage } from '../../model/messages';
import { ErrorDetails, LocalizedUiError } from '../shared/IndexTypes';
import { type IndexPageContext } from '../shared/IndexTypes';

export async function openSourceRepository(page: IndexPageContext): Promise<void> {
    try {
      if (page.context === null) {
        throw new Error('Unable to access the application context.');
      }
      await page.context.startAbility({
        action: 'ohos.want.action.viewData',
        uri: 'https://github.com/fandych/authenticator'
      });
    } catch (error) {
      IndexStateHelpers.showToast(page, errorMessage(page, error));
    }
  }

export function requestDelete(page: IndexPageContext, item: AuthenticatorRecord): void {
    page.pendingDeleteId = item.id;
    IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = '');
    IndexStateHelpers.animateUiTransition(page, () => page.showDeleteDialog = true);
  }

export async function confirmDelete(page: IndexPageContext): Promise<void> {
    try {
      const authenticators: Array<AuthenticatorRecord> = [];
      for (const item of page.vault.authenticators) {
        if (item.id !== page.pendingDeleteId) {
          const copy = copyAuthenticator(item);
          copy.ranking = authenticators.length;
          authenticators.push(copy);
        }
      }
      await IndexStateHelpers.saveVault(page, copyVault(page.vault, authenticators));
      IndexStateHelpers.animateUiTransition(page, () => page.showDeleteDialog = false);
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_045'));
    } catch (error) {
      IndexStateHelpers.showToast(page, errorMessage(page, error));
    }
  }

export function newMigrationAccountCount(page: IndexPageContext): number {
    let count = 0;
    for (const item of page.pendingMigrationAccounts) {
      if (!page.vault.authenticators.some((existing) => existing.secret === item.secret)) {
        count++;
      }
    }
    return count;
  }

export async function acceptMigration(page: IndexPageContext): Promise<void> {
    try {
      const records: Array<AuthenticatorRecord> = [];
      const knownSecrets = new Set<string>();
      for (const item of page.vault.authenticators) {
        const copy = copyAuthenticator(item);
        records.push(copy);
        knownSecrets.add(copy.secret);
      }
      let added = 0;
      for (const item of page.pendingMigrationAccounts) {
        if (!knownSecrets.has(item.secret)) {
          const copy = copyAuthenticator(item);
          copy.ranking = records.length;
          records.push(copy);
          knownSecrets.add(copy.secret);
          added++;
        }
      }
      if (added === 0) {
        IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_046'));
      } else {
        await IndexStateHelpers.saveVault(page, copyVault(page.vault, records));
        IndexStateHelpers.showToast(page, IndexStateHelpers.trCount(page, 'migration_imported', [added], [added]));
      }
      IndexStateHelpers.animateUiTransition(page, () => page.showMigrationDialog = false);
      IndexStateHelpers.animateUiTransition(page, () => page.showEditor = false);
      page.pendingMigrationAccounts = [];
    } catch (error) {
      IndexStateHelpers.showToast(page, errorMessage(page, error));
    }
  }

export function cancelMigration(page: IndexPageContext): void {
    IndexStateHelpers.animateUiTransition(page, () => page.showMigrationDialog = false);
    page.pendingMigrationAccounts = [];
  }

export function errorMessage(page: IndexPageContext, error: Object): string {
    if (error instanceof LocalizedUiError) {
      return error.message;
    }
    if (error instanceof SyntaxError) {
      return IndexStateHelpers.tr(page, 'ui_047');
    }
    const details = error as ErrorDetails;
    const message = details?.message;
    const localized = typeof message === 'string' && message.length > 0
      ? localizeErrorMessage(message, IndexStateHelpers.language(page)) : IndexStateHelpers.tr(page, 'ui_048');
    if (typeof details?.code === 'number' && Number.isFinite(details.code)) {
      return IndexStateHelpers.tr(page, 'error_code', [localized, details.code]);
    }
    return localized;
  }

export function countdownPeriod(page: IndexPageContext, item: AuthenticatorRecord): number {
    if (item.type === 'mOTP') {
      return 30;
    }
    if (item.type === 'Steam' || item.type === 'Yandex') {
      return 30;
    }
    return item.period;
  }
