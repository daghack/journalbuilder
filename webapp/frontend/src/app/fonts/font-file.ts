// webapp/library/glyphsets/ as the font editor holds it: fonts, their options and
// glyphs in file order, written back in the layout fonts.json is kept in
// (one glyph to a line), so a glyph changed is a line changed.

import { placementProblem, readLink, readReferences, writeLink, writeReference, type GlyphLink, type Reference } from './glyph-link';
import { parsePath, wholeOf, type Parts } from './glyph-path';

export { wholeOf, type Parts };

/** A font: its options other than glyphs, and its glyphs, in file order. */
export interface Font {
  name: string;
  /** Each option's key and its JSON text as written, e.g. `['space_width', '0.31']`. */
  options: [string, string][];
  glyphs: Glyph[];
}

/**
 * A glyph: its key (a character, or a name like "basic_eye") and its
 * variants' path data; or, linked, another glyph's variants placed (see
 * glyph-link.ts), and no variants of its own. The editor's picture behind
 * it, if it has one, is kept with it.
 */
export interface Glyph {
  key: string;
  /** Each variant's path data: for a variant in parts, all of them, in name order (see `wholeOf`). */
  variants: string[];
  /**
   * Each variant's parts, by name, for a glyph drawn in parts (null for a
   * variant that isn't); left out when none is.
   */
  parts?: (Parts | null)[];
  /** Written as a list, even with one variant. */
  list: boolean;
  link?: GlyphLink;
  reference?: Reference;
}

export type FontsFile = Font[];


/** What a part can't be named: a linked glyph's keys. */
export const LINK_KEYS = ['from', 'move', 'turn', 'scale', 'skew', 'add'] as const;

/** What's wrong with a part's name; null if nothing. */
export function partNameProblem(name: string): string | null {
  if (!name) return 'a part needs a name';
  if ((LINK_KEYS as readonly string[]).includes(name)) return `a part can't be named '${name}'`;
  return null;
}

/** A variant's parts as the file writes them, on one line, in name order. */
export function writeParts(parts: Parts): string {
  return `{${Object.keys(parts).sort().map((name) => `${jsonString(name, false)}: ${jsonString(parts[name], false)}`).join(', ')}}`;
}

/** `value`, a variant's parts as the file has them; throws, naming `what`, if they aren't. */
function readParts(what: string, value: Json): Parts {
  if (value.kind !== 'object') throw new Error(`${what} should be path data or parts`);
  if (!value.entries.length) throw new Error(`${what} has a variant with no parts`);
  const parts: Parts = {};
  for (const [name, data] of value.entries) {
    const problem = partNameProblem(name);
    if (problem) throw new Error(`${what}: ${problem}`);
    if (data.kind !== 'string') throw new Error(`${what}, part '${name}', should be path data`);
    parts[name] = data.value;
  }
  return parts;
}

/** The options a font can have besides its glyphs (see FontEntry in src/journal/fonts.rs). */
export const OPTION_KEYS = ['character_padding', 'space_width', 'fallback', 'glyph_padding', 'joins'] as const;
export type OptionKey = (typeof OPTION_KEYS)[number];

/** A space's width in fonts that don't give one, in font sizes (DEFAULT_SPACE_WIDTH). */
export const DEFAULT_SPACE_WIDTH = 0.5;

/** The glyph drawn for a character no font has (FALLBACK_GLYPH). */
export const FALLBACK_GLYPH = { font: 'symbols', key: 'X' };

// ---- reading ----

/** A JSON value, keeping objects' key order and the text each value was written as. */
type Json =
  | { kind: 'object'; entries: [string, Json][]; raw: string }
  | { kind: 'array'; items: Json[]; raw: string }
  | { kind: 'string'; value: string; raw: string }
  | { kind: 'other'; raw: string };

/** Parse JSON text, keeping key order (JSON.parse puts integer-like keys first). */
export function parseJson(text: string): Json {
  let pos = 0;
  const fail = (what: string): never => {
    const before = text.slice(0, pos);
    const line = before.split('\n').length;
    const column = pos - before.lastIndexOf('\n');
    throw new Error(`${what} at line ${line}, column ${column}`);
  };
  const space = () => {
    while (pos < text.length && ' \t\n\r'.includes(text[pos])) pos++;
  };
  const value = (): Json => {
    space();
    const start = pos;
    const c = text[pos];
    if (c === '{') {
      pos++;
      const entries: [string, Json][] = [];
      space();
      if (text[pos] === '}') {
        pos++;
        return { kind: 'object', entries, raw: text.slice(start, pos) };
      }
      for (;;) {
        space();
        if (text[pos] !== '"') fail('expected a key');
        const key = string();
        space();
        if (text[pos] !== ':') fail("expected ':'");
        pos++;
        entries.push([key, value()]);
        space();
        if (text[pos] === ',') {
          pos++;
          continue;
        }
        if (text[pos] === '}') {
          pos++;
          return { kind: 'object', entries, raw: text.slice(start, pos) };
        }
        fail("expected ',' or '}'");
      }
    }
    if (c === '[') {
      pos++;
      const items: Json[] = [];
      space();
      if (text[pos] === ']') {
        pos++;
        return { kind: 'array', items, raw: text.slice(start, pos) };
      }
      for (;;) {
        items.push(value());
        space();
        if (text[pos] === ',') {
          pos++;
          continue;
        }
        if (text[pos] === ']') {
          pos++;
          return { kind: 'array', items, raw: text.slice(start, pos) };
        }
        fail("expected ',' or ']'");
      }
    }
    if (c === '"') {
      const s = string();
      return { kind: 'string', value: s, raw: text.slice(start, pos) };
    }
    const match = /^(-?(0|[1-9]\d*)(\.\d+)?([eE][+-]?\d+)?|true|false|null)/.exec(text.slice(pos, pos + 64));
    if (!match) fail('expected a value');
    pos += match![0].length;
    return { kind: 'other', raw: match![0] };
  };
  const string = (): string => {
    const start = pos;
    pos++;
    while (pos < text.length && text[pos] !== '"') {
      if (text[pos] === '\\') pos++;
      else if (text.charCodeAt(pos) < 0x20) fail('a control character in a string');
      pos++;
    }
    if (pos >= text.length) fail('an unterminated string');
    pos++;
    return JSON.parse(text.slice(start, pos));
  };
  const parsed = value();
  space();
  if (pos < text.length) fail('unexpected text after the JSON');
  return parsed;
}

/** A fonts.json, in file order. Throws if it isn't one. */
export function parseFonts(text: string): FontsFile {
  const root = parseJson(text);
  if (root.kind !== 'object') throw new Error('a fonts file is an object of fonts by name');
  return root.entries.map(([name, entry]) => {
    if (entry.kind !== 'object') throw new Error(`font '${name}' should be an object, { glyphs, ... }`);
    const options: [string, string][] = [];
    let glyphs: Glyph[] | null = null;
    let references: [string, Reference][] = [];
    for (const [key, value] of entry.entries) {
      if (key === 'references') {
        try {
          references = readReferences(value.raw);
        } catch (err) {
          throw new Error(`font '${name}': ${(err as Error).message}`);
        }
        continue;
      }
      if (key !== 'glyphs') {
        options.push([key, value.raw]);
        continue;
      }
      if (value.kind !== 'object') throw new Error(`font '${name}': glyphs should be an object of glyphs by key`);
      glyphs = value.entries.map(([glyphKey, variants]): Glyph => {
        const what = `font '${name}': glyph '${glyphKey}'`;
        if (variants.kind === 'string') return { key: glyphKey, variants: [variants.value], list: false };
        // A linked glyph has a "from"; any other object is a glyph's parts.
        if (variants.kind === 'object' && variants.entries.some(([key]) => key === 'from')) {
          return { key: glyphKey, variants: [], list: false, link: readLink(what, variants.raw) };
        }
        if (variants.kind === 'object') {
          const parts = readParts(what, variants);
          return { key: glyphKey, variants: [wholeOf(parts)], parts: [parts], list: false };
        }
        if (variants.kind === 'array' && variants.items.every((item) => item.kind === 'string' || item.kind === 'object')) {
          const parts = variants.items.map((item) => (item.kind === 'object' ? readParts(what, item) : null));
          const glyph: Glyph = {
            key: glyphKey,
            variants: variants.items.map((item, i) => (item.kind === 'string' ? item.value : wholeOf(parts[i]!))),
            list: true,
          };
          return parts.some((p) => p) ? { ...glyph, parts } : glyph;
        }
        throw new Error(`${what} should be path data, its parts, a list of variants, or a linked glyph`);
      });
    }
    if (!glyphs) throw new Error(`font '${name}' has no glyphs`);
    for (const [key, reference] of references) {
      const glyph = glyphs.find((g) => g.key === key);
      if (!glyph) throw new Error(`font '${name}': references gives '${key}', which isn't a glyph`);
      glyph.reference = reference;
    }
    return { name, options, glyphs };
  });
}

// ---- writing ----

/** A string as Python's json.dumps writes it, ASCII only if `ascii`. */
export function jsonString(text: string, ascii: boolean): string {
  const json = JSON.stringify(text);
  return ascii ? json.replace(/[\u007f-￿]/g, (c) => `\\u${c.charCodeAt(0).toString(16).padStart(4, '0')}`) : json;
}

/** The fonts file as it is kept: one glyph to a line. */
export function serializeFonts(fonts: FontsFile): string {
  const lines = ['{'];
  fonts.forEach((font, i) => {
    lines.push(`\t${jsonString(font.name, true)}: {`);
    for (const [key, raw] of font.options) lines.push(`\t\t${jsonString(key, true)}: ${raw},`);
    // The editor's pictures behind glyphs, in the glyphs' order, one to a line.
    const referenced = font.glyphs.filter((glyph) => glyph.reference);
    if (referenced.length) {
      lines.push('\t\t"references": {');
      referenced.forEach((glyph, j) => lines.push(`\t\t\t${jsonString(glyph.key, false)}: ${writeReference(glyph.reference!)}${j < referenced.length - 1 ? ',' : ''}`));
      lines.push('\t\t},');
    }
    lines.push('\t\t"glyphs": {');
    font.glyphs.forEach((glyph, j) => {
      const comma = j < font.glyphs.length - 1 ? ',' : '';
      const variant = (d: string, i: number) => {
        const parts = glyph.parts?.[i];
        return parts ? writeParts(parts) : jsonString(d, false);
      };
      const value = glyph.link ? writeLink(glyph.link) : glyph.list || glyph.variants.length !== 1
        ? `[${glyph.variants.map(variant).join(', ')}]`
        : variant(glyph.variants[0], 0);
      lines.push(`\t\t\t${jsonString(glyph.key, false)}: ${value}${comma}`);
    });
    lines.push('\t\t}');
    lines.push('\t}' + (i < fonts.length - 1 ? ',' : ''));
  });
  lines.push('}');
  return lines.join('\n') + '\n';
}

/** A glyphset file, glyphsets/NAME.json: one font, `{ ..., "glyphs": { ... } }`. Throws if it isn't one. */
export function parseFont(name: string, text: string): Font {
  return parseFonts(`{${jsonString(name, true)}: ${text}}`)[0];
}

/** A font as its glyphset file keeps it: as `serializeFonts` writes it, a tab less indented. */
export function serializeFont(font: Font): string {
  const lines = serializeFonts([font]).split('\n');
  return ['{', ...lines.slice(2, -3).map((line) => line.replace(/^\t/, '')), '}'].join('\n') + '\n';
}

// ---- options ----

/** Option `key`'s JSON text, or undefined. */
export function optionRaw(font: Font, key: string): string | undefined {
  return font.options.find(([k]) => k === key)?.[1];
}

/** Option `key` as a number, if it's set. */
export function numberOption(font: Font, key: OptionKey): number | undefined {
  const raw = optionRaw(font, key);
  if (raw === undefined) return undefined;
  const value = JSON.parse(raw);
  return typeof value === 'number' ? value : NaN;
}

/** The font a font falls back to, if any. */
export function fallbackOf(font: Font): string | undefined {
  const raw = optionRaw(font, 'fallback');
  if (raw === undefined) return undefined;
  const value = JSON.parse(raw);
  return typeof value === 'string' ? value : undefined;
}

/** `font` with option `key` set to the JSON text `raw`, or removed with undefined; new options go last. */
export function withOption(font: Font, key: string, raw: string | undefined): Font {
  const at = font.options.findIndex(([k]) => k === key);
  const options = font.options.slice();
  if (raw === undefined) {
    if (at >= 0) options.splice(at, 1);
  } else if (at >= 0) {
    options[at] = [key, raw];
  } else {
    options.push([key, raw]);
  }
  return { ...font, options };
}

// ---- checking ----

/** A problem with the fonts, where it is, and what's wrong. */
export interface FontProblem {
  font: string;
  glyph?: string;
  variant?: number;
  option?: string;
  message: string;
}

/**
 * What FontBook::from_bytes (src/journal/fonts.rs) would reject: the
 * renderer is only given fonts with none.
 */
export function checkFonts(fonts: FontsFile): FontProblem[] {
  const problems: FontProblem[] = [];
  const names = new Set<string>();
  for (const font of fonts) {
    const problem = (message: string, where: Partial<FontProblem> = {}) => problems.push({ font: font.name, message, ...where });
    if (names.has(font.name)) problem(`there are two fonts named '${font.name}'`);
    names.add(font.name);
    for (const [key, raw] of font.options) {
      if (!(OPTION_KEYS as readonly string[]).includes(key)) {
        problem(`'${key}' isn't a font option; they're ${OPTION_KEYS.join(', ')}`, { option: key });
        continue;
      }
      let value: unknown;
      try {
        value = JSON.parse(raw);
      } catch {
        problem(`${key} isn't valid JSON: ${raw}`, { option: key });
        continue;
      }
      if (key === 'character_padding' && !(typeof value === 'number' && Number.isFinite(value) && value >= 0)) {
        problem(`character_padding must be a number of at least 0, got ${raw}`, { option: key });
      } else if (key === 'space_width' && !(typeof value === 'number' && Number.isFinite(value) && value > 0)) {
        problem(`space_width must be a positive number, got ${raw}`, { option: key });
      } else if (key === 'fallback' && typeof value !== 'string') {
        problem(`fallback must be a font's name, got ${raw}`, { option: key });
      } else if (key === 'glyph_padding') {
        if (typeof value !== 'object' || value === null || Array.isArray(value)) {
          problem(`glyph_padding must map glyphs to numbers, got ${raw}`, { option: key });
          continue;
        }
        for (const [glyph, extra] of Object.entries(value)) {
          if (!font.glyphs.some((g) => g.key === glyph)) {
            problem(`glyph_padding gives '${glyph}', which isn't a glyph`, { option: key });
          } else if (!(typeof extra === 'number' && Number.isFinite(extra) && extra >= 0)) {
            problem(`glyph_padding for '${glyph}' must be a number of at least 0, got ${JSON.stringify(extra)}`, { option: key });
          }
        }
      } else if (key === 'joins') {
        const joins = value as Record<string, unknown>;
        const fields = ['enter', 'leave', 'x_height', 'baseline'];
        if (typeof value !== 'object' || value === null || Array.isArray(value) || fields.some((f) => !(f in joins)) || Object.keys(joins).some((f) => ![...fields, 'leave_high'].includes(f))) {
          problem(`joins must give ${fields.join(', ')} and may give leave_high, got ${raw}`, { option: key });
          continue;
        }
        for (const what of ['enter', 'leave', 'leave_high']) {
          if (what === 'leave_high' && !('leave_high' in joins)) continue;
          const chars = joins[what];
          const missing = typeof chars === 'string' ? [...chars].find((c) => !font.glyphs.some((g) => g.key === c)) : undefined;
          if (typeof chars !== 'string') problem(`joins.${what} must be a string of glyphs, got ${JSON.stringify(chars)}`, { option: key });
          else if (missing !== undefined) problem(`joins.${what} gives '${missing}', which isn't a glyph`, { option: key });
        }
        const [x, base] = [joins['x_height'], joins['baseline']];
        if (!(typeof x === 'number' && typeof base === 'number' && Number.isFinite(x) && Number.isFinite(base) && x < base)) {
          problem(`joins.x_height and joins.baseline must be numbers, the x-height above (less than) the baseline, got ${JSON.stringify(x)} and ${JSON.stringify(base)}`, { option: key });
        }
      }
    }
    const keys = new Set<string>();
    for (const glyph of font.glyphs) {
      if (keys.has(glyph.key)) problem(`there are two glyphs '${glyph.key}'`, { glyph: glyph.key });
      keys.add(glyph.key);
      const reference = glyph.reference;
      if (reference) {
        const wrong = !reference.image ? "its image should be a picture's name"
          : reference.opacity !== undefined && !(reference.opacity >= 0 && reference.opacity <= 1) ? `its opacity should be from 0 to 1, got ${reference.opacity}`
            : placementProblem(reference);
        if (wrong) problem(`the reference for '${glyph.key}': ${wrong}`, { glyph: glyph.key });
      }
      if (glyph.link) {
        const link = glyph.link;
        const where = { glyph: glyph.key };
        if (!font.glyphs.some((g) => g.key === link.from)) problem(`glyph '${glyph.key}' is linked to '${link.from}', which isn't a glyph`, where);
        const wrong = placementProblem(link);
        if (wrong) problem(`glyph '${glyph.key}': ${wrong}`, where);
        try {
          parsePath(link.add ?? '');
        } catch (err) {
          problem(`glyph '${glyph.key}': ${(err as Error).message}`, where);
        }
        for (const [part, d] of Object.entries(link.addParts ?? {})) {
          const named = partNameProblem(part);
          if (named) problem(`glyph '${glyph.key}': ${named}`, where);
          try {
            parsePath(d);
          } catch (err) {
            problem(`glyph '${glyph.key}', part '${part}': ${(err as Error).message}`, where);
          }
        }
        const loop = linkLoop(font, glyph.key);
        if (loop) problem(`glyphs are linked in a loop: ${loop.join(' -> ')}`, where);
        continue;
      }
      if (glyph.variants.length === 0) problem(`glyph '${glyph.key}' has no variants`, { glyph: glyph.key });
      glyph.variants.forEach((d, variant) => {
        const parts = glyph.parts?.[variant];
        if (parts) {
          if (!Object.keys(parts).length) problem(`glyph '${glyph.key}' has a variant with no parts`, { glyph: glyph.key, variant });
          for (const [part, data] of Object.entries(parts)) {
            const named = partNameProblem(part);
            if (named) problem(`glyph '${glyph.key}': ${named}`, { glyph: glyph.key, variant });
            try {
              parsePath(data);
            } catch (err) {
              problem(`glyph '${glyph.key}', part '${part}': ${(err as Error).message}`, { glyph: glyph.key, variant });
            }
          }
          return;
        }
        try {
          parsePath(d);
        } catch (err) {
          problem(`glyph '${glyph.key}': ${(err as Error).message}`, { glyph: glyph.key, variant });
        }
      });
    }
  }
  const byName = new Map(fonts.map((font) => [font.name, font]));
  for (const font of fonts) {
    const fallback = fallbackOf(font);
    if (fallback !== undefined && !byName.has(fallback)) {
      problems.push({ font: font.name, option: 'fallback', message: `falls back to '${fallback}', which isn't a font` });
    }
  }
  for (const font of fonts) {
    const loop = fallbackLoop(fonts, font.name);
    if (loop) problems.push({ font: font.name, option: 'fallback', message: `fonts fall back in a loop: ${loop.join(' -> ')}` });
  }
  return problems;
}

/** The loop of links starting at glyph `key` and coming back to it, if they do. */
export function linkLoop(font: Font, key: string): string[] | null {
  const byKey = new Map(font.glyphs.map((glyph) => [glyph.key, glyph]));
  const seen = [key];
  let current = byKey.get(key)?.link?.from;
  while (current !== undefined && !seen.includes(current)) {
    seen.push(current);
    current = byKey.get(current)?.link?.from;
  }
  return current === key ? [...seen, key] : null;
}

/** The loop of fallbacks starting at `name`, if its fallbacks loop. */
export function fallbackLoop(fonts: FontsFile, name: string): string[] | null {
  const byName = new Map(fonts.map((font) => [font.name, font]));
  const seen: string[] = [];
  let current: string | undefined = name;
  while (current !== undefined && byName.has(current)) {
    if (seen.includes(current)) return [...seen, current];
    seen.push(current);
    current = fallbackOf(byName.get(current)!);
  }
  return null;
}

/** The glyph keys a font has, with those its fallbacks add. */
export function coveredKeys(fonts: FontsFile, name: string): Set<string> {
  const byName = new Map(fonts.map((font) => [font.name, font]));
  const keys = new Set<string>();
  const seen = new Set<string>();
  let current: string | undefined = name;
  while (current !== undefined && byName.has(current) && !seen.has(current)) {
    seen.add(current);
    const font: Font = byName.get(current)!;
    for (const glyph of font.glyphs) keys.add(glyph.key);
    current = fallbackOf(font);
  }
  return keys;
}

/** Whether a font's glyphs are keyed -13 to 13, as ternary_font's are. */
export function isTernary(font: Font): boolean {
  return font.glyphs.length > 0 && font.glyphs.every((glyph) => /^-?\d+$/.test(glyph.key) && Math.abs(Number(glyph.key)) <= 13);
}

/** How a font in an edited fonts file differs from the built-in one. */
export interface FontChange {
  name: string;
  change: 'edited' | 'added' | 'removed';
}

/** The fonts `edited` changes from `builtin`: in `edited`'s order, then those it removes. */
export function fontChanges(edited: FontsFile, builtin: FontsFile): FontChange[] {
  const before = new Map(builtin.map((font) => [font.name, serializeFonts([font])]));
  const changes: FontChange[] = [];
  for (const font of edited) {
    const was = before.get(font.name);
    if (was === undefined) changes.push({ name: font.name, change: 'added' });
    else if (was !== serializeFonts([font])) changes.push({ name: font.name, change: 'edited' });
  }
  const names = new Set(edited.map((font) => font.name));
  for (const font of builtin) if (!names.has(font.name)) changes.push({ name: font.name, change: 'removed' });
  return changes;
}
