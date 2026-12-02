import { AuthenticatorCategory, AuthenticatorRecord, categoryIdForName, computeOtp, copyAuthenticator, copyVault } from '../../model/otp';
import { isDefaultIconKey } from '../../model/iconresolver';
import { uiIcon } from './UiIcon';
import { SortOption } from '../shared/IndexTypes';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AccountActions from '../actions/AccountActions';
import { type IndexPageContext } from '../shared/IndexTypes';

export function countdownPercent(page: IndexPageContext, item: AuthenticatorRecord): number {
    if (item.type === 'HOTP') {
      return 100;
    }
    const period = AccountActions.countdownPeriod(page, item);
    return Math.max(0, Math.min(100, ((period - (page.nowSeconds % period)) / period) * 100));
  }

export function accountCode(page: IndexPageContext, item: AuthenticatorRecord): string {
    return computeOtp(item, page.nowSeconds);
  }

export function groupedCode(page: IndexPageContext, item: AuthenticatorRecord): string {
    const code = accountCode(page, item);
    if (page.codeGroupSize === 0) {
      return code;
    }
    const groupSize = page.codeGroupSize > 0 ? page.codeGroupSize :
      Math.ceil(code.length / (page.codeGroupSize === -2 ? 2 : 3));
    const groups: Array<string> = [];
    for (let index = 0; index < code.length; index += groupSize) {
      groups.push(code.substring(index, Math.min(index + groupSize, code.length)));
    }
    return groups.join(' ');
  }

export async function assignCategory(page: IndexPageContext, item: AuthenticatorRecord, categoryId: string): Promise<void> {
    const authenticators = page.vault.authenticators.map((current: AuthenticatorRecord) => {
      const copy = copyAuthenticator(current);
      if (copy.id === item.id) {
        copy.categoryId = categoryId;
      }
      return copy;
    });
    try {
      await IndexStateHelpers.saveVault(page, copyVault(page.vault, authenticators));
      IndexStateHelpers.animateUiTransition(page, () => page.categoryAssignmentId = '');
      IndexStateHelpers.animateUiTransition(page, () => page.accountMenuId = '');
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_049'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export async function createCategoryForAssignment(page: IndexPageContext, item: AuthenticatorRecord): Promise<void> {
    const name = page.assignmentCategoryName.trim();
    if (name.length === 0) {
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_007'));
      return;
    }
    if (page.vault.categories.some((category) => category.name.toLocaleLowerCase() === name.toLocaleLowerCase())) {
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_050'));
      return;
    }
    const category: AuthenticatorCategory = {
      id: categoryIdForName(name),
      name,
      ranking: page.vault.categories.length
    };
    const categories = page.vault.categories.concat([category]);
    const authenticators = page.vault.authenticators.map((current: AuthenticatorRecord) => {
      const copy = copyAuthenticator(current);
      if (copy.id === item.id) {
        copy.categoryId = category.id;
      }
      return copy;
    });
    try {
      await IndexStateHelpers.saveVault(page, copyVault(page.vault, authenticators, categories));
      page.assignmentCategoryName = '';
      IndexStateHelpers.animateUiTransition(page, () => page.categoryAssignmentId = '');
      IndexStateHelpers.showToast(page, IndexStateHelpers.tr(page, 'ui_051'));
    } catch (error) {
      IndexStateHelpers.showToast(page, AccountActions.errorMessage(page, error));
    }
  }

export function sortOptions(page: IndexPageContext): Array<SortOption> {
    return [
      { mode: 'az', label: IndexStateHelpers.tr(page, 'ui_052') },
      { mode: 'za', label: IndexStateHelpers.tr(page, 'ui_053') },
      { mode: 'mostCopied', label: IndexStateHelpers.tr(page, 'ui_054') },
      { mode: 'leastCopied', label: IndexStateHelpers.tr(page, 'ui_055') },
      { mode: 'custom', label: IndexStateHelpers.tr(page, 'ui_056') }
    ];
  }

export function isCustomSortMode(page: IndexPageContext): boolean {
    return page.sortMode === 'custom';
  }

export function viewModeLabel(page: IndexPageContext): string {
    switch (page.viewMode) {
      case 'compact':
        return IndexStateHelpers.tr(page, 'ui_057');
      case 'tile':
        return IndexStateHelpers.tr(page, 'ui_058');
      default:
        return IndexStateHelpers.tr(page, 'ui_059');
    }
  }

export function codeGroupLabel(page: IndexPageContext): string {
    switch (page.codeGroupSize) {
      case 0:
        return IndexStateHelpers.tr(page, 'ui_060');
      case 2:
        return IndexStateHelpers.tr(page, 'ui_061');
      case 4:
        return IndexStateHelpers.tr(page, 'ui_062');
      case -2:
        return IndexStateHelpers.tr(page, 'ui_063');
      case -3:
        return IndexStateHelpers.tr(page, 'ui_064');
      default:
        return IndexStateHelpers.tr(page, 'ui_065');
    }
  }

export function nextCodeGroupSize(page: IndexPageContext): number {
    switch (page.codeGroupSize) {
      case 0:
        return 2;
      case 2:
        return 3;
      case 3:
        return 4;
      case 4:
        return -2;
      case -2:
        return -3;
      default:
        return 0;
    }
  }

@Builder
export function header(page: IndexPageContext) {
    Row({ space: 12 }) {
      if (page.searchVisible) {
        TextInput({ placeholder: IndexStateHelpers.tr(page, 'ui_066'), text: page.searchText })
          .layoutWeight(1)
          .fontSize(18)
          .backgroundColor('transparent')
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .transition(IndexStateHelpers.fadeTransition(page))
          .onChange((value: string) => page.searchText = value);
        Button() {
          uiIcon('mdi-close.svg', 24, () => IndexStateHelpers.primaryTextColor(page));
        }
          .width(40)
          .height(40)
          .padding(0)
          .backgroundColor('transparent')
          .accessibilityText(IndexStateHelpers.tr(page, 'ui_067'))
          .transition(IndexStateHelpers.fadeTransition(page))
          .onClick(() => closeSearch(page));
      } else {
        Text(IndexStateHelpers.titleForCategory(page))
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(IndexStateHelpers.primaryTextColor(page))
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .transition(IndexStateHelpers.fadeTransition(page));
        Button() {
          Image($rawfile('search.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.primaryColor(page))
            .supportSvg2(true);
        }
          .width(40)
          .height(40)
          .backgroundColor('transparent')
          .accessibilityText(IndexStateHelpers.tr(page, 'search_accessibility'))
          .transition(IndexStateHelpers.fadeTransition(page))
          .onClick(() => {
            IndexStateHelpers.animateUiTransition(page, () => page.searchVisible = true);
            page.searchText = '';
          });
        Button() {
          Image($rawfile('filter.svg'))
            .width(24)
            .height(24)
            .fillColor(IndexStateHelpers.iconTealColor(page))
            .supportSvg2(true);
        }
          .width(40)
          .height(40)
          .backgroundColor('transparent')
          .accessibilityText(IndexStateHelpers.tr(page, 'sort_accessibility'))
          .onClick(() => IndexStateHelpers.animateUiTransition(page, () => page.showSortMenu = true));
      }
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 8 })
    .backgroundColor(IndexStateHelpers.surfaceColor(page));
  }

export function closeSearch(page: IndexPageContext): void {
    IndexStateHelpers.animateUiTransition(page, () => page.searchVisible = false);
    page.searchText = '';
  }

@Builder
export function authenticatorIcon(page: IndexPageContext, item: AuthenticatorRecord, size: number) {
    if (IndexStateHelpers.customIconSource(page, item.icon).length > 0) {
      Image(IndexStateHelpers.customIconSource(page, item.icon))
        .width(size)
        .height(size);
    } else if (item.icon.length > 0 && !item.icon.startsWith('@') && !isDefaultIconKey(item.icon)) {
      Text(item.icon.substring(0, 1).toUpperCase())
        .fontSize(size * 0.65)
        .fontWeight(FontWeight.Medium)
        .fontColor(IndexStateHelpers.primaryTextColor(page));
    } else {
      Image(IndexStateHelpers.defaultIconSource(page, IndexStateHelpers.defaultIconKey(page, item)))
        .width(size)
        .height(size);
    }
  }
