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

export function registerBasicImportTests(): void {
    it('detects supported import formats and leaves ambiguous files for selection', 0, () => {
      expect(detectImportFormat(utf8Bytes('AUTHENTICATORPROencrypted'))).assertEqual('stratum');
      expect(detectImportFormat(utf8Bytes('AuthenticatorProencrypted'))).assertEqual('stratum');
      expect(detectImportFormat(utf8Bytes('{"Authenticators":[]}'))).assertEqual('stratum');
      expect(detectImportFormat(utf8Bytes('\uFEFF\n otpauth://totp/Test?secret=JBSWY3DPEHPK3PXP')))
        .assertEqual('uri-list');
      expect(detectImportFormat(utf8Bytes('[{"type":"TOTP","secret":"JBSWY3DPEHPK3PXP"}]')))
        .assertEqual('andotp');
      expect(detectImportFormat(utf8Bytes('{"version":1,"db":{"entries":[]}}'))).assertEqual('aegis');
      expect(detectImportFormat(utf8Bytes('{"servicesEncrypted":"ciphertext"}'))).assertEqual('twofas');
      expect(detectImportFormat(utf8Bytes('{"version":1,"kdfParams":{}}'))).assertEqual('ente');
      expect(detectImportFormat(utf8Bytes('{"encrypted":true}'))).assertEqual('bitwarden');
      expect(detectImportFormat(utf8Bytes('{"tokens":[]}'))).assertEqual('freeotp-plus');
      expect(detectImportFormat(utf8Bytes('{"version":1,"entries":[]}'))).assertEqual('proton');
      expect(detectImportFormat(utf8Bytes('{"version":3,"accounts":[]}'))).assertEqual('lastpass');
      expect(detectImportFormat(new Uint8Array([0xac, 0xed, 0, 5]))).assertEqual('freeotp');
      expect(detectImportFormat(new Uint8Array([0x03, 0xd9, 0xa2, 0x9a]))).assertEqual('keepass');
      expect(detectImportFormat(new Uint8Array([0x50, 0x4b, 0x03, 0x04]))).assertEqual('winauth');
      expect(detectImportFormat(utf8Bytes('encrypted data'))).assertEqual('unknown');
      expect(detectImportFormat(utf8Bytes('{"unrecognized":true}'))).assertEqual('unknown');
      expect(detectImportFormat(utf8Bytes('[]'))).assertEqual('unknown');
    });

    it('imports WinAuth ZIPs containing OTP URI lists', 0, async () => {
      const archive = new util.Base64Helper().decodeSync(
        'UEsDBBQAAAAAAIi7eF39FDPwKwAAACsAAAAKAAAAYmFja3VwLnR4dG90cGF1dGg6Ly90b3RwL1Rlc3Q/c2VjcmV0PUpCU1dZM0RQRUhQSzNQWFBQSwECFAAUAAAAAACIu3hd/RQz8CsAAAArAAAACgAAAAAAAAAAAAAAgAEAAAAAYmFja3VwLnR4dFBLBQYAAAAAAQABADgAAABTAAAAAAA='
      );
      const imported = await convertExternalBackup('winauth', archive);
      expect(imported.vault.authenticators.length).assertEqual(1);
      expect(imported.vault.authenticators[0].issuer).assertEqual('Test');
      expect(imported.vault.authenticators[0].secret).assertEqual('JBSWY3DPEHPK3PXP');

      const deflatedArchive = new util.Base64Helper().decodeSync(
        'UEsDBBQAAAAIAGoKeV39FDPwLQAAACsAAAAKAAAAYmFja3VwLnR4dMsvKUgsLcmw0tcvyS8p0A9JLS6xL05NLkotsfVyCg6PNHYJcPUI8DYOiAgAAFBLAQIUABQAAAAIAGoKeV39FDPwLQAAACsAAAAKAAAAAAAAAAAAAACAAQAAAABiYWNrdXAudHh0UEsFBgAAAAABAAEAOAAAAFUAAAAAAA=='
      );
      const deflatedImport = await convertExternalBackup('winauth', deflatedArchive);
      expect(deflatedImport.vault.authenticators.length).assertEqual(1);
    });

    it('imports plaintext andOTP, FreeOTP+, Proton, and LastPass backups', 0, async () => {
      const secret = 'JBSWY3DPEHPK3PXP';
      const andOtpToken: AndOtpTestToken = {
        type: 'TOTP',
        secret,
        issuer: 'andOTP',
        label: 'alice',
        algorithm: 'SHA1',
        digits: 6
      };
      const andOtp = await convertExternalBackup('andotp', utf8Bytes(JSON.stringify([andOtpToken])));
      expect(andOtp.vault.authenticators[0].issuer).assertEqual('andOTP');

      const freeOtpPlusToken: FreeOtpPlusTestToken = {
        type: 'TOTP',
        secret,
        issuerExt: 'FreeOTP',
        label: 'bob',
        algo: 'SHA1'
      };
      const freeOtpPlusBackup: FreeOtpPlusTestBackup = { tokens: [freeOtpPlusToken] };
      const freeOtpPlus = await convertExternalBackup('freeotp-plus', utf8Bytes(JSON.stringify(freeOtpPlusBackup)));
      expect(freeOtpPlus.vault.authenticators[0].username).assertEqual('bob');

      const uri = 'otpauth://totp/Proton%3Acarol?secret=JBSWY3DPEHPK3PXP&issuer=Proton';
      const protonContent: ProtonTestContent = { uri, name: 'carol', entry_type: 'Totp' };
      const protonEntry: ProtonTestEntry = {
        content: protonContent
      };
      const protonBackup: ProtonTestBackup = {
        version: 1,
        entries: [protonEntry]
      };
      const proton = await convertExternalBackup('proton', utf8Bytes(JSON.stringify(protonBackup)));
      expect(proton.vault.authenticators[0].issuer).assertEqual('Proton');

      const folderData: LastPassTestFolderData = { folderId: 'work', position: 0 };
      const lastPassAccount: LastPassTestAccount = {
        issuerName: 'LastPass',
        userName: 'dave',
        secret,
        timeStep: 30,
        digits: 6,
        algorithm: 'SHA1',
        folderData
      };
      const lastPassFolder: LastPassTestFolder = { id: 'work', name: 'Work' };
      const lastPassBackup: LastPassTestBackup = {
        version: 3,
        folders: [lastPassFolder],
        accounts: [lastPassAccount]
      };
      const lastPass = await convertExternalBackup('lastpass', utf8Bytes(JSON.stringify(lastPassBackup)));
      expect(lastPass.vault.authenticators[0].categoryId.length > 0).assertTrue();
    });

    it('imports detected JSON backups with a UTF-8 BOM', 0, async () => {
      const data = utf8Bytes('\uFEFF[{"type":"TOTP","secret":"JBSWY3DPEHPK3PXP","issuer":"Test"}]');
      expect(detectImportFormat(data)).assertEqual('andotp');
      const imported = await convertExternalBackup('andotp', data);
      expect(imported.vault.authenticators[0].issuer).assertEqual('Test');
      const stratum = utf8Bytes('\uFEFF{"Authenticators":[]}');
      expect(detectImportFormat(stratum)).assertEqual('stratum');
      const restored = await decryptAuthPro(stratum, '');
      expect(restored.authenticators.length).assertEqual(0);
    });

    it('imports encrypted FreeOTP and TOTP Authenticator backups', 0, async () => {
      const password = 'freeotp-test-password';
      const salt = new Uint8Array(16);
      salt.fill(0x12);
      const iterations = 10;
      const kdf = cryptoFramework.createKdf('PBKDF2|SHA1');
      const spec: cryptoFramework.PBKDF2Spec = {
        algName: 'PBKDF2',
        password,
        salt,
        iterations,
        keySize: 32
      };
      const wrappingKey = (await kdf.generateSecret(spec)).data;
      const masterKey = new Uint8Array(32);
      masterKey.fill(0x42);
      const masterIv = new Uint8Array(12);
      masterIv.fill(0x21);
      const tokenIv = new Uint8Array(12);
      tokenIv.fill(0x31);
      const masterAd = utf8Bytes('masterKey');
      const tokenAd = utf8Bytes('token-1');
      const encryptedMaster = await encryptAesGcmForTest(wrappingKey, masterIv, masterKey, masterAd);
      const encryptedSecret = await encryptAesGcmForTest(masterKey, tokenIv,
        utf8Bytes('JBSWY3DPEHPK3PXP'), tokenAd);
      const masterPayload: FreeOtpEncryptedValue = {
        mCipher: 'AES/GCM/NoPadding',
        mParameters: base64ForTest(derGcmParametersForTest(masterIv)),
        mToken: 'masterKey',
        mCipherText: base64ForTest(encryptedMaster)
      };
      const tokenPayload: FreeOtpEncryptedValue = {
        mCipher: 'AES/GCM/NoPadding',
        mParameters: base64ForTest(derGcmParametersForTest(tokenIv)),
        mToken: 'token-1',
        mCipherText: base64ForTest(encryptedSecret)
      };
      const master: FreeOtpMasterFixture = {
        mAlgorithm: 'PBKDF2withHmacSHA1',
        mIterations: iterations,
        mSalt: base64ForTest(salt),
        mEncryptedKey: JSON.stringify(masterPayload)
      };
      const token: FreeOtpTokenFixture = {
        mToken: 'token-1',
        mType: 'TOTP',
        mIssuer: 'FreeOTP',
        mLabel: 'alice',
        mAlgorithm: 'SHA1',
        mDigits: 6
      };
      const paired: FreeOtpPairedFixture = { key: JSON.stringify(tokenPayload) };
      const serialized = freeOtpStringMapForTest([
        { key: 'masterKey', value: JSON.stringify(master) },
        { key: 'token-1-token', value: JSON.stringify(token) },
        { key: 'token-1', value: JSON.stringify(paired) }
      ]);
      const freeOtp = await convertExternalBackup('freeotp', serialized, password);
      expect(freeOtp.vault.authenticators.length).assertEqual(1);
      expect(freeOtp.vault.authenticators[0].issuer).assertEqual('FreeOTP');
      expect(freeOtp.vault.authenticators[0].secret).assertEqual('JBSWY3DPEHPK3PXP');
      wrappingKey.fill(0);
      masterKey.fill(0);

      const totpPassword = 'totp-authenticator-password';
      const totpKey = sha256(utf8Bytes(totpPassword)) as Uint8Array;
      const totpAccount: TotpAuthenticatorFixture = {
        issuer: 'TOTP Authenticator',
        name: 'bob',
        key: '48656c6c6f21',
        digits: '6',
        period: '30',
        base: 16
      };
      const malformedWrapper = `xx${JSON.stringify([totpAccount])}ignored`;
      const encryptedTotp = await encryptAesCbcForTest(totpKey, new Uint8Array(16), utf8Bytes(malformedWrapper));
      const totp = await convertExternalBackup('totp-authenticator', utf8Bytes(base64ForTest(encryptedTotp)),
        totpPassword);
      expect(totp.vault.authenticators.length).assertEqual(1);
      expect(totp.vault.authenticators[0].issuer).assertEqual('TOTP Authenticator');
      totpKey.fill(0);
    });
}
