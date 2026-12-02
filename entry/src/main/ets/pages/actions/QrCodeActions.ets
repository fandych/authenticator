import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import { pasteboard } from '@kit.BasicServicesKit';
import { AuthenticatorRecord, authenticatorUri } from '../../model/otp';
import * as AccountActions from './AccountActions';
import { type IndexPageContext } from '../shared/IndexTypes';

export function openQrCode(page: IndexPageContext, item: AuthenticatorRecord): void {
    try {
      page.qrUri = authenticatorUri(item);
      IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = '');
      IndexStateHelpers.animateUiTransition(page, () => page.showQrCodeDialog = true);
    } catch (error) {
      IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = '');
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export function closeQrCode(page: IndexPageContext): void {
    IndexStateHelpers.animateUiTransition(page, () => page.showQrCopyWarning = false);
    IndexStateHelpers.animateUiTransition(page, () => page.showQrCodeDialog = false);
    page.qrUri = '';
  }

export async function copyQrUri(page: IndexPageContext): Promise<void> {
    try {
      const data = pasteboard.createData('text/plain', page.qrUri);
      await pasteboard.getSystemPasteboard().setData(data);
      IndexStateHelpers.animateUiTransition(page, () => page.showQrCopyWarning = false);
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_038'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }
