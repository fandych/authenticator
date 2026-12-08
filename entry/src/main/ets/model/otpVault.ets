import { sha1 } from '@noble/hashes/legacy.js';
import { AuthenticatorCategory, AuthenticatorRecord, AuthenticatorPatch, CustomIcon, VaultData, bytesToHex, utf8Bytes } from './otpTypes';

export function categoryIdForName(name: string): string {
  return bytesToHex(sha1(utf8Bytes(name)) as Uint8Array).substring(0, 8);
}

export function copyAuthenticator(record: AuthenticatorRecord): AuthenticatorRecord {
  const copied: AuthenticatorRecord = {
    id: record.id,
    type: record.type,
    issuer: record.issuer,
    username: record.username,
    secret: record.secret,
    pin: record.pin,
    algorithm: record.algorithm,
    digits: record.digits,
    period: record.period,
    counter: record.counter,
    icon: record.icon,
    categoryId: record.categoryId,
    ranking: record.ranking,
    copyCount: record.copyCount
  };
  return copied;
}

export function patchAuthenticator(record: AuthenticatorRecord, patch: AuthenticatorPatch): AuthenticatorRecord {
  const updated = copyAuthenticator(record);
  if (patch.type !== undefined) updated.type = patch.type;
  if (patch.issuer !== undefined) updated.issuer = patch.issuer;
  if (patch.username !== undefined) updated.username = patch.username;
  if (patch.secret !== undefined) updated.secret = patch.secret;
  if (patch.pin !== undefined) updated.pin = patch.pin;
  if (patch.algorithm !== undefined) updated.algorithm = patch.algorithm;
  if (patch.digits !== undefined) updated.digits = patch.digits;
  if (patch.period !== undefined) updated.period = patch.period;
  if (patch.counter !== undefined) updated.counter = patch.counter;
  if (patch.icon !== undefined) updated.icon = patch.icon;
  if (patch.categoryId !== undefined) updated.categoryId = patch.categoryId;
  if (patch.ranking !== undefined) updated.ranking = patch.ranking;
  if (patch.copyCount !== undefined) updated.copyCount = patch.copyCount;
  return updated;
}

export function copyVault(
  vault: VaultData,
  authenticators: Array<AuthenticatorRecord> = vault.authenticators,
  categories: Array<AuthenticatorCategory> = vault.categories
): VaultData {
  const copiedIcons: Array<CustomIcon> = [];
  for (const icon of vault.customIcons) {
    const copy: CustomIcon = { id: icon.id, data: icon.data };
    copiedIcons.push(copy);
  }
  const result: VaultData = {
    authenticators,
    categories,
    customIcons: copiedIcons
  };
  return result;
}

export function rankCategories(categories: Array<AuthenticatorCategory>): Array<AuthenticatorCategory> {
  const ranked: Array<AuthenticatorCategory> = [];
  for (let index = 0; index < categories.length; index++) {
    const category = categories[index];
    if (category !== undefined) {
      ranked.push({
        id: category.id,
        name: category.name,
        ranking: index
      });
    }
  }
  return ranked;
}

export function reorderCategories(
  categories: Array<AuthenticatorCategory>,
  fromIndex: number,
  toIndex: number
): Array<AuthenticatorCategory> {
  if (!Number.isInteger(fromIndex) || !Number.isInteger(toIndex) ||
    fromIndex < 0 || fromIndex >= categories.length || toIndex < 0 || toIndex >= categories.length ||
    fromIndex === toIndex) {
    return categories.slice();
  }

  const reordered = categories.slice();
  const moved = reordered.splice(fromIndex, 1)[0];
  if (moved === undefined) {
    return categories.slice();
  }
  reordered.splice(toIndex, 0, moved);
  return rankCategories(reordered);
}

export function mergeVaults(existing: VaultData, imported: VaultData): VaultData {
  const categories: Array<AuthenticatorCategory> = [];
  for (const category of existing.categories) {
    const copy: AuthenticatorCategory = {
      id: category.id,
      name: category.name,
      ranking: category.ranking
    };
    categories.push(copy);
  }
  const importedCategoryIds = new Map<string, string>();
  for (const category of imported.categories) {
    const id = category.id.trim();
    const name = category.name.trim();
    if (id.length === 0 || name.length === 0) {
      throw new Error('The imported backup contains an invalid category.');
    }

    let matching = categories.find((item: AuthenticatorCategory) => item.id === id);
    if (matching === undefined) {
      const normalizedName = name.toLocaleLowerCase();
      matching = categories.find((item: AuthenticatorCategory) =>
        item.name.toLocaleLowerCase() === normalizedName);
    }
    if (matching !== undefined) {
      importedCategoryIds.set(id, matching.id);
    } else {
      const added: AuthenticatorCategory = { id, name, ranking: categories.length };
      categories.push(added);
      importedCategoryIds.set(id, id);
    }
  }

  const authenticators = existing.authenticators.map((item: AuthenticatorRecord) => copyAuthenticator(item));
  const indexBySecret = new Map<string, number>();
  let nextRanking = 0;
  for (let index = 0; index < authenticators.length; index++) {
    const item = authenticators[index];
    if (item !== undefined) {
      indexBySecret.set(item.secret, index);
      nextRanking = Math.max(nextRanking, item.ranking + 1);
    }
  }

  for (const item of imported.authenticators) {
    const incoming = copyAuthenticator(item);
    if (incoming.categoryId.length > 0) {
      const mappedCategoryId = importedCategoryIds.get(incoming.categoryId);
      if (mappedCategoryId === undefined) {
        throw new Error('The imported backup refers to a category that was not imported.');
      }
      incoming.categoryId = mappedCategoryId;
    }

    const existingIndex = indexBySecret.get(incoming.secret);
    if (existingIndex !== undefined) {
      const current = authenticators[existingIndex];
      if (current === undefined) {
        throw new Error('The local authenticator list is inconsistent.');
      }
      incoming.id = current.id;
      incoming.ranking = current.ranking;
      if (incoming.categoryId.length === 0) {
        incoming.categoryId = current.categoryId;
      }
      authenticators[existingIndex] = incoming;
    } else {
      incoming.ranking = nextRanking;
      nextRanking++;
      indexBySecret.set(incoming.secret, authenticators.length);
      authenticators.push(incoming);
    }
  }

  const customIcons: Array<CustomIcon> = [];
  const customIconIds = new Set<string>();
  for (const icon of existing.customIcons) {
    const copy: CustomIcon = { id: icon.id, data: icon.data };
    customIcons.push(copy);
    customIconIds.add(icon.id);
  }
  for (const icon of imported.customIcons) {
    if (!customIconIds.has(icon.id)) {
      const copy: CustomIcon = { id: icon.id, data: icon.data };
      customIcons.push(copy);
      customIconIds.add(icon.id);
    }
  }

  return { authenticators, categories: rankCategories(categories), customIcons };
}

