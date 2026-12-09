import { pasteboard } from '@kit.BasicServicesKit';
import { scanBarcode, scanCore } from '@kit.ScanKit';
import { AuthenticatorCategory, AuthenticatorPatch, AuthenticatorRecord, AuthenticatorType, categoryIdForName, computeOtp, copyAuthenticator, copyVault, createAuthenticator, parseOtpUri, patchAuthenticator, rankCategories, reorderCategories, validateAuthenticator, VaultData } from '../../model/otp';
import { parseGoogleMigrationUri } from '../../model/migration';
import { ThemeMode } from '../../model/store';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AuthenticatorPresentation from '../components/AuthenticatorDisplay';
import * as AccountActions from './AccountActions';
import { type IndexPageContext } from '../shared/IndexTypes';

export function openNewEditor(page: IndexPageContext, type: AuthenticatorType = 'TOTP'): void {
    page.editingId = '';
    page.editor = createAuthenticator(type);
    page.digitsText = String(page.editor.digits);
    page.periodText = String(page.editor.period);
    page.counterText = String(page.editor.counter);
    page.uriText = '';
    IndexStateHelpers.animatePageTransition(page, () => {
      page.showAdvancedOptions = false;
      page.showTypeOptions = false;
      page.showEditor = true;
    });
  }

export function openUriEditor(page: IndexPageContext): void {
    page.uriText = '';
    IndexStateHelpers.animateUiTransition(page, () => page.showUriEditor = true);
  }

export function openGuide(page: IndexPageContext): void {
    IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = false);
    IndexStateHelpers.animatePageTransition(page, () => {
      page.showGuide = true;
    });
  }

export function openEditEditor(page: IndexPageContext, item: AuthenticatorRecord): void {
    page.editingId = item.id;
    page.editor = copyAuthenticator(item);
    page.digitsText = String(item.digits);
    page.periodText = String(item.period);
    page.counterText = String(item.counter);
    page.uriText = '';
    IndexStateHelpers.animatePageTransition(page, () => {
      page.showAdvancedOptions = false;
      page.showTypeOptions = false;
      page.showEditor = true;
    });
  }

export function setEditor(page: IndexPageContext, patch: AuthenticatorPatch): void {
    page.editor = patchAuthenticator(page.editor, patch);
  }

export async function saveAuthenticator(page: IndexPageContext): Promise<void> {
    try {
      const candidate = copyAuthenticator(page.editor);
      candidate.digits = Number(page.digitsText);
      candidate.period = Number(page.periodText);
      candidate.counter = Number(page.counterText);
      candidate.ranking = page.editingId.length === 0 ? page.vault.authenticators.length : page.editor.ranking;
      const validated = validateAuthenticator(candidate);
      const records: Array<AuthenticatorRecord> = [];
      let replaced = false;
      for (const item of page.vault.authenticators) {
        if (page.editingId.length > 0 && item.id === page.editingId) {
          records.push(validated);
          replaced = true;
        } else {
          records.push(copyAuthenticator(item));
        }
      }
      if (!replaced) {
        records.push(validated);
      }
      await IndexStateHelpers.saveVault(page, copyVault(page.vault, records));
      IndexStateHelpers.animatePageTransition(page, () => page.showEditor = false);
      IndexStateHelpers.showToast(page, page.editingId.length === 0 ? IndexStateHelpers.tr(page, 'ui_003') : IndexStateHelpers.tr(page, 'ui_004'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export async function copyCode(page: IndexPageContext, item: AuthenticatorRecord): Promise<void> {
    try {
      const code = computeOtp(item, page.nowSeconds);
      const data = pasteboard.createData('text/plain', code);
      await pasteboard.getSystemPasteboard().setData(data);
      const updated: Array<AuthenticatorRecord> = [];
      for (const current of page.vault.authenticators) {
        const copy = copyAuthenticator(current);
        if (current.id === item.id) {
          copy.copyCount++;
          if (item.type === 'HOTP') {
            copy.counter++;
          }
        }
        updated.push(copy);
      }
      await IndexStateHelpers.saveVault(page, copyVault(page.vault, updated));
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_005'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export async function moveAuthenticator(page: IndexPageContext, item: AuthenticatorRecord, direction: number): Promise<void> {
    if (page.lockOrdering) {
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_006'));
      return;
    }
    if (page.sortMode !== 'custom') {
      await IndexStateHelpers.saveAppPreferences(page, page.viewMode, 'custom');
      if (!AuthenticatorPresentation.isCustomSortMode(page)) {
        return;
      }
    }
    const ordered = page.vault.authenticators.slice().sort((left, right) => left.ranking - right.ranking);
    const index = ordered.findIndex((current) => current.id === item.id);
    const destination = index + direction;
    if (index < 0 || destination < 0 || destination >= ordered.length) {
      return;
    }
    const current = ordered[index];
    ordered[index] = ordered[destination];
    ordered[destination] = current;
    const ranked: Array<AuthenticatorRecord> = [];
    for (let rank = 0; rank < ordered.length; rank++) {
      const entry = copyAuthenticator(ordered[rank]);
      entry.ranking = rank;
      ranked.push(entry);
    }
    try {
      await IndexStateHelpers.saveVault(page, copyVault(page.vault, ranked));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export async function createCategory(page: IndexPageContext): Promise<void> {
    const name = page.categoryName.trim();
    if (name.length === 0) {
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_007'));
      return;
    }
    const category: AuthenticatorCategory = {
      id: categoryIdForName(name),
      name,
      ranking: page.vault.categories.length
    };
    try {
      const categories = page.vault.categories.slice();
      categories.push(category);
      await IndexStateHelpers.saveVault(page,
        copyVault(page.vault, page.vault.authenticators, rankCategories(categories)));
      page.categoryName = '';
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_008'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export function reorderCategory(page: IndexPageContext, fromIndex: number, toIndex: number): void {
    const sourceCategories = page.vault.categories;
    const categories = reorderCategories(sourceCategories, fromIndex, toIndex);
    if (categories.every((category: AuthenticatorCategory, index: number) =>
      category.id === sourceCategories[index]?.id)) {
      return;
    }

    const previousVault = copyVault(page.vault, page.vault.authenticators, sourceCategories.slice());
    sourceCategories.splice(0, sourceCategories.length);
    for (const category of categories) {
      sourceCategories.push(category);
    }
    const reorderedVault = copyVault(page.vault, page.vault.authenticators, rankCategories(sourceCategories));
    page.vault = reorderedVault;
    persistCategoryOrder(page, reorderedVault, previousVault);
  }

async function persistCategoryOrder(
  page: IndexPageContext,
  reorderedVault: VaultData,
  previousVault: VaultData
): Promise<void> {
    try {
      if (page.store === null) {
        throw new Error('The local data store is not ready yet.');
      }
      const savedVault = await page.store.save(reorderedVault);
      if (page.vault === reorderedVault) {
        page.vault = savedVault;
      }
    } catch (error) {
      if (page.vault === reorderedVault) {
        page.vault = previousVault;
      }
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export async function removeCategory(page: IndexPageContext, categoryId: string): Promise<void> {
    const categories = rankCategories(page.vault.categories.filter((item) => item.id !== categoryId));
    const authenticators: Array<AuthenticatorRecord> = [];
    for (const item of page.vault.authenticators) {
      const copy = copyAuthenticator(item);
      if (copy.categoryId === categoryId) {
        copy.categoryId = '';
      }
      authenticators.push(copy);
    }
    try {
      await IndexStateHelpers.saveVault(page, copyVault(page.vault, authenticators, categories));
      if (page.selectedCategoryId === categoryId) {
        page.selectedCategoryId = '';
      }
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_009'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export async function setTheme(page: IndexPageContext, mode: ThemeMode): Promise<void> {
    try {
      if (page.store === null) {
        throw new Error('The local data store is not ready yet.');
      }
      await page.store.saveThemeMode(mode);
      IndexStateHelpers.applyTheme(page, mode);
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export async function scanOtpUri(page: IndexPageContext): Promise<void> {
    try {
      if (page.context === null) {
        throw new Error('Unable to access the application context.');
      }
      const result = await scanBarcode.startScanForResult(page.context, {
        scanTypes: [scanCore.ScanType.QR_CODE],
        enableAlbum: true
      });
      applyOtpUri(page, result.originalValue);
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export function parseOtpUriField(page: IndexPageContext): void {
    applyOtpUri(page, page.uriText);
  }

export function applyOtpUri(page: IndexPageContext, uri: string): void {
    try {
      const trimmedUri = uri.trim();
      if (trimmedUri.toLowerCase().startsWith('otpauth-migration://')) {
        page.pendingMigrationAccounts = parseGoogleMigrationUri(trimmedUri);
        page.uriText = '';
        IndexStateHelpers.animateUiTransition(page, () => {
          page.showUriEditor = false;
          page.showMigrationDialog = true;
        });
        return;
      }
      const parsed = parseOtpUri(trimmedUri);
      page.editor = parsed.authenticator;
      page.digitsText = String(parsed.authenticator.digits);
      page.periodText = String(parsed.authenticator.period);
      page.counterText = String(parsed.authenticator.counter);
      page.editingId = '';
      page.uriText = '';
      IndexStateHelpers.animateUiTransition(page, () => page.showUriEditor = false);
      IndexStateHelpers.animatePageTransition(page, () => {
        page.showAdvancedOptions = false;
        page.showTypeOptions = false;
        page.showEditor = true;
      });
      IndexStateHelpers.showToast(page, parsed.pinRequiredLength > 0
        ? IndexStateHelpers.tr(page, 'pin_required', [parsed.pinRequiredLength])
        : IndexStateHelpers.tr(page, 'ui_010'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }
