import { describe, it, expect } from '@ohos/hypium';
import abilityDelegatorRegistry from '@ohos.app.ability.abilityDelegatorRegistry';
import { resourceManager } from '@kit.LocalizationKit';
import { countResourceName, formatLocalizedText, languageForLocale } from '../../../main/ets/pages/Localization';
import EntryAbility from '../../../main/ets/entryability/EntryAbility';

function countText(resources: resourceManager.ResourceManager, language: 'zh' | 'en', name: string,
  counts: Array<number>, values: Array<string | number>): string {
  return formatLocalizedText(resources.getStringByNameSync(countResourceName(name, language, counts)), values);
}

export default function localizationTest(): void {
  describe('UiLocalization', () => {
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
        .assertEqual('Getting started');
      config.locale = 'zh-Hans';
      expect(resources.getOverrideResourceManager(config).getStringByNameSync('ui_075'))
        .assertEqual('入门指南');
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
