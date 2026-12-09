import { describe, it, expect } from '@ohos/hypium';
import abilityDelegatorRegistry from '@ohos.app.ability.abilityDelegatorRegistry';
import { resourceManager } from '@kit.LocalizationKit';
import { ConfigurationConstant } from '@kit.AbilityKit';
import { countResourceName, formatLocalizedText, languageForLocale } from '../../../main/ets/pages/Localization';
import EntryAbility from '../../../main/ets/entryability/EntryAbility';
import { resolveCardLayout, resolveCardSize, resolveThemeMode } from '../../../main/ets/model/store';
import { formatGroupedCode } from '../../../main/ets/pages/components/AuthenticatorDisplay';
import { showBottomTabs } from '../../../main/ets/pages/shared/IndexStateHelpers';
import { pageBackgroundColor, statusBarDimming, statusBarProperties } from '../../../main/ets/pages/shared/SystemAppearance';

function luminance(color: string): number {
  const channels: Array<number> = [
    parseInt(color.substring(1, 3), 16) / 255,
    parseInt(color.substring(3, 5), 16) / 255,
    parseInt(color.substring(5, 7), 16) / 255
  ].map((value: number) => value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4));
  return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2];
}

function contrastRatio(background: string, foreground: string): number {
  const first = luminance(background);
  const second = luminance(foreground);
  return (Math.max(first, second) + 0.05) / (Math.min(first, second) + 0.05);
}

function countText(resources: resourceManager.ResourceManager, language: 'zh' | 'en', name: string,
  counts: Array<number>, values: Array<string | number>): string {
  return formatLocalizedText(resources.getStringByNameSync(countResourceName(name, language, counts)), values);
}

export default function localizationTest(): void {
  describe('UiLocalization', () => {
    it('matches status bars to page backgrounds with readable content', 0, () => {
      for (const darkMode of [false, true]) {
        const properties = statusBarProperties(darkMode);
        const background = properties.statusBarColor ?? '';
        const foreground = properties.statusBarContentColor ?? '';
        expect(background).assertEqual(pageBackgroundColor(darkMode));
        expect(foreground).assertEqual(darkMode ? '#FFFFFF' : '#000000');
        expect(contrastRatio(background, foreground) >= 3).assertTrue();
      }
      const splash = statusBarProperties(true, true);
      expect(splash.statusBarColor).assertEqual('#FFFFFF');
      expect(splash.statusBarContentColor).assertEqual('#000000');
      expect(contrastRatio(splash.statusBarColor ?? '', splash.statusBarContentColor ?? '') >= 3).assertTrue();
    });
    it('matches status bars to dimmed pages while keeping their contents readable', 0, () => {
      for (const darkMode of [false, true]) {
        for (const layers of [[1, 0], [0, 1], [1, 1]]) {
          const properties = statusBarProperties(darkMode, false, statusBarDimming(layers[0], layers[1]));
          expect(contrastRatio(properties.statusBarColor ?? '', properties.statusBarContentColor ?? '') >= 3)
            .assertTrue();
        }
      }
      const standard = statusBarProperties(false, false, statusBarDimming(1, 0));
      expect(standard.statusBarColor).assertEqual('#919293');
      expect(standard.statusBarContentColor).assertEqual('#000000');
      const strong = statusBarProperties(false, false, statusBarDimming(0, 1));
      expect(strong.statusBarColor).assertEqual('#606162');
      expect(strong.statusBarContentColor).assertEqual('#FFFFFF');
    });
    it('shows bottom tabs only on the main pages outside the guide', 0, () => {
      expect(showBottomTabs(0, 'main', false)).assertTrue();
      expect(showBottomTabs(1, 'main', false)).assertTrue();
      for (const settingsPage of ['theme', 'card-style', 'code-group', 'categories', 'backup', 'icons', 'about']) {
        expect(showBottomTabs(1, settingsPage, false)).assertFalse();
      }
      expect(showBottomTabs(0, 'theme', false)).assertTrue();
      expect(showBottomTabs(0, 'main', true)).assertFalse();
      expect(showBottomTabs(1, 'main', true)).assertFalse();
      expect(showBottomTabs(1, 'theme', true)).assertFalse();
    });
    it('uses compatible defaults and validates card preferences', 0, () => {
      expect(resolveCardSize(undefined)).assertEqual('medium');
      expect(resolveCardSize('large')).assertEqual('large');
      expect(resolveCardLayout(undefined)).assertEqual('layout1');
      expect(resolveCardSize('medium')).assertEqual('medium');
      expect(resolveCardSize('small')).assertEqual('small');
      expect(resolveCardLayout('layout2')).assertEqual('layout2');
      expect(resolveCardLayout('layout3')).assertEqual('layout3');
      let sizeRejected = false;
      let layoutRejected = false;
      try {
        resolveCardSize('invalid');
      } catch (error) {
        sizeRejected = true;
      }
      try {
        resolveCardLayout('invalid');
      } catch (error) {
        layoutRejected = true;
      }
      expect(sizeRejected).assertTrue();
      expect(layoutRejected).assertTrue();
    });
    it('formats six and eight digit grouping examples like account codes', 0, () => {
      expect(formatGroupedCode('123456', 0)).assertEqual('123456');
      expect(formatGroupedCode('123456', 2)).assertEqual('12 34 56');
      expect(formatGroupedCode('12345678', 3)).assertEqual('123 456 78');
      expect(formatGroupedCode('123456', 4)).assertEqual('1234 56');
      expect(formatGroupedCode('123456', -2)).assertEqual('123 456');
      expect(formatGroupedCode('12345678', -3)).assertEqual('123 456 78');
    });
    it('defaults to system and preserves legacy theme choices', 0, () => {
      expect(resolveThemeMode(undefined, undefined)).assertEqual('system');
      expect(resolveThemeMode(undefined, true)).assertEqual('dark');
      expect(resolveThemeMode(undefined, false)).assertEqual('light');
      expect(resolveThemeMode('system', true)).assertEqual('system');
      let failed = false;
      try {
        resolveThemeMode('', false);
      } catch (error) {
        failed = true;
      }
      expect(failed).assertTrue();
    });
    it('uses Simplified Chinese for Chinese locales and falls back to English for other locales', 0, () => {
      expect(languageForLocale('zh-CN')).assertEqual('zh');
      expect(languageForLocale('zh_CN')).assertEqual('zh');
      expect(languageForLocale('zh_Hans_CN')).assertEqual('zh');
      expect(languageForLocale('zh_Hant_TW')).assertEqual('zh');
      expect(languageForLocale('zh-Hans-SG')).assertEqual('zh');
      expect(languageForLocale('zh-Hant-TW')).assertEqual('zh');
      expect(languageForLocale('zh-TW')).assertEqual('zh');
      expect(languageForLocale('zh-HK')).assertEqual('zh');
      expect(languageForLocale('en-US')).assertEqual('en');
      expect(languageForLocale('fr-FR')).assertEqual('en');
      expect(languageForLocale('invalid_tag')).assertEqual('en');
    });
    it('does not interpret placeholders in user supplied values', 0, () => {
      expect(formatLocalizedText('{0}: {1}', ['A {1} $&', 3])).assertEqual('A {1} $&: 3');
    });
    it('loads English and Simplified Chinese resources with locale overrides', 0, () => {
      const resources = abilityDelegatorRegistry.getAbilityDelegator().getAppContext().resourceManager;
      const config = resources.getOverrideConfiguration();
      config.locale = 'en';
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('ui_075'))
        .assertEqual('How to use');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('theme_system'))
        .assertEqual('System');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('ui_067'))
        .assertEqual('Clear search');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('card_style'))
        .assertEqual('Card style');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('card_size_small'))
        .assertEqual('Small');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('card_size_medium'))
        .assertEqual('Medium');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('card_size_large'))
        .assertEqual('Large');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('card_preview_layout3'))
        .assertEqual('Provider and account on the left, code on the right');
      config.locale = 'zh-Hans';
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('ui_075'))
        .assertEqual('使用方式');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('theme_system'))
        .assertEqual('跟随系统');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('ui_067'))
        .assertEqual('清除搜索');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('card_style'))
        .assertEqual('卡片样式');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('card_size_small'))
        .assertEqual('小');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('card_size_medium'))
        .assertEqual('中');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('card_size_large'))
        .assertEqual('大');
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('card_preview_layout3'))
        .assertEqual('服务商与账号在左侧，验证码在右侧');
    });
    it('increments the shared language revision on configuration updates', 0, () => {
      const previous = AppStorage.get<number>('localeRevision');
      AppStorage.setOrCreate('localeRevision', 10);
      const ability = new EntryAbility();
      ability.onConfigurationUpdate({});
      expect(AppStorage.get<number>('localeRevision')).assertEqual(11);
      ability.onConfigurationUpdate({});
      expect(AppStorage.get<number>('localeRevision')).assertEqual(12);
      if (previous === undefined) {
        AppStorage.delete('localeRevision');
      } else {
        AppStorage.setOrCreate('localeRevision', previous);
      }
    });
    it('publishes the effective system color mode on configuration updates', 0, () => {
      const previousColor = AppStorage.get<number>('effectiveColorMode');
      const previousRevision = AppStorage.get<number>('localeRevision');
      const ability = new EntryAbility();
      ability.onConfigurationUpdate({ colorMode: ConfigurationConstant.ColorMode.COLOR_MODE_DARK });
      expect(AppStorage.get<number>('effectiveColorMode')).assertEqual(ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
      ability.onConfigurationUpdate({ colorMode: ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT });
      expect(AppStorage.get<number>('effectiveColorMode')).assertEqual(ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
      if (previousColor === undefined) {
        AppStorage.delete('effectiveColorMode');
      } else {
        AppStorage.setOrCreate('effectiveColorMode', previousColor);
      }
      if (previousRevision === undefined) {
        AppStorage.delete('localeRevision');
      } else {
        AppStorage.setOrCreate('localeRevision', previousRevision);
      }
    });
    it('uses the correct English count forms independently, including zero', 0, () => {
      const resources = abilityDelegatorRegistry.getAbilityDelegator().getAppContext().resourceManager;
      const config = resources.getOverrideConfiguration();
      config.locale = 'en';
      const en = resources.getOverrideResourceManager(config);
      for (const n of [0, 1, 2]) {
        const account = n === 1 ? 'account' : 'accounts';
        const icon = n === 1 ? 'icon' : 'icons';
        const record = n === 1 ? 'record' : 'records';
        expect(countText(en, 'en', 'import_failures', [n], [n, 'Entry {0} $&']))
          .assertEqual(` ${n} ${record} could not be imported: Entry {0} $&`);
        expect(countText(en, 'en', 'icons_imported', [n], [n])).assertEqual(`Imported ${n} ${icon}.`);
        expect(countText(en, 'en', 'migration_imported', [n], [n]))
          .assertEqual(`Imported ${n} ${account}; duplicate secrets were skipped.`);
        expect(countText(en, 'en', 'icon_count', [n], [n])).assertEqual(`${n} ${icon}`);
        for (const m of [0, 1, 2]) {
          const duplicate = m === 1 ? 'duplicate' : 'duplicates';
          const secondAccount = m === 1 ? 'account' : 'accounts';
          const verb = m === 1 ? 'is' : 'are';
          expect(countText(en, 'en', 'import_result', [n, m], [n, m]))
            .assertEqual(`Imported ${n} new ${account} and merged ${m} ${duplicate}.`);
          expect(countText(en, 'en', 'restore_summary', [n, m], [n, m]))
            .assertEqual(`This will merge the backup into the current ${n} ${account}; matching secrets will be updated. The backup contains ${m} ${secondAccount}.`);
          expect(countText(en, 'en', 'migration_summary', [n, m], [n, m]))
            .assertEqual(`The QR code contains ${n} ${account}; ${m} ${verb} new. Duplicate secrets will be skipped.`);
        }
      }
    });
    it('keeps Chinese count messages unchanged for zero, one and multiple', 0, () => {
      const resources = abilityDelegatorRegistry.getAbilityDelegator().getAppContext().resourceManager;
      const config = resources.getOverrideConfiguration();
      config.locale = 'zh-Hans';
      const zh = resources.getOverrideResourceManager(config);
      for (const n of [0, 1, 2]) {
        expect(countText(zh, 'zh', 'import_result', [n, n], [n, n]))
          .assertEqual(`已导入 ${n} 个新账号，合并 ${n} 个重复账号。`);
        expect(countText(zh, 'zh', 'import_failures', [n], [n, '记录 {0}']))
          .assertEqual(`有 ${n} 条记录未能导入：记录 {0}`);
        expect(countText(zh, 'zh', 'icons_imported', [n], [n])).assertEqual(`已导入 ${n} 个图标。`);
        expect(countText(zh, 'zh', 'migration_imported', [n], [n]))
          .assertEqual(`已导入 ${n} 个账号，重复密钥已跳过。`);
        expect(countText(zh, 'zh', 'icon_count', [n], [n])).assertEqual(`${n} 个图标`);
        expect(countText(zh, 'zh', 'restore_summary', [n, n], [n, n]))
          .assertEqual(`此操作会将备份合并到当前 ${n} 个账号中；相同密钥会更新。备份包含 ${n} 个账号。`);
        expect(countText(zh, 'zh', 'migration_summary', [n, n], [n, n]))
          .assertEqual(`二维码包含 ${n} 个账号；其中 ${n} 个是新账号。重复密钥将跳过。`);
      }
    });
  });
}
