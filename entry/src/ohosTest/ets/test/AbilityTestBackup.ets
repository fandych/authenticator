import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { describe, it, expect } from '@ohos/hypium';
import { decryptAuthPro, decryptFunBackup, encryptAuthPro, encryptLegacyAuthPro } from '../../../main/ets/model/backup';
import { concatBytes, deriveStrongBackupKey, encryptGcm, secureRandomBytes } from '../../../main/ets/model/backupCrypto';
import { parseGoogleMigrationUri } from '../../../main/ets/model/migration';
import { AuthenticatorCategory, AuthenticatorRecord, AuthenticatorType, authenticatorUri, computeMotp, computeOtp, createAuthenticator, CustomIcon, emptyVault, mergeVaults, parseOtpUri, utf8Bytes } from '../../../main/ets/model/otp';
import { parseStratumIconPack } from '../../../main/ets/model/iconpack';
import { DEFAULT_ICON_KEYS, DARK_ICON_KEYS } from '../../../main/ets/model/iconcatalog';
import { hasDarkIcon, iconKeyForIssuer, isDefaultIconKey } from '../../../main/ets/model/iconresolver';
import { convertExternalBackup, detectImportFormat } from '../../../main/ets/model/imports';
import { xchacha20poly1305 } from '../../../main/ets/model/noble-ciphers/chacha.js';
import util from '@ohos.util';
import * as kdbxweb from 'kdbxweb';
import { ohosArgon2 } from 'kdbxweb/src/main/ets/crypto/argon2-rs';
import { hmac } from '@noble/hashes/hmac.js';
import { hkdf } from '@noble/hashes/hkdf.js';
import { sha256 } from '@noble/hashes/sha2.js';
import { argon2id } from '@noble/hashes/argon2.js';

import { testAuthenticator, encryptAesGcmForTest, encryptAesCbcForTest, base64ForTest, hexForTest, concatForTest, derGcmParametersForTest, freeOtpStringMapForTest, AndOtpTestToken, FreeOtpPlusTestToken, FreeOtpPlusTestBackup, ProtonTestContent, ProtonTestEntry, ProtonTestBackup, LastPassTestFolder, LastPassTestFolderData, LastPassTestAccount, LastPassTestBackup, LargeBackupAuthenticator, LargeBackupDocument, AegisGcmParams, AegisPasswordSlot, AegisHeader, AegisInfo, AegisEntry, AegisDatabase, AegisBackup, TwoFasOtp, TwoFasService, TwoFasGroup, TwoFasBackup, BitwardenFolder, BitwardenLogin, BitwardenItem, BitwardenVault, BitwardenEncryptedExport, EnteKdfParams, EnteBackupFixture, FreeOtpEncryptedValue, FreeOtpMasterFixture, FreeOtpTokenFixture, FreeOtpPairedFixture, FreeOtpMapPair, TotpAuthenticatorFixture } from './AbilityTestFixtures';

export function registerBackupTests(): void {
    it('merges backup entries without removing local accounts or categories', 0, () => {
      const existing = emptyVault();
      const existingCategory: AuthenticatorCategory = {
        id: 'local-work',
        name: 'Work',
        ranking: 0
      };
      existing.categories.push(existingCategory);
      const existingAuthenticator = testAuthenticator('TOTP', 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
      existingAuthenticator.id = 'existing-local-id';
      existingAuthenticator.issuer = 'Existing';
      existingAuthenticator.categoryId = existingCategory.id;
      existing.authenticators.push(existingAuthenticator);
      const existingIcon: CustomIcon = { id: 'local-icon', data: 'local-icon-data' };
      existing.customIcons.push(existingIcon);

      const imported = emptyVault();
      const matchingCategory: AuthenticatorCategory = {
        id: 'backup-work',
        name: 'work',
        ranking: 0
      };
      const newCategory: AuthenticatorCategory = {
        id: 'backup-imported',
        name: 'Imported',
        ranking: 1
      };
      imported.categories.push(matchingCategory, newCategory);
      const updatedAuthenticator = testAuthenticator('TOTP', existingAuthenticator.secret);
      updatedAuthenticator.id = 'backup-id';
      updatedAuthenticator.issuer = 'Updated';
      updatedAuthenticator.categoryId = matchingCategory.id;
      imported.authenticators.push(updatedAuthenticator);
      const newAuthenticator = testAuthenticator('HOTP', 'JBSWY3DPEHPK3PXP');
      newAuthenticator.issuer = 'New';
      newAuthenticator.categoryId = newCategory.id;
      imported.authenticators.push(newAuthenticator);
      const duplicateIcon: CustomIcon = { id: 'local-icon', data: 'backup-icon-data' };
      const importedIcon: CustomIcon = { id: 'imported-icon', data: 'imported-icon-data' };
      imported.customIcons.push(duplicateIcon, importedIcon);

      const merged = mergeVaults(existing, imported);
      expect(merged.authenticators.length).assertEqual(2);
      expect(merged.authenticators[0].id).assertEqual('existing-local-id');
      expect(merged.authenticators[0].issuer).assertEqual('Updated');
      expect(merged.authenticators[0].categoryId).assertEqual('local-work');
      expect(merged.authenticators[1].categoryId).assertEqual('backup-imported');
      expect(merged.categories.length).assertEqual(2);
      expect(merged.customIcons.length).assertEqual(2);
      expect(merged.customIcons[0].data).assertEqual('local-icon-data');
    });

    it('imports unencrypted JSON without a password', 0, async () => {
      const cleartext = utf8Bytes('{"Authenticators":[]}');
      const restored = await decryptAuthPro(cleartext, '');
      expect(restored.authenticators.length).assertEqual(0);
    });

    it('parses large unencrypted backups without blocking the caller', 0, async () => {
      const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
      const authenticators: Array<LargeBackupAuthenticator> = [];
      for (let index = 0; index < 1000; index++) {
        let value = index;
        let suffix = '';
        for (let digit = 0; digit < 4; digit++) {
          suffix = alphabet.charAt(value % 32) + suffix;
          value = Math.floor(value / 32);
        }
        const account: LargeBackupAuthenticator = {
          Type: 2,
          Issuer: `Service ${index}`,
          Secret: `JBSWY3DPEHPK3PXP${suffix}`,
          Algorithm: 0,
          Digits: 6,
          Period: 30,
          Counter: 0,
          Ranking: index,
          CopyCount: 0
        };
        authenticators.push(account);
      }
      const backup: LargeBackupDocument = { Authenticators: authenticators };
      const restored = await decryptAuthPro(utf8Bytes(JSON.stringify(backup)), '');
      expect(restored.authenticators.length).assertEqual(1000);
    });

    it('validates FUN backups on both sides of the background parsing threshold', 0, async () => {
      const password = 'synthetic-test-password';
      const salt = secureRandomBytes(16);
      const key = await deriveStrongBackupKey(password, salt);
      const valid = '{"format":"fun-authenticator-backup","version":1,"data":{"Authenticators":[]}}';
      const invalid = '{"format":"fun-authenticator-backup","version":2,"data":{"Authenticators":[]}}';
      try {
        for (const size of [65535, 65536]) {
          for (const document of [valid, invalid]) {
            const cleartext = utf8Bytes(document + ' '.repeat(size - document.length));
            const iv = secureRandomBytes(12);
            try {
              const encrypted = await encryptGcm(key, iv, cleartext);
              const backup = concatBytes(utf8Bytes('FUNAUTHENTICATOR'), salt, iv, encrypted);
              if (document === valid) {
                const restored = await decryptFunBackup(backup, password);
                expect(restored.authenticators.length).assertEqual(0);
              } else {
                let rejected = false;
                try {
                  await decryptFunBackup(backup, password);
                } catch (error) {
                  const expected = size < 65536 ? 'unsupported format or version' : 'could not be parsed';
                  rejected = String(error).includes(expected);
                }
                expect(rejected).assertTrue();
              }
            } finally {
              cleartext.fill(0);
            }
          }
        }
      } finally {
        key.fill(0);
      }
    });

    it('parses Stratum icon-pack protobuf entries', 0, () => {
      const pack = parseStratumIconPack(new Uint8Array([
        0x0a, 0x04, 0x54, 0x65, 0x73, 0x74,
        0x22, 0x10,
        0x0a, 0x04, 0x6c, 0x6f, 0x67, 0x6f,
        0x12, 0x08, 0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a
      ]));
      expect(pack.name).assertEqual('Test');
      expect(pack.icons.length).assertEqual(1);
      expect(pack.icons[0].name).assertEqual('logo');
      expect(pack.icons[0].data).assertEqual('iVBORw0KGgo=');
    });

    it('round-trips strong and legacy Authenticator Pro backups on-device', 0, async () => {
      const source = emptyVault();
      const record = testAuthenticator('TOTP', 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
      record.issuer = 'Synthetic emulator test';
      source.authenticators.push(record);

      const strong = await encryptAuthPro(source, 'emulator-only-test-password');
      const strongRestored = await decryptAuthPro(strong, 'emulator-only-test-password');
      expect(strongRestored.authenticators.length).assertEqual(1);
      expect(strongRestored.authenticators[0].issuer).assertEqual(record.issuer);

      const legacy = await encryptLegacyAuthPro(source, 'emulator-only-test-password');
      const legacyRestored = await decryptAuthPro(legacy, 'emulator-only-test-password');
      expect(legacyRestored.authenticators.length).assertEqual(1);
      expect(legacyRestored.authenticators[0].secret).assertEqual(record.secret);
    });
}
