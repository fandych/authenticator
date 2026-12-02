import { inflateRaw as decompressRawDeflate } from '@ohos/flate2';
import { ImportPasswordRequiredError, ExternalImportResult } from './importTypes';
import { TEXT_DECODER, errorText } from './importCommon';
import { convertUriList } from './importPlainFormats';
import { utf8Bytes } from './otp';

export async function convertWinAuth(data: Uint8Array, password: string): Promise<ExternalImportResult> {
  const uriList = await readWinAuthZip(data, password);
  try {
    return convertUriList(uriList);
  } finally {
    uriList.fill(0);
  }
}

interface WinAuthEntry {
  flags: number;
  method: number;
  crc: number;
  compressedSize: number;
  uncompressedSize: number;
  localOffset: number;
  dosTime: number;
}

async function readWinAuthZip(data: Uint8Array, password: string): Promise<Uint8Array> {
  const eocd = findZipEnd(data);
  const entryCount = readLittleEndian16(data, eocd + 10);
  let directoryOffset = readLittleEndian32(data, eocd + 16);
  for (let index = 0; index < entryCount; index++) {
    if (readLittleEndian32(data, directoryOffset) !== 0x02014b50) {
      throw new Error('The WinAuth ZIP file contains an invalid directory entry.');
    }
    const entry: WinAuthEntry = {
      flags: readLittleEndian16(data, directoryOffset + 8),
      method: readLittleEndian16(data, directoryOffset + 10),
      dosTime: readLittleEndian16(data, directoryOffset + 12),
      crc: readLittleEndian32(data, directoryOffset + 16),
      compressedSize: readLittleEndian32(data, directoryOffset + 20),
      uncompressedSize: readLittleEndian32(data, directoryOffset + 24),
      localOffset: readLittleEndian32(data, directoryOffset + 42)
    };
    const filenameLength = readLittleEndian16(data, directoryOffset + 28);
    const extraLength = readLittleEndian16(data, directoryOffset + 30);
    const commentLength = readLittleEndian16(data, directoryOffset + 32);
    const filenameOffset = directoryOffset + 46;
    const filename = TEXT_DECODER.decodeToString(data.subarray(filenameOffset, filenameOffset + filenameLength));
    directoryOffset = filenameOffset + filenameLength + extraLength + commentLength;
    if (filename.endsWith('/')) {
      continue;
    }
    if (entry.uncompressedSize > 16 * 1024 * 1024 ||
      entry.localOffset + 30 > data.length || entry.compressedSize > data.length) {
      throw new Error('The WinAuth ZIP entry is too large or truncated.');
    }
    if (readLittleEndian32(data, entry.localOffset) !== 0x04034b50) {
      throw new Error('The WinAuth ZIP file contains an invalid local header.');
    }
    const localNameLength = readLittleEndian16(data, entry.localOffset + 26);
    const localExtraLength = readLittleEndian16(data, entry.localOffset + 28);
    const compressedOffset = entry.localOffset + 30 + localNameLength + localExtraLength;
    if (compressedOffset + entry.compressedSize > data.length) {
      throw new Error('The WinAuth ZIP entry is truncated.');
    }
    let compressed = data.subarray(compressedOffset, compressedOffset + entry.compressedSize);
    const encryptedEntry = (entry.flags & 1) !== 0;
    if (encryptedEntry) {
      if (password.length === 0) {
        throw new ImportPasswordRequiredError();
      }
      const checkByte = (entry.flags & 8) !== 0 ? (entry.dosTime >>> 8) & 0xff : (entry.crc >>> 24) & 0xff;
      compressed = decryptZipCrypto(compressed, password, checkByte);
    }
    let cleartext: Uint8Array;
    if (entry.method === 0) {
      cleartext = compressed.slice();
    } else if (entry.method === 8) {
      cleartext = await inflateRaw(compressed, entry.uncompressedSize);
    } else {
      throw new Error(`The WinAuth ZIP uses unsupported compression method ${entry.method}.`);
    }
    if (cleartext.length !== entry.uncompressedSize || crc32(cleartext) !== entry.crc) {
      cleartext.fill(0);
      throw new Error('The WinAuth ZIP entry failed its integrity check.');
    }
    if (encryptedEntry) {
      compressed.fill(0);
    }
    return cleartext;
  }
  throw new Error('The WinAuth ZIP does not contain a backup file.');
}

function findZipEnd(data: Uint8Array): number {
  const minimum = Math.max(0, data.length - 65557);
  for (let index = data.length - 22; index >= minimum; index--) {
    if (readLittleEndian32(data, index) === 0x06054b50) {
      return index;
    }
  }
  throw new Error('The selected file is not a valid WinAuth ZIP backup.');
}

async function inflateRaw(data: Uint8Array, outputLength: number): Promise<Uint8Array> {
  const cleartext = decompressRawDeflate(data);
  if (cleartext.length !== outputLength) {
    cleartext.fill(0);
    throw new Error('The WinAuth ZIP entry could not be decompressed.');
  }
  return cleartext;
}

function decryptZipCrypto(encrypted: Uint8Array, password: string, checkByte: number): Uint8Array {
  if (encrypted.length < 12) {
    throw new Error('The encrypted WinAuth ZIP entry is incomplete.');
  }
  const keys = new Uint32Array([0x12345678, 0x23456789, 0x34567890]);
  const passwordBytes = utf8Bytes(password);
  for (const byte of passwordBytes) {
    updateZipCryptoKeys(keys, byte);
  }
  const plain = new Uint8Array(encrypted.length - 12);
  let headerCheck = 0;
  for (let index = 0; index < 12; index++) {
    headerCheck = decryptZipCryptoByte(keys, encrypted[index]);
  }
  if (headerCheck !== checkByte) {
    passwordBytes.fill(0);
    throw new ImportPasswordRequiredError('The WinAuth ZIP password is incorrect.');
  }
  for (let index = 12; index < encrypted.length; index++) {
    plain[index - 12] = decryptZipCryptoByte(keys, encrypted[index]);
  }
  passwordBytes.fill(0);
  return plain;
}

function decryptZipCryptoByte(keys: Uint32Array, encryptedByte: number): number {
  const temporary = (keys[2] | 2) >>> 0;
  const plainByte = encryptedByte ^ ((Math.imul(temporary, temporary ^ 1) >>> 8) & 0xff);
  updateZipCryptoKeys(keys, plainByte);
  return plainByte;
}

function updateZipCryptoKeys(keys: Uint32Array, value: number): void {
  keys[0] = crc32Byte(keys[0], value);
  keys[1] = (Math.imul((keys[1] + (keys[0] & 0xff)) >>> 0, 134775813) + 1) >>> 0;
  keys[2] = crc32Byte(keys[2], keys[1] >>> 24);
}

function crc32Byte(crc: number, value: number): number {
  let updated = (crc ^ value) >>> 0;
  for (let bit = 0; bit < 8; bit++) {
    updated = (updated & 1) !== 0 ? ((updated >>> 1) ^ 0xedb88320) >>> 0 : updated >>> 1;
  }
  return updated;
}

function crc32(data: Uint8Array): number {
  let result = 0xffffffff;
  for (const value of data) {
    result = crc32Byte(result, value);
  }
  return (result ^ 0xffffffff) >>> 0;
}

function readLittleEndian16(data: Uint8Array, offset: number): number {
  const low = data[offset];
  const high = data[offset + 1];
  if (low === undefined || high === undefined) {
    throw new Error('The ZIP file is truncated.');
  }
  return low | (high << 8);
}

function readLittleEndian32(data: Uint8Array, offset: number): number {
  const byte0 = data[offset];
  const byte1 = data[offset + 1];
  const byte2 = data[offset + 2];
  const byte3 = data[offset + 3];
  if (byte0 === undefined || byte1 === undefined || byte2 === undefined || byte3 === undefined) {
    throw new Error('The ZIP file is truncated.');
  }
  return (byte0 | (byte1 << 8) | (byte2 << 16) | (byte3 << 24)) >>> 0;
}

