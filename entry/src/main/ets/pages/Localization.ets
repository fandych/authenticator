

export function languageForLocale(tag: string): 'zh' | 'en' {
  try {
    const locale = new Intl.Locale(tag.trim().replace(/_/g, '-'));
    return locale.language === 'zh' ? 'zh' : 'en';
  } catch (error) {
    return 'en';
  }
}

export function formatLocalizedText(template: string, values: Array<string | number>): string {
  return template.replace(/\{(\d+)\}/g, (match: string, index: string): string => {
    const value = values[Number(index)];
    return value === undefined ? match : String(value);
  });
}

export function countResourceName(name: string, language: 'zh' | 'en', counts: Array<number>): string {
  if (language === 'zh') {
    return name;
  }
  let suffix = '';
  counts.forEach((count: number) => {
    suffix += count === 1 ? '_one' : '_other';
  });
  return name + suffix;
}
