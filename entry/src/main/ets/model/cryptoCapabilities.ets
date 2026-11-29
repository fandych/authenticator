export function requireKeyDerivation(): void {
  if (!canIUse('SystemCapability.Security.CryptoFramework.Kdf')) {
    throw new Error('Key derivation is not supported on this device.');
  }
}

export function requireSymmetricEncryption(): void {
  if (!canIUse('SystemCapability.Security.CryptoFramework.Key.SymKey') ||
    !canIUse('SystemCapability.Security.CryptoFramework.Cipher')) {
    throw new Error('Symmetric encryption is not supported on this device.');
  }
}

export function requireSecureRandom(): void {
  if (!canIUse('SystemCapability.Security.CryptoFramework.Rand')) {
    throw new Error('Secure random generation is not supported on this device.');
  }
}
