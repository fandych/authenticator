import { describe, it, expect } from '@ohos/hypium';
import { decryptAuthPro, decryptFunBackup, encryptAuthPro, encryptFunBackup, encryptLegacyAuthPro } from '../main/ets/model/backup';
import { AuthenticatorCategory, AuthenticatorRecord, AuthenticatorType, computeMotp, computeOtp, createAuthenticator, emptyVault, exportOtpUriList, parseOtpUri, reorderCategories, utf8Bytes } from '../main/ets/model/otp';
import { parseGoogleMigrationUri } from '../main/ets/model/migration';
import { iconKeyForIssuer } from '../main/ets/model/iconresolver';
import { localizeErrorMessage } from '../main/ets/model/messages';
import { resolveCardLayout, resolveCardSize, resolveThemeMode } from '../main/ets/model/store';
import { parseFunBackup } from '../main/ets/model/funBackupParser';
import util from '@ohos.util';

function testAuthenticator(type: AuthenticatorType, secret: string): AuthenticatorRecord {
  const record = createAuthenticator(type);
  record.issuer = 'Test';
  record.secret = secret;
  return record;
}

export default function localUnitTest() {
  describe('Authenticator core', () => {
    it('matches Forvia issuers to their bundled icons', 0, () => {
      expect(iconKeyForIssuer('Forvia')).assertEqual('forvia');
      expect(iconKeyForIssuer('Forvia Hella')).assertEqual('forviahella');
    });

    it('defaults legacy card preferences and rejects unsupported values', 0, () => {
      expect(resolveCardSize(undefined)).assertEqual('medium');
      expect(resolveCardLayout(undefined)).assertEqual('layout1');
      expect(resolveCardSize('large')).assertEqual('large');
      expect(resolveCardSize('medium')).assertEqual('medium');
      expect(resolveCardSize('small')).assertEqual('small');
      expect(resolveCardLayout('layout1')).assertEqual('layout1');
      expect(resolveCardLayout('layout2')).assertEqual('layout2');
      expect(resolveCardLayout('layout3')).assertEqual('layout3');
      for (const value of ['', 'invalid', false, 1]) {
        let sizeRejected = false;
        let layoutRejected = false;
        try {
          resolveCardSize(value);
        } catch (error) {
          sizeRejected = true;
        }
        try {
          resolveCardLayout(value);
        } catch (error) {
          layoutRejected = true;
        }
        expect(sizeRejected).assertTrue();
        expect(layoutRejected).assertTrue();
      }
    });
    it('parses theme modes and migrates legacy dark mode values', 0, () => {
      expect(resolveThemeMode(undefined, undefined)).assertEqual('system');
      expect(resolveThemeMode('system', true)).assertEqual('system');
      expect(resolveThemeMode('light', true)).assertEqual('light');
      expect(resolveThemeMode('dark', false)).assertEqual('dark');
      expect(resolveThemeMode(undefined, true)).assertEqual('dark');
      expect(resolveThemeMode(undefined, false)).assertEqual('light');
      let failed = false;
      try {
        resolveThemeMode('invalid', true);
      } catch (error) {
        failed = true;
      }
      expect(failed).assertTrue();
    });
    it('reorders categories while preserving the original order until moved', 0, () => {
      const categories: Array<AuthenticatorCategory> = [
        { id: 'one', name: 'One', ranking: 4 },
        { id: 'two', name: 'Two', ranking: 2 },
        { id: 'three', name: 'Three', ranking: 9 }
      ];
      const reordered = reorderCategories(categories, 0, 2);

      expect(reordered.map((category: AuthenticatorCategory) => category.id).join(',')).assertEqual('two,three,one');
      expect(reordered.map((category: AuthenticatorCategory) => category.ranking).join(',')).assertEqual('0,1,2');
      expect(categories.map((category: AuthenticatorCategory) => category.id).join(',')).assertEqual('one,two,three');
      expect(reorderCategories(categories, -1, 2).map((category: AuthenticatorCategory) => category.id).join(','))
        .assertEqual('one,two,three');
    });

    it('localizes validation, import and unexpected error messages', 0, () => {
      expect(localizeErrorMessage('The secret must be a valid Base32 value.'))
        .assertEqual('密钥必须是有效的 Base32 格式。');
      expect(localizeErrorMessage('Line 3: This entry requires a 4-character PIN.'))
        .assertEqual('第 3 行：此记录需要 4 位 PIN，请使用单条链接添加。');
      expect(localizeErrorMessage('Line 2 is not an OTP URI.')).assertEqual('第 2 行不是有效的验证器链接。');
      expect(localizeErrorMessage('The Aegis password is incorrect or the file is damaged.'))
        .assertEqual('Aegis 密码错误或文件已损坏。');
      expect(localizeErrorMessage('未知错误包含敏感内容')).assertEqual('操作失败，请检查输入、文件或设备权限后重试。');
      expect(localizeErrorMessage('Unknown error with sensitive text'))
        .assertEqual('操作失败，请检查输入、文件或设备权限后重试。');
      expect(localizeErrorMessage('There are no accounts to export.')).assertEqual('没有账号可导出。');
      expect(localizeErrorMessage('Account 2 cannot be fully represented as a URL; use a FUN encrypted backup.'))
        .assertEqual('第 2 个账号无法完整表示为 URL，请使用 FUN 加密备份。');
      expect(localizeErrorMessage('The secret must be a valid Base32 value.', 'en'))
        .assertEqual('The secret must be a valid Base32 value.');
      expect(localizeErrorMessage('Line 3: This entry requires a 4-character PIN.', 'en'))
        .assertEqual('Line 3: This entry requires a 4-character PIN.');
      expect(localizeErrorMessage('Unknown error with sensitive text', 'en'))
        .assertEqual('Operation failed. Check the input, file, or device permissions and try again.');
      expect(localizeErrorMessage('The digits value in this URI is invalid.', 'en'))
        .assertEqual('The digits value in this URI is invalid.');
      expect(localizeErrorMessage('The secret value in this URI is invalid.', 'en'))
        .assertEqual('The file or data is invalid or damaged.');
      expect(localizeErrorMessage('The FreeOTP backup does not contain its master key.'))
        .assertEqual('FreeOTP 备份缺少主密钥。');
      expect(localizeErrorMessage('Unable to derive the import key: sensitive details', 'en'))
        .assertEqual('Unable to derive the import key.');
      expect(localizeErrorMessage('Unable to derive the import key with scrypt: sensitive details'))
        .assertEqual('无法派生导入密钥。');
    });

    it('exports URL lists without losing account names or OTP parameters', 0, () => {
      const totp = testAuthenticator('TOTP', 'JBSWY3DPEHPK3PXP');
      totp.period = 60;
      const hotp = testAuthenticator('HOTP', 'GEZDGNBVGY3TQOJQ');
      hotp.username = 'alice@example.com';
      hotp.counter = 7;
      const mobile = testAuthenticator('mOTP', '0123456789abcdef');
      mobile.username = 'alice?example';
      mobile.pin = '9876';
      const lines = exportOtpUriList([totp, hotp, mobile]).trim().split('\n');
      expect(lines.length).assertEqual(3);
      expect(parseOtpUri(lines[0]).authenticator.username).assertEqual('');
      expect(parseOtpUri(lines[0]).authenticator.period).assertEqual(60);
      expect(parseOtpUri(lines[1]).authenticator.username).assertEqual('alice@example.com');
      expect(parseOtpUri(lines[1]).authenticator.counter).assertEqual(7);
      expect(parseOtpUri(lines[2]).authenticator.username).assertEqual('alice?example');
      expect(parseOtpUri(lines[2]).pinRequiredLength).assertEqual(4);
      expect(lines[2].includes('9876')).assertFalse();
    });

    it('refuses empty or unrepresentable URL lists', 0, () => {
      let emptyRejected = false;
      try {
        exportOtpUriList([]);
      } catch {
        emptyRejected = true;
      }
      expect(emptyRejected).assertTrue();
      const record = testAuthenticator('TOTP', 'JBSWY3DPEHPK3PXP');
      record.issuer = 'Issuer: ambiguous';
      let ambiguousRejected = false;
      try {
        exportOtpUriList([record]);
      } catch {
        ambiguousRejected = true;
      }
      expect(ambiguousRejected).assertTrue();
    });

    it('matches RFC TOTP vectors for SHA-1, SHA-256, and SHA-512', 0, () => {
      const sha1Record = testAuthenticator('TOTP', 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
      sha1Record.digits = 8;
      expect(computeOtp(sha1Record, 59)).assertEqual('94287082');

      const sha256Record = testAuthenticator('TOTP',
        'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZA');
      sha256Record.algorithm = 'SHA256';
      sha256Record.digits = 8;
      expect(computeOtp(sha256Record, 59)).assertEqual('46119246');

      const sha512Record = testAuthenticator('TOTP',
        'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNA');
      sha512Record.algorithm = 'SHA512';
      sha512Record.digits = 8;
      expect(computeOtp(sha512Record, 59)).assertEqual('90693936');
    });

    it('matches the HOTP counter vector', 0, () => {
      const record = testAuthenticator('HOTP', 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
      expect(computeOtp(record, 0)).assertEqual('755224');
    });

    it('matches mOTP, Steam, and Yandex vectors', 0, () => {
      const mobile = testAuthenticator('mOTP', '7ac61d4736f51a2b');
      mobile.pin = '5555';
      expect(computeMotp(mobile.secret, mobile.pin, 0)).assertEqual('c42a26');
      expect(computeMotp(mobile.secret, mobile.pin, 1000000000)).assertEqual('4af383');
      expect(computeOtp(mobile, 1000000000)).assertEqual('2783ae');

      const steam = testAuthenticator('Steam', '63BEDWCQZKTQWPESARIERL5DTTQFCJTK');
      expect(computeOtp(steam, 1511200518)).assertEqual('FR8RV');

      const yandex = testAuthenticator('Yandex', 'LA2V6KMCGYMWWVEW64RNP3JA3IAAAAAAHTSG4HRZPI');
      yandex.pin = '7586';
      expect(computeOtp(yandex, 1581064020)).assertEqual('oactmacq');
    });

    it('parses standard OTP URIs without losing parameters', 0, () => {
      const parsed = parseOtpUri(
        'otpauth://totp/Example%3Aalice?secret=GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ&issuer=Example&algorithm=SHA256&digits=8&period=60'
      );
      expect(parsed.authenticator.type).assertEqual('TOTP');
      expect(parsed.authenticator.issuer).assertEqual('Example');
      expect(parsed.authenticator.username).assertEqual('alice');
      expect(parsed.authenticator.algorithm).assertEqual('SHA256');
      expect(parsed.authenticator.digits).assertEqual(8);
      expect(parsed.authenticator.period).assertEqual(60);
    });

    it('parses Google Authenticator migration QR payloads', 0, () => {
      const imported = parseGoogleMigrationUri(
        'otpauth-migration://offline?data=CjUKFDEyMzQ1Njc4OTAxMjM0NTY3ODkwEg5FeGFtcGxlOiBBbGljZRoHRXhhbXBsZSACKAIwAg=='
      );
      expect(imported.length).assertEqual(1);
      expect(imported[0].issuer).assertEqual('Example');
      expect(imported[0].username).assertEqual('Alice');
      expect(imported[0].type).assertEqual('TOTP');
      expect(imported[0].algorithm).assertEqual('SHA256');
      expect(imported[0].digits).assertEqual(8);
      expect(imported[0].secret).assertEqual('GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
    });

    it('round-trips strong and legacy Authenticator Pro backups', 0, async () => {
      const source = emptyVault();
      const record = testAuthenticator('TOTP', 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
      record.issuer = 'Synthetic test account';
      source.authenticators.push(record);
      const strong = await encryptAuthPro(source, 'test-only-password');
      const restoredStrong = await decryptAuthPro(strong, 'test-only-password');
      expect(restoredStrong.authenticators.length).assertEqual(1);
      expect(restoredStrong.authenticators[0].secret).assertEqual(record.secret);

      const legacy = await encryptLegacyAuthPro(source, 'test-only-password');
      const restoredLegacy = await decryptAuthPro(legacy, 'test-only-password');
      expect(restoredLegacy.authenticators.length).assertEqual(1);
      expect(restoredLegacy.authenticators[0].issuer).assertEqual(record.issuer);
    });

    it('round-trips encrypted FUN backups with a distinct versioned header', 0, async () => {
      const source = emptyVault();
      const record = testAuthenticator('TOTP', 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
      record.issuer = 'FUN backup account';
      record.categoryId = 'favorites';
      source.authenticators.push(record);
      source.categories.push({ id: 'favorites', name: 'Favorites', ranking: 0 });
      source.customIcons.push({ id: 'custom-1', data: 'data' });
      const backup = await encryptFunBackup(source, 'test-only-password');
      expect(new util.TextDecoder('utf-8').decodeToString(backup.subarray(0, 16)))
        .assertEqual('FUNAUTHENTICATOR');

      const restored = await decryptFunBackup(backup, 'test-only-password');
      expect(restored.authenticators.length).assertEqual(1);
      expect(restored.authenticators[0].issuer).assertEqual(record.issuer);
      expect(restored.authenticators[0].secret).assertEqual(record.secret);
      expect(restored.authenticators[0].categoryId).assertEqual('favorites');
      expect(restored.categories[0].name).assertEqual('Favorites');
      expect(restored.customIcons[0].id).assertEqual('custom-1');
    });

    it('rejects invalid FUN backup envelopes', 0, () => {
      for (const document of [
        '{"format":"fun-authenticator-backup","version":2,"data":{"Authenticators":[]}}',
        '{"format":"fun-authenticator-backup","version":1,"data":[]}',
        '{"format":"fun-authenticator-backup","version":1,"data":{}}'
      ]) {
        let rejected = false;
        try {
          parseFunBackup(utf8Bytes(document));
        } catch {
          rejected = true;
        }
        expect(rejected).assertTrue();
      }
    });

    it('imports unencrypted JSON without asking for a password', 0, async () => {
      const restored = await decryptAuthPro(utf8Bytes('{"Authenticators":[]}'), '');
      expect(restored.authenticators.length).assertEqual(0);
    });

  });
}
