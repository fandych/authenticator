import { HdsNavigationTitleBarOptions, ScrollEffectType, hdsMaterial } from '@kit.UIDesignKit';
import * as IndexStateHelpers from './IndexStateHelpers';
import { type IndexPageContext } from './IndexTypes';

export function navigationTitle(page: IndexPageContext): string {
  if (page.showGuide) {
    return IndexStateHelpers.tr(page, 'ui_075');
  }
  if (page.selectedTabIndex === 0) {
    return IndexStateHelpers.titleForCategory(page);
  }
  switch (page.settingsPage) {
    case 'categories':
      return IndexStateHelpers.tr(page, 'ui_081');
    case 'backup':
      return IndexStateHelpers.tr(page, 'ui_080');
    case 'icons':
      return IndexStateHelpers.tr(page, 'ui_034');
    case 'about':
      return IndexStateHelpers.tr(page, 'about_title');
    case 'theme':
      return IndexStateHelpers.tr(page, 'ui_110');
    case 'code-group':
      return IndexStateHelpers.tr(page, 'ui_115');
    case 'card-style':
      return IndexStateHelpers.tr(page, 'card_style');
    default:
      return IndexStateHelpers.tr(page, 'ui_082');
  }
}

export function titleBarOptions(page: IndexPageContext): HdsNavigationTitleBarOptions {
  const isHome: boolean = page.selectedTabIndex === 0 && !page.showGuide;
  return {
    content: {
      title: {
        mainTitle: navigationTitle(page)
      },
      menu: isHome ? {
        value: [
          {
            content: {
              icon: $rawfile('mdi-plus.svg'),
              label: IndexStateHelpers.tr(page, 'ui_078'),
              action: () => IndexStateHelpers.animateUiTransition(page, () => page.showAddMenu = true)
            }
          },
          {
            content: {
              icon: $rawfile('filter.svg'),
              label: IndexStateHelpers.tr(page, 'sort_accessibility'),
              action: () => IndexStateHelpers.animateUiTransition(page, () => page.showSortMenu = true)
            }
          }
        ]
      } : undefined,
      backIcon: page.showGuide || (!isHome && page.settingsPage !== 'main') ? {
        icon: $rawfile('mdi-arrow-left.svg'),
        label: IndexStateHelpers.tr(page, 'ui_103'),
        action: () => IndexStateHelpers.animateUiTransition(page, () => {
          if (page.showGuide) {
            page.showGuide = false;
          } else {
            page.settingsPage = 'main';
          }
        })
      } : undefined
    },
    style: {
      originalStyle: isHome ? {
        backgroundStyle: { backgroundColor: IndexStateHelpers.pageColor(page) },
        contentStyle: {
          titleStyle: { mainTitleColor: IndexStateHelpers.primaryTextColor(page) },
          menuStyle: { iconColor: IndexStateHelpers.primaryTextColor(page) }
        }
      } : undefined,
      scrollEffectStyle: isHome ? {
        contentStyle: {
          titleStyle: { mainTitleColor: IndexStateHelpers.primaryTextColor(page) },
          menuStyle: { iconColor: IndexStateHelpers.primaryTextColor(page) }
        }
      } : undefined,
      scrollEffectOpts: isHome ? {
        enableScrollEffect: true,
        scrollEffectType: ScrollEffectType.GRADUAL_BLUR
      } : undefined,
      systemMaterialEffect: {
        materialType: hdsMaterial.MaterialType.IMMERSIVE,
        materialLevel: hdsMaterial.MaterialLevel.GENTLE
      }
    }
  };
}
