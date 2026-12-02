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

export function registerEncryptedImportTests(): void {
    it('decrypts encrypted andOTP backups with their documented envelope', 0, async () => {
      const password = 'andotp-test-password';
      const iterations = 10;
      const salt = new Uint8Array(12);
      const iv = new Uint8Array(12);
      for (let index = 0; index < salt.length; index++) {
        salt[index] = index + 1;
        iv[index] = index + 13;
      }
      const kdf = cryptoFramework.createKdf('PBKDF2|SHA1');
      const spec: cryptoFramework.PBKDF2Spec = {
        algName: 'PBKDF2',
        password,
        salt,
        iterations,
        keySize: 32
      };
      const keyBytes = (await kdf.generateSecret(spec)).data;
      const key = await cryptoFramework.createSymKeyGenerator('AES256').convertKey({ data: keyBytes });
      const cipher = cryptoFramework.createCipher('AES256|GCM|NoPadding');
      const params: cryptoFramework.GcmParamsSpec = {
        algName: 'GcmParamsSpec',
        iv: { data: iv },
        aad: { data: new Uint8Array(0) },
        authTag: { data: new Uint8Array(0) }
      };
      await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, key, params);
      const encryptedToken: AndOtpTestToken = {
        type: 'TOTP',
        issuer: 'Encrypted andOTP',
        label: 'alice',
        secret: 'JBSWY3DPEHPK3PXP',
        digits: 6,
        algorithm: 'SHA1'
      };
      const plaintext = utf8Bytes(JSON.stringify([encryptedToken]));
      const encrypted = (await cipher.doFinal({ data: plaintext })).data;
      const backup = new Uint8Array(4 + salt.length + iv.length + encrypted.length);
      backup[0] = 0;
      backup[1] = 0;
      backup[2] = 0;
      backup[3] = iterations;
      backup.set(salt, 4);
      backup.set(iv, 16);
      backup.set(encrypted, 28);
      const imported = await convertExternalBackup('andotp', backup, password);
      expect(imported.vault.authenticators[0].issuer).assertEqual('Encrypted andOTP');
      keyBytes.fill(0);
    });

    it('decrypts encrypted Aegis and 2FAS backups', 0, async () => {
      const aegisPassword = 'aegis-test-password';
      const salt = new Uint8Array(16);
      const slotNonce = new Uint8Array(12);
      const databaseNonce = new Uint8Array(12);
      for (let index = 0; index < salt.length; index++) {
        salt[index] = index + 1;
      }
      for (let index = 0; index < 12; index++) {
        slotNonce[index] = index + 20;
        databaseNonce[index] = index + 40;
      }
      const scrypt = cryptoFramework.createKdf('SCRYPT');
      const scryptSpec: cryptoFramework.ScryptSpec = {
        algName: 'SCRYPT',
        passphrase: aegisPassword,
        salt,
        n: 1024,
        r: 1,
        p: 1,
        maxMemory: 32 * 1024 * 1024,
        keySize: 32
      };
      const wrappingKey = (await scrypt.generateSecret(scryptSpec)).data;
      const masterKey = new Uint8Array(32);
      masterKey.fill(0x37);
      const encryptedMaster = await encryptAesGcmForTest(wrappingKey, slotNonce, masterKey);
      const aegisEntry: AegisEntry = {
        type: 'totp',
        name: 'alice',
        issuer: 'Aegis',
        group: 'Work',
        icon: '',
        info: {
          secret: 'JBSWY3DPEHPK3PXP',
          algo: 'SHA1',
          digits: 6,
          period: 30,
          counter: 0,
          pin: ''
        }
      };
      const database: AegisDatabase = { entries: [aegisEntry] };
      const encryptedDatabase = await encryptAesGcmForTest(masterKey, databaseNonce,
        utf8Bytes(JSON.stringify(database)));
      const slotParams: AegisGcmParams = {
        nonce: hexForTest(slotNonce),
        tag: hexForTest(encryptedMaster.subarray(encryptedMaster.length - 16))
      };
      const dbParams: AegisGcmParams = {
        nonce: hexForTest(databaseNonce),
        tag: hexForTest(encryptedDatabase.subarray(encryptedDatabase.length - 16))
      };
      const slot: AegisPasswordSlot = {
        type: 1,
        key: hexForTest(encryptedMaster.subarray(0, encryptedMaster.length - 16)),
        key_params: slotParams,
        salt: hexForTest(salt),
        n: 1024,
        r: 1,
        p: 1
      };
      const aegisBackup: AegisBackup = {
        version: 1,
        header: { params: dbParams, slots: [slot] },
        db: base64ForTest(encryptedDatabase.subarray(0, encryptedDatabase.length - 16))
      };
      const aegis = await convertExternalBackup('aegis', utf8Bytes(JSON.stringify(aegisBackup)), aegisPassword);
      expect(aegis.vault.authenticators[0].issuer).assertEqual('Aegis');
      expect(aegis.vault.categories[0].name).assertEqual('Work');
      wrappingKey.fill(0);
      masterKey.fill(0);

      const twoFasPassword = '2fas-test-password';
      const twoFasSalt = new Uint8Array(16);
      const twoFasIv = new Uint8Array(12);
      twoFasSalt.fill(0x51);
      twoFasIv.fill(0x26);
      const pbkdf = cryptoFramework.createKdf('PBKDF2|SHA256');
      const pbkdfSpec: cryptoFramework.PBKDF2Spec = {
        algName: 'PBKDF2',
        password: twoFasPassword,
        salt: twoFasSalt,
        iterations: 10_000,
        keySize: 32
      };
      const twoFasKey = (await pbkdf.generateSecret(pbkdfSpec)).data;
      const service: TwoFasService = {
        name: '2FAS account',
        secret: 'JBSWY3DPEHPK3PXP',
        otp: {
          account: 'bob',
          issuer: '2FAS',
          digits: 6,
          period: 30,
          algorithm: 'SHA1',
          counter: 0,
          tokenType: 'TOTP'
        },
        groupId: 'group-1'
      };
      const encryptedServices = await encryptAesGcmForTest(twoFasKey, twoFasIv,
        utf8Bytes(JSON.stringify([service])));
      const group: TwoFasGroup = { id: 'group-1', name: 'Personal' };
      const twoFasBackup: TwoFasBackup = {
        servicesEncrypted: `${base64ForTest(encryptedServices)}:${base64ForTest(twoFasSalt)}:${base64ForTest(twoFasIv)}`,
        groups: [group]
      };
      const twoFas = await convertExternalBackup('twofas', utf8Bytes(JSON.stringify(twoFasBackup)), twoFasPassword);
      expect(twoFas.vault.authenticators[0].issuer).assertEqual('2FAS');
      expect(twoFas.vault.categories[0].name).assertEqual('Personal');
      twoFasKey.fill(0);
    });

    it('decrypts password-protected Bitwarden exports', 0, async () => {
      const password = 'bitwarden-test-password';
      const saltText = 'synthetic-bitwarden-salt';
      const saltBytes = utf8Bytes(saltText);
      const kdf = cryptoFramework.createKdf('PBKDF2|SHA256');
      const spec: cryptoFramework.PBKDF2Spec = {
        algName: 'PBKDF2',
        password,
        salt: saltBytes,
        iterations: 10,
        keySize: 32
      };
      const masterKey = (await kdf.generateSecret(spec)).data;
      const encryptionKey = hkdf(sha256, masterKey, undefined, utf8Bytes('enc'), 32) as Uint8Array;
      const macKey = hkdf(sha256, masterKey, undefined, utf8Bytes('mac'), 32) as Uint8Array;
      const iv = new Uint8Array(16);
      iv.fill(0x24);
      const vault: BitwardenVault = {
        folders: [{ id: 'work', name: 'Work' }],
        items: [{
          id: 'item-1',
          type: 1,
          name: 'Bitwarden',
          folderId: 'work',
          login: { username: 'alice', totp: 'JBSWY3DPEHPK3PXP' }
        }]
      };
      const ciphertext = await encryptAesCbcForTest(encryptionKey, iv, utf8Bytes(JSON.stringify(vault)));
      const mac = hmac(sha256, macKey, concatForTest(iv, ciphertext)) as Uint8Array;
      const encryptedExport: BitwardenEncryptedExport = {
        encrypted: true,
        passwordProtected: true,
        kdfType: 0,
        kdfIterations: 10,
        salt: saltText,
        data: `2.${base64ForTest(iv)}|${base64ForTest(ciphertext)}|${base64ForTest(mac)}`
      };
      const imported = await convertExternalBackup('bitwarden', utf8Bytes(JSON.stringify(encryptedExport)), password);
      expect(imported.vault.authenticators.length).assertEqual(1);
      expect(imported.vault.authenticators[0].issuer).assertEqual('Bitwarden');
      expect(imported.vault.authenticators[0].username).assertEqual('alice');
      expect(imported.vault.categories[0].name).assertEqual('Work');
      masterKey.fill(0);
      encryptionKey.fill(0);
      macKey.fill(0);
      saltBytes.fill(0);
    });

    it('decrypts Ente Auth XChaCha20 backups', 0, async () => {
      const password = 'ente-test-password';
      const salt = new Uint8Array(16);
      const nonce = new Uint8Array(24);
      salt.fill(0x31);
      for (let index = 0; index < nonce.length; index++) {
        nonce[index] = index + 1;
      }
      const key = argon2id(utf8Bytes(password), salt, { t: 1, m: 8, p: 1, dkLen: 32 }) as Uint8Array;
      const plaintext = utf8Bytes('otpauth://totp/Ente%3Auser?secret=JBSWY3DPEHPK3PXP&issuer=Ente');
      const ciphertext = xchacha20poly1305(key, nonce).encrypt(plaintext);
      const kdfParams: EnteKdfParams = {
        memLimit: 8192,
        opsLimit: 1,
        salt: base64ForTest(salt)
      };
      const backup: EnteBackupFixture = {
        version: 1,
        kdfParams,
        encryptionNonce: base64ForTest(nonce),
        encryptedData: base64ForTest(ciphertext)
      };
      const imported = await convertExternalBackup('ente', utf8Bytes(JSON.stringify(backup)), password);
      expect(imported.vault.authenticators.length).assertEqual(1);
      expect(imported.vault.authenticators[0].issuer).assertEqual('Ente');
      key.fill(0);
      salt.fill(0);
    });

    it('imports KeePass entries containing OTP URIs', 0, async () => {
      kdbxweb.CryptoEngine.setArgon2Impl(ohosArgon2);
      const password = 'keepass-import-test';
      const credentials = new kdbxweb.Credentials(kdbxweb.ProtectedValue.fromString(password));
      const database = kdbxweb.Kdbx.create(credentials, 'Synthetic import');
      const group = database.createGroup(database.getDefaultGroup(), 'Work');
      const entry = database.createEntry(group);
      entry.setField('otp', 'otpauth://totp/KeePass%3Auser?secret=JBSWY3DPEHPK3PXP&issuer=KeePass');
      const bytes = new Uint8Array(await database.save());
      const imported = await convertExternalBackup('keepass', bytes, password);
      expect(imported.vault.authenticators.length).assertEqual(1);
      expect(imported.vault.authenticators[0].issuer).assertEqual('KeePass');
      expect(imported.vault.categories[0].name).assertEqual('Work');
    });
}
