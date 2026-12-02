import { fileIo } from '@kit.CoreFileKit';
import { LocalizedUiError } from '../shared/IndexTypes';
import * as IndexStateHelpers from '../shared/IndexStateHelpers';
import * as AccountActions from './AccountActions';
import { type IndexPageContext } from '../shared/IndexTypes';

export function readFile(page: IndexPageContext, uri: string, maximumSize: number = 16 * 1024 * 1024,
    fileType: string = IndexStateHelpers.tr(page, 'ui_030')): Uint8Array {
    try {
      const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      try {
        const stat = fileIo.statSync(file.fd);
        if (stat.size <= 0 || stat.size > maximumSize) {
          throw new LocalizedUiError(IndexStateHelpers.tr(page, 'file_empty', [fileType]));
        }
        const buffer = new ArrayBuffer(stat.size);
        const bytesRead = fileIo.readSync(file.fd, buffer);
        if (bytesRead !== stat.size) {
          throw new LocalizedUiError(IndexStateHelpers.tr(page, 'file_incomplete', [fileType]));
        }
        return new Uint8Array(buffer);
      } finally {
        fileIo.closeSync(file);
      }
    } catch (error) {
      throw new LocalizedUiError(IndexStateHelpers.tr(page, 'file_read_error', [fileType, AccountActions.errorMessage(page, error)]));
    }
  }

export function writeFile(page: IndexPageContext, uri: string, bytes: Uint8Array): void {
    try {
      const file = fileIo.openSync(uri, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.TRUNC);
      try {
        const bytesWritten = fileIo.writeSync(file.fd, bytes.buffer);
        if (bytesWritten !== bytes.length) {
          throw new LocalizedUiError(IndexStateHelpers.tr(page, 'ui_031'));
        }
      } finally {
        fileIo.closeSync(file);
      }
    } catch (error) {
      throw new LocalizedUiError(IndexStateHelpers.tr(page, 'file_write_error', [AccountActions.errorMessage(page, error)]));
    }
  }
