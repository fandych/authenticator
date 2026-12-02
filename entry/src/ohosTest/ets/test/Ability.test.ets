import { describe } from '@ohos/hypium';
import { registerOtpTests } from './AbilityTestOtp';
import { registerBasicImportTests } from './AbilityTestImportBasic';
import { registerEncryptedImportTests } from './AbilityTestImportEncrypted';
import { registerBackupTests } from './AbilityTestBackup';

export default function abilityTest() {
  describe('Harmony Authenticator emulator tests', () => {
    registerOtpTests();
    registerBasicImportTests();
    registerEncryptedImportTests();
    registerBackupTests();
  });
}
