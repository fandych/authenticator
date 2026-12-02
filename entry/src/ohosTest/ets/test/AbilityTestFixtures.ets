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

export function testAuthenticator(type: AuthenticatorType, secret: string): AuthenticatorRecord {
  const record = createAuthenticator(type);
  record.issuer = 'Test';
  record.secret = secret;
  return record;
}

export async function encryptAesGcmForTest(keyBytes: Uint8Array, iv: Uint8Array, plaintext: Uint8Array,
  aad: Uint8Array = new Uint8Array(0)): Promise<Uint8Array> {
  const key = await cryptoFramework.createSymKeyGenerator('AES256').convertKey({ data: keyBytes });
  const cipher = cryptoFramework.createCipher('AES256|GCM|NoPadding');
  const params: cryptoFramework.GcmParamsSpec = {
    algName: 'GcmParamsSpec',
    iv: { data: iv },
    aad: { data: aad },
    authTag: { data: new Uint8Array(0) }
  };
  await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, key, params);
  return (await cipher.doFinal({ data: plaintext })).data;
}

export async function encryptAesCbcForTest(keyBytes: Uint8Array, iv: Uint8Array, plaintext: Uint8Array): Promise<Uint8Array> {
  const key = await cryptoFramework.createSymKeyGenerator('AES256').convertKey({ data: keyBytes });
  const cipher = cryptoFramework.createCipher('AES256|CBC|PKCS7');
  const params: cryptoFramework.IvParamsSpec = { algName: 'IvParamsSpec', iv: { data: iv } };
  await cipher.init(cryptoFramework.CryptoMode.ENCRYPT_MODE, key, params);
  return (await cipher.doFinal({ data: plaintext })).data;
}

export function base64ForTest(data: Uint8Array): string {
  return new util.Base64Helper().encodeToStringSync(data);
}

export function hexForTest(data: Uint8Array): string {
  let text = '';
  for (const byte of data) {
    text += byte.toString(16).padStart(2, '0');
  }
  return text;
}

export function concatForTest(left: Uint8Array, right: Uint8Array): Uint8Array {
  const result = new Uint8Array(left.length + right.length);
  result.set(left);
  result.set(right, left.length);
  return result;
}

export function derGcmParametersForTest(iv: Uint8Array): Uint8Array {
  const result = new Uint8Array(2 + 2 + iv.length + 3);
  result[0] = 0x30;
  result[1] = 2 + iv.length + 3;
  result[2] = 0x04;
  result[3] = iv.length;
  result.set(iv, 4);
  result[4 + iv.length] = 0x02;
  result[5 + iv.length] = 1;
  result[6 + iv.length] = 128;
  return result;
}

export function freeOtpStringMapForTest(pairs: Array<FreeOtpMapPair>): Uint8Array {
  const bytes: Array<number> = [0xac, 0xed, 0x00, 0x05, 0x77, 0x04, 0x00, 0x00, 0x00, pairs.length];
  for (const pair of pairs) {
    for (const value of [pair.key, pair.value]) {
      const encoded = utf8Bytes(value);
      bytes.push(0x74, (encoded.length >>> 8) & 0xff, encoded.length & 0xff);
      for (const byte of encoded) {
        bytes.push(byte);
      }
    }
  }
  return new Uint8Array(bytes);
}

export interface AndOtpTestToken {
  type: string;
  secret: string;
  issuer: string;
  label: string;
  algorithm: string;
  digits: number;
}

export interface FreeOtpPlusTestToken {
  type: string;
  secret: string;
  issuerExt: string;
  label: string;
  algo: string;
}

export interface FreeOtpPlusTestBackup {
  tokens: Array<FreeOtpPlusTestToken>;
}

export interface ProtonTestContent {
  uri: string;
  name: string;
  entry_type: string;
}

export interface ProtonTestEntry {
  content: ProtonTestContent;
}

export interface ProtonTestBackup {
  version: number;
  entries: Array<ProtonTestEntry>;
}

export interface LastPassTestFolder {
  id: string;
  name: string;
}

export interface LastPassTestFolderData {
  folderId: string;
  position: number;
}

export interface LastPassTestAccount {
  issuerName: string;
  userName: string;
  secret: string;
  timeStep: number;
  digits: number;
  algorithm: string;
  folderData: LastPassTestFolderData;
}

export interface LastPassTestBackup {
  version: number;
  folders: Array<LastPassTestFolder>;
  accounts: Array<LastPassTestAccount>;
}

export interface LargeBackupAuthenticator {
  Type: number;
  Issuer: string;
  Secret: string;
  Algorithm: number;
  Digits: number;
  Period: number;
  Counter: number;
  Ranking: number;
  CopyCount: number;
}

export interface LargeBackupDocument {
  Authenticators: Array<LargeBackupAuthenticator>;
}

export interface AegisGcmParams {
  nonce: string;
  tag: string;
}

export interface AegisPasswordSlot {
  type: number;
  key: string;
  key_params: AegisGcmParams;
  salt: string;
  n: number;
  r: number;
  p: number;
}

export interface AegisHeader {
  params: AegisGcmParams;
  slots: Array<AegisPasswordSlot>;
}

export interface AegisInfo {
  secret: string;
  algo: string;
  digits: number;
  period: number;
  counter: number;
  pin: string;
}

export interface AegisEntry {
  type: string;
  name: string;
  issuer: string;
  group: string;
  icon: string;
  info: AegisInfo;
}

export interface AegisDatabase {
  entries: Array<AegisEntry>;
}

export interface AegisBackup {
  version: number;
  header: AegisHeader;
  db: string;
}

export interface TwoFasOtp {
  account: string;
  issuer: string;
  digits: number;
  period: number;
  algorithm: string;
  counter: number;
  tokenType: string;
}

export interface TwoFasService {
  name: string;
  secret: string;
  otp: TwoFasOtp;
  groupId: string;
}

export interface TwoFasGroup {
  id: string;
  name: string;
}

export interface TwoFasBackup {
  servicesEncrypted: string;
  groups: Array<TwoFasGroup>;
}

export interface BitwardenFolder {
  id: string;
  name: string;
}

export interface BitwardenLogin {
  username: string;
  totp: string;
}

export interface BitwardenItem {
  id: string;
  type: number;
  name: string;
  folderId: string;
  login: BitwardenLogin;
}

export interface BitwardenVault {
  folders: Array<BitwardenFolder>;
  items: Array<BitwardenItem>;
}

export interface BitwardenEncryptedExport {
  encrypted: boolean;
  passwordProtected: boolean;
  kdfType: number;
  kdfIterations: number;
  salt: string;
  data: string;
}

export interface EnteKdfParams {
  memLimit: number;
  opsLimit: number;
  salt: string;
}

export interface EnteBackupFixture {
  version: number;
  kdfParams: EnteKdfParams;
  encryptionNonce: string;
  encryptedData: string;
}

export interface FreeOtpEncryptedValue {
  mCipher: string;
  mParameters: string;
  mToken: string;
  mCipherText: string;
}

export interface FreeOtpMasterFixture {
  mAlgorithm: string;
  mIterations: number;
  mSalt: string;
  mEncryptedKey: string;
}

export interface FreeOtpTokenFixture {
  mToken: string;
  mType: string;
  mIssuer: string;
  mLabel: string;
  mAlgorithm: string;
  mDigits: number;
}

export interface FreeOtpPairedFixture {
  key: string;
}

export interface FreeOtpMapPair {
  key: string;
  value: string;
}

export interface TotpAuthenticatorFixture {
  issuer: string;
  name: string;
  key: string;
  digits: string;
  period: string;
  base: number;
}

