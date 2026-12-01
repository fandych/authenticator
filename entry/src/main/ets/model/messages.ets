const ERROR_MESSAGES: Map<string, string> = new Map([
  ['Unable to access the application context.', '无法访问应用上下文。'],
  ['The local data store is not ready yet.', '本地数据尚未准备好，请稍后重试。'],
  ['Issuer is required and must be 32 characters or fewer.', '请输入发行方，长度不能超过 32 个字符。'],
  ['Account name must be 40 characters or fewer.', '账号名称不能超过 40 个字符。'],
  ['TOTP codes must contain 6 to 10 digits.', 'TOTP 验证码位数必须为 6 至 10 位。'],
  ['HOTP codes must contain 6 to 8 digits.', 'HOTP 验证码位数必须为 6 至 8 位。'],
  ['The time period must be a positive whole number.', '时间间隔必须为正整数。'],
  ['mOTP requires a 4-character PIN.', 'mOTP 需要 4 位 PIN。'],
  ['Yandex PINs must contain 4 to 16 characters.', 'Yandex PIN 必须为 4 至 16 位。'],
  ['The counter must be a non-negative whole number.', '计数器必须为非负整数。'],
  ['mOTP secrets must contain at least 16 hexadecimal characters.', 'mOTP 密钥至少需要 16 个十六进制字符。'],
  ['The secret must be a valid Base32 value.', '密钥必须是有效的 Base32 格式。'],
  ['Yandex secrets must contain at least 16 bytes.', 'Yandex 密钥至少需要 16 字节。'],
  ['The secret cannot be empty.', '密钥不能为空。'],
  ['An issuer and secret are required to create a QR code.', '生成二维码需要发行方和密钥。'],
  ['Use an otpauth:// or motp:// URI.', '请输入 otpauth:// 或 motp:// 链接。'],
  ['This OTP URI is incomplete.', '验证器链接不完整。'],
  ['This OTP URI uses an unsupported code type.', '验证器链接使用了不支持的验证码类型。'],
  ['This OTP URI is missing its secret.', '验证器链接缺少密钥。'],
  ['This OTP URI uses an unsupported hash algorithm.', '验证器链接使用了不支持的哈希算法。'],
  ['This mOTP URI is missing its secret.', 'mOTP 链接缺少密钥。'],
  ['This mOTP URI must contain an issuer and account name.', 'mOTP 链接必须包含发行方和账号名称。'],
  ['Yandex PIN length must be between 4 and 16.', 'Yandex PIN 必须为 4 至 16 位。'],
  ['The OTP counter is invalid.', '验证码计数器无效。'],
  ['The selected import file is empty or too large.', '所选导入文件为空或过大。'],
  ['The selected import format is not supported.', '不支持所选的导入格式。'],
  ['Choose an import file first.', '请先选择导入文件。'],
  ['Choose a backup file first.', '请先选择备份文件。'],
  ['Choose a Stratum backup file first.', '请先选择 Stratum 备份文件。'],
  ['The application is not ready to import an icon pack.', '应用尚未准备好导入图标包，请稍后重试。'],
  ['The selected default icon is not available.', '所选默认图标不可用。'],
  ['The selected file does not contain supported authenticator accounts.', '所选文件不包含支持的验证器账号。'],
  ['Enter the password for this backup.', '请输入备份密码。'],
  ['Enter the backup password.', '请输入备份密码。'],
  ['Enter a password for the backup.', '请设置备份密码。'],
  ['The password is incorrect or the backup is damaged.', '密码错误或备份文件已损坏。'],
  ['The selected backup is too large.', '所选备份文件过大。'],
  ['The selected FUN backup is incomplete.', '所选 FUN 备份文件不完整。'],
  ['The selected strong backup is incomplete.', '所选加密备份文件不完整。'],
  ['The selected legacy backup is incomplete.', '所选旧版备份文件不完整。'],
  ['The selected FUN backup has an unsupported format or version.', '所选 FUN 备份的格式或版本不受支持。'],
  ['The selected FUN backup does not contain valid vault data.', '所选 FUN 备份不包含有效的账号数据。'],
  ['The selected FUN backup could not be parsed.', '无法解析所选 FUN 备份文件。'],
  ['The selected backup could not be parsed.', '无法解析所选备份文件。'],
  ['The FUN backup is too large to export.', 'FUN 备份过大，无法导出。'],
  ['The backup does not contain an authenticator list.', '备份文件不包含账号清单。'],
  ['The backup contains an invalid category.', '备份文件包含无效分组。'],
  ['The backup contains duplicate authenticator secrets.', '备份文件包含重复密钥。'],
  ['The backup references a category that does not exist.', '备份文件引用了不存在的分组。'],
  ['The backup contains an unsupported authenticator type.', '备份文件包含不支持的验证器类型。'],
  ['The backup contains an unsupported hash algorithm.', '备份文件包含不支持的哈希算法。'],
  ['The backup contains an invalid entry.', '备份文件包含无效记录。'],
  ['The selected file is not a supported image.', '所选文件不是支持的图片格式。'],
  ['The selected icon pack is empty or too large.', '所选图标包为空或过大。'],
  ['The selected file is not a valid Stratum icon pack.', '所选文件不是有效的 Stratum 图标包。'],
  ['This icon-pack source is not a valid web address.', '图标包来源不是有效的网址。'],
  ['The selected authenticator no longer exists.', '所选账号已不存在。'],
  ['The migration QR code does not contain any accounts.', '迁移二维码不包含账号。'],
  ['The migration QR code is truncated.', '迁移二维码数据不完整。'],
  ['This is not a Google Authenticator migration URI.', '这不是有效的迁移链接。'],
  ['The migration URI is missing its data field.', '迁移链接缺少数据。'],
  ['A migration account has an empty secret.', '迁移账号的密钥为空。'],
  ['A migration account uses an unsupported OTP type.', '迁移账号使用了不支持的验证码类型。'],
  ['A migration account uses an unsupported hash algorithm.', '迁移账号使用了不支持的哈希算法。'],
  ['Key derivation is not supported on this device.', '此设备不支持密钥派生。'],
  ['Symmetric encryption is not supported on this device.', '此设备不支持对称加密。'],
  ['Secure random generation is not supported on this device.', '此设备不支持安全随机数生成。'],
  ['Unsupported token type.', '不支持此验证码类型。'],
  ['Only hexadecimal secrets are supported.', '仅支持十六进制密钥。'],
  ['There are no accounts to export.', '没有账号可导出。'],
  ['Argon2id returned an invalid backup key.', 'Argon2id 返回了无效的备份密钥。'],
  ['The selected icon pack contains an invalid or duplicate icon.', '所选图标包包含无效或重复的图标。'],
  ['The selected icon pack contains an invalid icon entry.', '所选图标包包含无效的图标记录。'],
  ['The selected icon pack contains an unsupported image.', '所选图标包包含不支持的图片。'],
  ['The selected file contains an invalid icon pack encoding.', '所选文件的图标包编码无效。'],
  ['The selected file contains a truncated icon pack entry.', '所选文件的图标包记录不完整。'],
  ['The selected file contains an unsupported icon pack encoding.', '所选文件的图标包编码不受支持。'],
  ['The application context is required to read Authenticator Plus backups.', '读取 Authenticator Plus 备份需要应用上下文。'],
  ['The andOTP encrypted backup is incomplete.', 'andOTP 加密备份不完整。'],
  ['The andOTP backup contains an invalid iteration count.', 'andOTP 备份的迭代次数无效。'],
  ['The andOTP password is incorrect or the file is damaged.', 'andOTP 密码错误或文件已损坏。'],
  ['The FreeOTP backup does not contain its master key.', 'FreeOTP 备份缺少主密钥。'],
  ['The FreeOTP password is incorrect or the backup is damaged.', 'FreeOTP 密码错误或备份已损坏。'],
  ['The token does not have a matching encrypted key.', '令牌没有匹配的加密密钥。'],
  ['The WinAuth ZIP file contains an invalid directory entry.', 'WinAuth ZIP 文件包含无效的目录记录。'],
  ['The WinAuth ZIP entry is too large or truncated.', 'WinAuth ZIP 记录过大或不完整。'],
  ['The WinAuth ZIP file contains an invalid local header.', 'WinAuth ZIP 文件包含无效的本地文件头。'],
  ['The WinAuth ZIP entry is truncated.', 'WinAuth ZIP 记录不完整。'],
  ['The WinAuth ZIP entry failed its integrity check.', 'WinAuth ZIP 记录未通过完整性检查。'],
  ['The WinAuth ZIP does not contain a backup file.', 'WinAuth ZIP 不包含备份文件。'],
  ['The selected file is not a valid WinAuth ZIP backup.', '所选文件不是有效的 WinAuth ZIP 备份。'],
  ['The WinAuth ZIP entry could not be decompressed.', '无法解压 WinAuth ZIP 记录。'],
  ['The encrypted WinAuth ZIP entry is incomplete.', '加密的 WinAuth ZIP 记录不完整。'],
  ['The WinAuth ZIP password is incorrect.', 'WinAuth ZIP 密码错误。'],
  ['The ZIP file is truncated.', 'ZIP 文件不完整。'],
  ['The KeePass password is incorrect or the database is damaged.', 'KeePass 密码错误或数据库已损坏。'],
  ['The FreeOTP encrypted value is incomplete.', 'FreeOTP 加密数据不完整。'],
  ['The FreeOTP cipher parameters are not a DER sequence.', 'FreeOTP 加密参数不是 DER 序列。'],
  ['The FreeOTP cipher parameters contain an invalid IV.', 'FreeOTP 加密参数中的初始化向量无效。'],
  ['The FreeOTP cipher parameters contain an invalid MAC length.', 'FreeOTP 加密参数中的 MAC 长度无效。'],
  ['The FreeOTP cipher parameters specify an unsupported MAC length.', 'FreeOTP 加密参数中的 MAC 长度不受支持。'],
  ['The FreeOTP serialized backup is truncated.', 'FreeOTP 序列化备份不完整。'],
  ['The FreeOTP serialized string is truncated.', 'FreeOTP 序列化字符串不完整。'],
  ['The selected file is not a supported FreeOTP backup.', '所选文件不是受支持的 FreeOTP 备份。'],
  ['The FreeOTP backup contains an invalid Java UTF string.', 'FreeOTP 备份包含无效的 Java UTF 字符串。'],
  ['The FreeOTP DER parameters are truncated.', 'FreeOTP DER 参数不完整。'],
  ['The FreeOTP DER parameters contain an invalid length.', 'FreeOTP DER 参数的长度无效。'],
  ['This Aegis backup version is not supported.', '此 Aegis 备份版本不受支持。'],
  ['The Aegis backup does not contain an entry list.', 'Aegis 备份不包含记录清单。'],
  ['The Aegis backup does not contain password slots.', 'Aegis 备份不包含密码槽。'],
  ['The Aegis backup does not contain a password slot.', 'Aegis 备份不包含密码槽。'],
  ['The Aegis password is incorrect or the file is damaged.', 'Aegis 密码错误或文件已损坏。'],
  ['The Aegis password is incorrect or the backup is damaged.', 'Aegis 密码错误或备份已损坏。'],
  ['The encrypted 2FAS backup has an invalid format.', '加密的 2FAS 备份格式无效。'],
  ['The 2FAS password is incorrect or the file is damaged.', '2FAS 密码错误或文件已损坏。'],
  ['The 2FAS backup does not contain a service list.', '2FAS 备份不包含服务清单。'],
  ['The TOTP Authenticator password is incorrect or the file is damaged.', 'TOTP Authenticator 密码错误或文件已损坏。'],
  ['The TOTP Authenticator backup is incomplete.', 'TOTP Authenticator 备份不完整。'],
  ['The TOTP Authenticator backup does not contain an account list.', 'TOTP Authenticator 备份不包含账号清单。'],
  ['The Authenticator Plus database could not be copied completely.', 'Authenticator Plus 数据库未能完整复制。'],
  ['The FreeOTP+ backup does not contain a token list.', 'FreeOTP+ 备份不包含令牌清单。'],
  ['The Proton Authenticator backup format is unsupported.', 'Proton Authenticator 备份格式不受支持。'],
  ['The LastPass Authenticator backup format is unsupported.', 'LastPass Authenticator 备份格式不受支持。'],
  ['Bitwarden account-restricted exports are not supported.', '不支持 Bitwarden 限制账号的导出文件。'],
  ['This Bitwarden key-derivation mode is not supported.', '不支持此 Bitwarden 密钥派生模式。'],
  ['The encrypted Bitwarden export has an invalid data field.', '加密的 Bitwarden 导出文件包含无效的数据字段。'],
  ['The Bitwarden password is incorrect or the export is damaged.', 'Bitwarden 密码错误或导出文件已损坏。'],
  ['The Bitwarden export does not contain a vault item list.', 'Bitwarden 导出文件不包含保险库项目清单。'],
  ['This Ente Auth backup version is not supported.', '此 Ente Auth 备份版本不受支持。'],
  ['The Ente Auth password is incorrect or the backup is damaged.', 'Ente Auth 密码错误或备份已损坏。'],
  ['The encrypted backup header is incomplete.', '加密备份文件头不完整。'],
  ['The backup contains unsafe key derivation parameters.', '备份包含不安全的密钥派生参数。'],
  ['The backup contains unsafe Argon2id parameters.', '备份包含不安全的 Argon2id 参数。'],
  ['Argon2id returned an invalid import key.', 'Argon2id 返回了无效的导入密钥。'],
  ['The Aegis backup contains unsafe scrypt parameters.', 'Aegis 备份包含不安全的 scrypt 参数。'],
  ['The encrypted backup contains invalid AES-GCM parameters.', '加密备份包含无效的 AES-GCM 参数。'],
  ['The encrypted backup is incomplete.', '加密备份不完整。'],
  ['The encrypted backup contains invalid AES-CBC parameters.', '加密备份包含无效的 AES-CBC 参数。'],
  ['The Ente Auth backup contains invalid XChaCha20 parameters.', 'Ente Auth 备份包含无效的 XChaCha20 参数。'],
  ['The backup contains invalid hexadecimal data.', '备份包含无效的十六进制数据。'],
  ['The migration QR code contains an unsupported integer.', '迁移二维码包含不支持的整数。'],
  ['The migration QR code contains an invalid protobuf value.', '迁移二维码包含无效的 protobuf 值。'],
  ['The migration QR code contains an unsupported protobuf field.', '迁移二维码包含不支持的 protobuf 字段。'],
  ['The migration URI contains invalid Base64 data.', '迁移链接包含无效的 Base64 数据。'],
  ['The migration URI contains incomplete Base64 data.', '迁移链接包含不完整的 Base64 数据。'],
  ['The imported backup contains an invalid category.', '导入的备份包含无效分组。'],
  ['The imported backup refers to a category that was not imported.', '导入的备份引用了未导入的分组。'],
  ['The local authenticator list is inconsistent.', '本地账号清单不一致。'],
  ['Stored authenticator data has an invalid format.', '存储的账号数据格式无效。'],
  ['Stored authenticator data is invalid.', '存储的账号数据无效。'],
  ['Stored appearance setting has an invalid format.', '存储的外观设置格式无效。'],
  ['Stored application preferences have an invalid format.', '存储的应用设置格式无效。'],
  ['Stored application preferences are invalid.', '存储的应用设置无效。'],
  ['Application preferences contain an unsupported value.', '应用设置包含不支持的值。'],
  ['Stored icon-pack data has an invalid format.', '存储的图标包数据格式无效。'],
  ['Stored icon-pack data is invalid.', '存储的图标包数据无效。'],
  ['Categories must have unique non-empty names and IDs.', '分组名称和 ID 不能为空或重复。'],
  ['Authenticator secrets must be unique.', '账号密钥不能重复。'],
  ['An authenticator refers to a category that no longer exists.', '账号引用的分组已不存在。'],
  ['Icon packs must have unique non-empty names and icons.', '图标包名称和图标不能为空或重复。'],
  ['Stored icon-pack entries are invalid.', '存储的图标包记录无效。'],
  ['Icon packs contain an invalid or duplicate icon.', '图标包包含无效或重复的图标。'],
  ['Unable to open the local data store.', '无法打开本地数据存储。'],
  ['Unable to read local data.', '无法读取本地数据。'],
  ['Unable to save local data.', '无法保存本地数据。'],
  ['Unable to prepare the temporary database directory.', '无法准备临时数据库目录。'],
  ['Unable to remove the temporary database.', '无法删除临时数据库。'],
  ['The Authenticator Plus database could not be read.', '无法读取 Authenticator Plus 数据库。'],
  ['Unable to close the temporary Authenticator Plus database.', '无法关闭临时 Authenticator Plus 数据库。'],
  ['Unable to remove temporary Authenticator Plus database files.', '无法删除临时 Authenticator Plus 数据库文件。'],
  ['Unable to read a database column.', '无法读取数据库列。'],
  ['Unable to derive the import key.', '无法派生导入密钥。'],
  ['Unable to decrypt the import.', '无法解密导入文件。'],
  ['Unable to derive the legacy backup key.', '无法派生旧版备份密钥。'],
  ['Unable to encrypt the backup.', '无法加密备份。'],
  ['Unable to decrypt the backup.', '无法解密备份。'],
  ['Unable to encrypt the legacy backup.', '无法加密旧版备份。'],
  ['Unable to decrypt the legacy backup.', '无法解密旧版备份。'],
  ['Unable to generate secure random bytes.', '无法生成安全随机数据。']
]);

const ERROR_PREFIXES: Map<string, string> = new Map([
  ['Unable to open the local data store:', 'Unable to open the local data store.'],
  ['Unable to read local data (', 'Unable to read local data.'],
  ['Unable to save local data (', 'Unable to save local data.'],
  ['Unable to prepare the temporary database directory:', 'Unable to prepare the temporary database directory.'],
  ['Unable to remove the temporary database after ', 'Unable to remove the temporary database.'],
  ['The Authenticator Plus database could not be read:', 'The Authenticator Plus database could not be read.'],
  ['Unable to close the temporary Authenticator Plus database:', 'Unable to close the temporary Authenticator Plus database.'],
  ['Unable to remove temporary Authenticator Plus database files:', 'Unable to remove temporary Authenticator Plus database files.'],
  ['Unable to read a database column:', 'Unable to read a database column.'],
  ['Unable to derive the import key:', 'Unable to derive the import key.'],
  ['Unable to derive the import key with ', 'Unable to derive the import key.'],
  ['Unable to decrypt the import with ', 'Unable to decrypt the import.'],
  ['The selected FUN backup could not be parsed:', 'The selected FUN backup could not be parsed.'],
  ['The selected backup could not be parsed:', 'The selected backup could not be parsed.'],
  ['Failed to derive the legacy backup key:', 'Unable to derive the legacy backup key.'],
  ['Unable to encrypt the backup:', 'Unable to encrypt the backup.'],
  ['Unable to decrypt the backup:', 'Unable to decrypt the backup.'],
  ['Unable to encrypt the legacy backup:', 'Unable to encrypt the legacy backup.'],
  ['Unable to decrypt the legacy backup:', 'Unable to decrypt the legacy backup.'],
  ['Unable to generate secure random bytes:', 'Unable to generate secure random bytes.']
]);

export type MessageLanguage = 'zh' | 'en';

export function localizeErrorMessage(message: string, language: MessageLanguage = 'zh'): string {
  for (const prefix of ERROR_PREFIXES.keys()) {
    if (message.startsWith(prefix)) {
      const safeMessage = ERROR_PREFIXES.get(prefix);
      if (safeMessage !== undefined) {
        return localizeErrorMessage(safeMessage, language);
      }
    }
  }
  if (language === 'en') {
    if (ERROR_MESSAGES.has(message)) {
      return message;
    }
    const lines = message.split('\n');
    if (lines.length > 1) {
      return lines.map((line: string) => localizeErrorMessage(line, language)).join('; ');
    }
    const entry = /^(Account|Entry|Service|Token|Item|Line) (\d+): (.+)$/.exec(message);
    if (entry !== null) {
      return `${entry[1]} ${entry[2]}: ${localizeErrorMessage(entry[3], language)}`;
    }
    if (/^Account \d+ cannot be fully represented as a URL; use a FUN encrypted backup\.$/.test(message) ||
      /^Line \d+ is not an OTP URI\.$/.test(message) ||
      /^This entry requires a \d+-character PIN\.$/.test(message) ||
      /^The (digits|period|counter|PIN length) value in this URI is invalid\.$/.test(message)) {
      return message;
    }
    if (/password is incorrect/i.test(message)) {
      return 'The password is incorrect or the backup is damaged.';
    }
    if (/password/i.test(message) && /required|enter/i.test(message)) {
      return 'Enter the backup password.';
    }
    if (/does not contain|missing/i.test(message)) {
      return 'The file is missing required data.';
    }
    if (/unsupported|not supported|not available/i.test(message)) {
      return 'The selected file or entry is not supported.';
    }
    if (/incomplete|truncated/i.test(message)) {
      return 'The file or data is incomplete.';
    }
    if (/invalid|damaged|not a valid/i.test(message)) {
      return 'The file or data is invalid or damaged.';
    }
    return 'Operation failed. Check the input, file, or device permissions and try again.';
  }
  const exact = ERROR_MESSAGES.get(message);
  if (exact !== undefined) {
    return exact;
  }
  const lines = message.split('\n');
  if (lines.length > 1) {
    return lines.map((line: string) => localizeErrorMessage(line)).join('；');
  }
  const entry = /^(Account|Entry|Service|Token|Item|Line) (\d+): (.+)$/.exec(message);
  if (entry !== null) {
    const labels: Map<string, string> = new Map([
      ['Account', '账号'], ['Entry', '记录'], ['Service', '服务'],
      ['Token', '令牌'], ['Item', '项目'], ['Line', '第']
    ]);
    const label = labels.get(entry[1]) ?? '记录';
    const position = entry[1] === 'Line' ? `第 ${entry[2]} 行` : `${label} ${entry[2]}`;
    return `${position}：${localizeErrorMessage(entry[3])}`;
  }
  const unrepresentable = /^Account (\d+) cannot be fully represented as a URL; use a FUN encrypted backup\.$/.exec(message);
  if (unrepresentable !== null) {
    return `第 ${unrepresentable[1]} 个账号无法完整表示为 URL，请使用 FUN 加密备份。`;
  }
  const invalidLine = /^Line (\d+) is not an OTP URI\.$/.exec(message);
  if (invalidLine !== null) {
    return `第 ${invalidLine[1]} 行不是有效的验证器链接。`;
  }
  const pin = /^This entry requires a (\d+)-character PIN\.$/.exec(message);
  if (pin !== null) {
    return `此记录需要 ${pin[1]} 位 PIN，请使用单条链接添加。`;
  }
  const uriValue = /^The (digits|period|counter|PIN length) value in this URI is invalid\.$/.exec(message);
  if (uriValue !== null) {
    return `验证器链接中的 ${uriValue[1]} 参数无效。`;
  }
  if (/password is incorrect/i.test(message)) {
    return '密码错误或备份文件已损坏。';
  }
  if (/password/i.test(message) && /required|enter/i.test(message)) {
    return '请输入备份密码。';
  }
  if (/does not contain|missing/i.test(message)) {
    return '文件缺少所需的数据。';
  }
  if (/unsupported|not supported|not available/i.test(message)) {
    return '所选文件或记录的格式不受支持。';
  }
  if (/incomplete|truncated/i.test(message)) {
    return '文件或数据不完整。';
  }
  if (/invalid|damaged|not a valid/i.test(message)) {
    return '文件或数据无效，或已损坏。';
  }
  return '操作失败，请检查输入、文件或设备权限后重试。';
}
