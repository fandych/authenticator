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
  ['Only hexadecimal secrets are supported.', '仅支持十六进制密钥。']
]);

export function localizeErrorMessage(message: string): string {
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
  const invalidLine = /^Line (\d+) is not an OTP URI\.$/.exec(message);
  if (invalidLine !== null) {
    return `第 ${invalidLine[1]} 行不是有效的验证器链接。`;
  }
  const pin = /^This entry requires a (\d+)-character PIN\.$/.exec(message);
  if (pin !== null) {
    return `此记录需要 ${pin[1]} 位 PIN，请使用单条链接添加。`;
  }
  const uriValue = /^The (.+) value in this URI is invalid\.$/.exec(message);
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
  if (/[\u4e00-\u9fff]/.test(message)) {
    return message;
  }
  return '操作失败，请检查输入、文件或设备权限后重试。';
}
