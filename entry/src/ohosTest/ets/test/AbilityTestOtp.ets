import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { describe, it, expect } from '@ohos/hypium';
import { decryptAuthPro, encryptAuthPro, encryptLegacyAuthPro } from '../../../main/ets/model/backup';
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

export function registerOtpTests(): void {
    it('matches TOTP SHA-1, SHA-256, and SHA-512 vectors', 0, () => {
      const sha1 = testAuthenticator('TOTP', 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
      sha1.digits = 8;
      expect(computeOtp(sha1, 59)).assertEqual('94287082');

      const sha256 = testAuthenticator('TOTP',
        'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZA');
      sha256.algorithm = 'SHA256';
      sha256.digits = 8;
      expect(computeOtp(sha256, 59)).assertEqual('46119246');

      const sha512 = testAuthenticator('TOTP',
        'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQGEZDGNA');
      sha512.algorithm = 'SHA512';
      sha512.digits = 8;
      expect(computeOtp(sha512, 59)).assertEqual('90693936');
    });

    it('matches HOTP, mOTP, Steam, and Yandex vectors', 0, () => {
      const hotp = testAuthenticator('HOTP', 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
      expect(computeOtp(hotp, 0)).assertEqual('755224');

      const motp = testAuthenticator('mOTP', '7ac61d4736f51a2b');
      motp.pin = '5555';
      expect(computeMotp(motp.secret, motp.pin, 1000000000)).assertEqual('4af383');
      expect(computeOtp(motp, 1000000000)).assertEqual('2783ae');

      const steam = testAuthenticator('Steam', '63BEDWCQZKTQWPESARIERL5DTTQFCJTK');
      expect(computeOtp(steam, 1511200518)).assertEqual('FR8RV');

      const yandex = testAuthenticator('Yandex', 'LA2V6KMCGYMWWVEW64RNP3JA3IAAAAAAHTSG4HRZPI');
      yandex.pin = '7586';
      expect(computeOtp(yandex, 1581064020)).assertEqual('oactmacq');
    });

    it('parses standard and Google migration OTP URIs', 0, () => {
      const parsed = parseOtpUri(
        'otpauth://totp/Example%3Aalice?secret=GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ&issuer=Example&algorithm=SHA256&digits=8&period=60'
      );
      expect(parsed.authenticator.username).assertEqual('alice');
      expect(parsed.authenticator.algorithm).assertEqual('SHA256');
      expect(parsed.authenticator.period).assertEqual(60);

      const migrated = parseGoogleMigrationUri(
        'otpauth-migration://offline?data=CjUKFDEyMzQ1Njc4OTAxMjM0NTY3ODkwEg5FeGFtcGxlOiBBbGljZRoHRXhhbXBsZSACKAIwAg=='
      );
      expect(migrated.length).assertEqual(1);
      expect(migrated[0].issuer).assertEqual('Example');
      expect(migrated[0].username).assertEqual('Alice');
      expect(migrated[0].algorithm).assertEqual('SHA256');
    });

    it('creates QR-compatible URIs for standard OTP types', 0, () => {
      const totp = testAuthenticator('TOTP', 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ');
      totp.username = 'alice@example.com';
      totp.period = 60;
      const totpUri = authenticatorUri(totp);
      expect(totpUri.startsWith('otpauth://totp/')).assertTrue();
      const parsedTotp = parseOtpUri(totpUri).authenticator;
      expect(parsedTotp.issuer).assertEqual(totp.issuer);
      expect(parsedTotp.username).assertEqual(totp.username);
      expect(parsedTotp.period).assertEqual(60);

      const hotp = testAuthenticator('HOTP', 'JBSWY3DPEHPK3PXP');
      hotp.counter = 7;
      const parsedHotp = parseOtpUri(authenticatorUri(hotp)).authenticator;
      expect(parsedHotp.type).assertEqual('HOTP');
      expect(parsedHotp.counter).assertEqual(7);
    });

    it('resolves the Android default icon catalog', 0, () => {
      expect(DEFAULT_ICON_KEYS.length).assertEqual(793);
      expect(DARK_ICON_KEYS.length).assertEqual(237);
      expect(iconKeyForIssuer('Google: Alice')).assertEqual('google');
      expect(iconKeyForIssuer('1Password')).assertEqual('1password');
      expect(isDefaultIconKey('github')).assertTrue();
      expect(hasDarkIcon('1password')).assertTrue();
    });

    it('matches native Argon2id output to the existing backup derivation', 0, async () => {
      const password = utf8Bytes('argon2-compatibility-test');
      const salt = new Uint8Array(16);
      salt.fill(0x5a);
      const expected = argon2id(password, salt, { t: 1, m: 32, p: 1, dkLen: 32 }) as Uint8Array;
      const passwordBuffer = new ArrayBuffer(password.length);
      const saltBuffer = new ArrayBuffer(salt.length);
      new Uint8Array(passwordBuffer).set(password);
      new Uint8Array(saltBuffer).set(salt);
      const actual = new Uint8Array(await ohosArgon2(passwordBuffer, saltBuffer, 32, 1, 32, 1, 2, 0x13));
      expect(hexForTest(actual)).assertEqual(hexForTest(expected));
      password.fill(0);
      salt.fill(0);
      actual.fill(0);
      expected.fill(0);
    });
}
