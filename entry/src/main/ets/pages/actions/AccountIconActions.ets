import { picker } from '@kit.CoreFileKit';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import { AuthenticatorRecord, copyAuthenticator, copyVault } from '../../model/otp';
import { IconPackEntry } from '../../model/iconpack';
import { isDefaultIconKey } from '../../model/iconresolver';
import * as AccountActions from './AccountActions';
import * as FileAccessActions from './FileAccessActions';
import { type IndexPageContext } from '../shared/IndexTypes';

export function openIconPicker(page: IndexPageContext, item: AuthenticatorRecord): void {
    page.iconPickerAuthenticatorId = item.id;
    page.selectedIconPackName = '';
    page.iconSearchText = '';
    IndexStateHelpers.animateUiTransition(page, () => page.showIconPicker = true);
  }

export function selectedIconEntries(page: IndexPageContext): Array<IconPackEntry> {
    const pack = page.iconPacks.find((item) => item.name === page.selectedIconPackName);
    const query = page.iconSearchText.trim().toLocaleLowerCase();
    return pack === undefined ? [] : pack.icons.filter((item) =>
      query.length === 0 || item.name.toLocaleLowerCase().includes(query));
  }

export function iconImageSource(page: IndexPageContext, data: string): string {
    const subtype = data.startsWith('iVBORw0KGgo') ? 'png' :
      data.startsWith('/9j/') ? 'jpeg' :
      data.startsWith('UklGR') ? 'webp' :
        data.startsWith('Qk') ? 'bmp' :
          data.startsWith('AAAAAGZ0eXB') || data.startsWith('AAAAGGZ0eXB') ? 'heif' : '';
    if (subtype.length === 0) {
      throw new Error('The selected file is not a supported image.');
    }
    return `data:image/${subtype};base64,${data}`;
  }

export async function assignDefaultIcon(page: IndexPageContext, iconKey: string): Promise<void> {
    if (!isDefaultIconKey(iconKey)) {
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_039'));
      return;
    }
    await saveAccountIcon(page, iconKey);
  }

export async function assignCustomIcon(page: IndexPageContext, data: string): Promise<void> {
    await saveAccountIcon(page, `@${IndexStateHelpers.customIconId(page, data)}`, data);
  }

export async function saveAccountIcon(page: IndexPageContext, iconValue: string, customIconData?: string,
    successMessage: string = IndexStateHelpers.tr(page, 'ui_040')): Promise<void> {
    try {
      const item = page.vault.authenticators.find((current) =>
        current.id === page.iconPickerAuthenticatorId);
      if (item === undefined) {
        throw new Error('The selected authenticator no longer exists.');
      }
      const authenticators = page.vault.authenticators.map((current) => {
        const copy = copyAuthenticator(current);
        if (copy.id === item.id) {
          copy.icon = iconValue;
        }
        return copy;
      });
      const updated = copyVault(page.vault, authenticators);
      if (customIconData !== undefined) {
        const id = iconValue.substring(1);
        if (!updated.customIcons.some((icon) => icon.id === id)) {
          updated.customIcons.push({ id, data: customIconData });
        }
      }
      await IndexStateHelpers.saveVault(page, updated);
      IndexStateHelpers.animateUiTransition(page, () => page.showIconPicker = false);
      page.iconPickerAuthenticatorId = '';
      IndexStateHelpers.showToast(page, successMessage);
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export async function resetAccountIcon(page: IndexPageContext): Promise<void> {
    await saveAccountIcon(page, '', undefined, IndexStateHelpers.tr(page, 'ui_041'));
  }

export async function importCustomIconForAccount(page: IndexPageContext): Promise<void> {
    if (page.isIconPackBusy || page.isBackupBusy) {
      return;
    }
    page.isIconPackBusy = true;
    page.busyMessage = 'ui_042';
    try {
      if (page.context === null) {
        throw new Error('Unable to access the application context.');
      }
      const documentPicker = new picker.DocumentViewPicker(page.context);
      const uris = await documentPicker.select({
        fileSuffixFilters: ['png', 'jpg', 'jpeg', 'webp', 'bmp'],
        maxSelectNumber: 1
      });
      if (uris.length === 0) {
        return;
      }
      page.busyMessage = 'ui_043';
      const bytes = FileAccessActions.readFile(page, uris[0], 10 * 1024 * 1024, IndexStateHelpers.tr(page, 'ui_044'));
      try {
        const data = page.base64Helper.encodeToStringSync(bytes);
        iconImageSource(page, data);
        await assignCustomIcon(page, data);
      } finally {
        bytes.fill(0);
      }
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    } finally {
      page.isIconPackBusy = false;
      page.busyMessage = '';
    }
  }
