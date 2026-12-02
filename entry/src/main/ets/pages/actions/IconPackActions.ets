import { picker } from '@kit.CoreFileKit';
import { IconPack, parseStratumIconPack } from '../../model/iconpack';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AccountActions from './AccountActions';
import * as FileAccessActions from './FileAccessActions';
import { type IndexPageContext } from '../shared/IndexTypes';

export async function importIconPack(page: IndexPageContext): Promise<void> {
    if (page.isIconPackBusy || page.isBackupBusy) {
      return;
    }
    page.isIconPackBusy = true;
    page.busyMessage = 'ui_032';
    try {
      if (page.context === null || page.store === null) {
        throw new Error('The application is not ready to import an icon pack.');
      }
      const documentPicker = new picker.DocumentViewPicker(page.context);
      const uris = await documentPicker.select({ maxSelectNumber: 1 });
      if (uris.length === 0) {
        return;
      }
      page.busyMessage = 'ui_033';
      const bytes = FileAccessActions.readFile(page, uris[0], 32 * 1024 * 1024, IndexStateHelpers.tr(page, 'ui_034'));
      let pack: IconPack;
      try {
        pack = parseStratumIconPack(bytes);
      } finally {
        bytes.fill(0);
      }
      const updated = page.iconPacks.filter((item) =>
        item.name.toLocaleLowerCase() !== pack.name.toLocaleLowerCase());
      updated.push(pack);
      await page.store.saveIconPacks(updated);
      page.iconPacks = updated;
      IndexStateHelpers.showToast(page, IndexStateHelpers.trCount(page, 'icons_imported', [pack.icons.length], [pack.icons.length]));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    } finally {
      page.isIconPackBusy = false;
      page.busyMessage = '';
    }
  }

export function requestIconPackDelete(page: IndexPageContext, packName: string): void {
    page.pendingIconPackDeleteName = packName;
    IndexStateHelpers.animateUiTransition(page, () => page.showIconPackDeleteDialog = true);
  }

export async function confirmIconPackDelete(page: IndexPageContext): Promise<void> {
    if (page.isIconPackBusy || page.isBackupBusy) {
      return;
    }
    if (page.store === null) {
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_035'));
      return;
    }
    page.isIconPackBusy = true;
    page.busyMessage = 'ui_036';
    try {
      const updated = page.iconPacks.filter((item) => item.name !== page.pendingIconPackDeleteName);
      await page.store.saveIconPacks(updated);
      page.iconPacks = updated;
      IndexStateHelpers.animateUiTransition(page, () => page.showIconPackDeleteDialog = false);
      page.pendingIconPackDeleteName = '';
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_037'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    } finally {
      page.isIconPackBusy = false;
      page.busyMessage = '';
    }
  }

export async function openIconPackWebsite(page: IndexPageContext, url: string = 'https://stratumauth.com/icon-packs'): Promise<void> {
    try {
      if (page.context === null) {
        throw new Error('Unable to access the application context.');
      }
      if (!url.startsWith('https://') && !url.startsWith('http://')) {
        throw new Error('This icon-pack source is not a valid web address.');
      }
      await page.context.startAbility({ action: 'ohos.want.action.viewData', uri: url });
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export async function openPrivacyPolicy(page: IndexPageContext): Promise<void> {
    try {
      if (page.context === null) {
        throw new Error('Unable to access the application context.');
      }
      await page.context.startAbility({
        action: 'ohos.want.action.viewData',
        uri: 'https://agreement-drcn.hispace.dbankcloud.cn/index.html?lang=zh&agreementId=2092872494661817600'
      });
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }
