import fontsJson from '../../../generated/fixtures/fonts-json';
import { checkFonts, fallbackLoop, fontChanges, jsonString, parseFont, parseFonts, serializeFont, serializeFonts, withOption, type FontsFile } from './font-file';
import { formatPath, parsePath } from './glyph-path';

describe('the fonts file', () => {
  it('writes the library\'s glyphsets back as they were', () => {
    expect(serializeFonts(parseFonts(fontsJson))).toBe(fontsJson);
  });

  it('reads and writes a glyphset file, one font', () => {
    const plain = parseFonts(fontsJson).find((font) => font.name === 'plain')!;
    const text = serializeFont(plain);
    expect(text.startsWith('{\n\t"character_padding"')).toBe(true);
    expect(parseFont('plain', text)).toEqual(plain);
  });

  it('keeps glyph keys in file order, integer-like ones included', () => {
    const fonts = parseFonts(fontsJson);
    const ternary = fonts.find((font) => font.name === 'balanced_ternary')!;
    const section = fontsJson.slice(fontsJson.indexOf('"balanced_ternary"'));
    const inFile = [...section.slice(0, section.indexOf('\t\t}')).matchAll(/^\t\t\t"([^"]+)":/gm)].map((m) => m[1]);
    // JSON.parse would move "0".."13" first.
    expect(ternary.glyphs.map((glyph) => glyph.key)).toEqual(inFile);
    expect(Object.keys(JSON.parse(fontsJson).balanced_ternary.glyphs)).not.toEqual(inFile);
    expect(fonts.map((font) => font.name)).toEqual(Object.keys(JSON.parse(fontsJson)));
  });

  it('changes one line when one variant changes', () => {
    const fonts = parseFonts(fontsJson);
    const plain = fonts.find((font) => font.name === 'plain')!;
    const a = plain.glyphs.find((glyph) => glyph.key === 'A')!;
    a.variants = [formatPath(parsePath('M -0.5 0.7 L 0 -0.7 L 0.5 0.7'))];
    const before = fontsJson.split('\n');
    const after = serializeFonts(fonts).split('\n');
    expect(after.length).toBe(before.length);
    const changed = after.filter((line, i) => line !== before[i]);
    expect(changed).toEqual(['\t\t\t"A": "M -0.5 0.7 L 0 -0.7 L 0.5 0.7",']);
  });

  it('writes strings as Python does', () => {
    expect(jsonString('é"\\\n', false)).toBe('"é\\"\\\\\\n"');
    expect(jsonString('é\u007f', true)).toBe('"\\u00e9\\u007f"');
  });

  it('adds options last and removes them', () => {
    const [font] = parseFonts('{"f": {"fallback": "g", "glyphs": {"A": "M 0 0 L 1 1"}}, "g": {"glyphs": {}}}');
    expect(withOption(font, 'space_width', '0.4').options).toEqual([['fallback', '"g"'], ['space_width', '0.4']]);
    expect(withOption(font, 'fallback', undefined).options).toEqual([]);
  });
});

describe('checking fonts', () => {
  const fonts = (text: string): FontsFile => parseFonts(text);

  it('finds nothing wrong with the repository fonts', () => {
    expect(checkFonts(parseFonts(fontsJson))).toEqual([]);
  });

  it('rejects what FontBook::from_bytes rejects', () => {
    const messages = checkFonts(fonts(`{
      "a": {"character_padding": -1, "space_width": 0, "fallback": "nope", "glyphs": {"A": [], "B": "L 0 0", "C": "M 0 0 A 1 1 0 0 0 1 1"}},
      "b": {"fallback": "c", "glyphs": {}},
      "c": {"fallback": "b", "glyphs": {}},
      "d": {"glyph_padding": {"Z": 0.1, ".": -1}, "glyphs": {".": "M 0 0 L 0 0.01"}},
      "e": {"glyph_padding": 0.2, "glyphs": {}},
      "f": {"joins": {"enter": "az", "leave": 1, "x_height": 0.3, "baseline": 0.2}, "glyphs": {"a": "M 0 0 L 1 0"}},
      "g": {"joins": {"enter": "a"}, "glyphs": {}}
    }`)).map((problem) => problem.message);
    expect(messages).toEqual([
      'character_padding must be a number of at least 0, got -1',
      'space_width must be a positive number, got 0',
      "glyph 'A' has no variants",
      "glyph 'B': path data must start with a moveto, not 'L'",
      "glyph 'C': arcs ('A'/'a') aren't supported",
      "glyph_padding gives 'Z', which isn't a glyph",
      "glyph_padding for '.' must be a number of at least 0, got -1",
      'glyph_padding must map glyphs to numbers, got 0.2',
      "joins.enter gives 'z', which isn't a glyph",
      'joins.leave must be a string of glyphs, got 1',
      'joins.x_height and joins.baseline must be numbers, the x-height above (less than) the baseline, got 0.3 and 0.2',
      'joins must give enter, leave, x_height, baseline and may give leave_high, got {"enter": "a"}',
      "falls back to 'nope', which isn't a font",
      'fonts fall back in a loop: b -> c -> b',
      'fonts fall back in a loop: c -> b -> c',
    ]);
    expect(fallbackLoop(fonts('{"x": {"fallback": "x", "glyphs": {}}}'), 'x')).toEqual(['x', 'x']);
  });

  it('names the fonts an edit changes, adds and removes', () => {
    const builtin = parseFonts(fontsJson);
    expect(fontChanges(parseFonts(fontsJson), builtin)).toEqual([]);
    const edited = parseFonts(fontsJson).filter((font) => font.name !== 'eldritch');
    const plain = edited.find((font) => font.name === 'plain')!;
    plain.glyphs.find((glyph) => glyph.key === 'A')!.variants = ['M 0 0 L 1 1'];
    edited.push({ name: 'new_font', options: [], glyphs: [] });
    expect(fontChanges(edited, builtin)).toEqual([
      { name: 'plain', change: 'edited' },
      { name: 'new_font', change: 'added' },
      { name: 'eldritch', change: 'removed' },
    ]);
  });
});

describe('glyphs in parts', () => {
  const file = `{
	"glyphs": {
		"a": {"eye": "M 0 1 L 0 2", "outline": "M 0 0 L 1 0"},
		"v": [{"body": "M 0 0 L 1 0"}, "M 0 0 L 2 0"],
		"m": {"from": "a", "move": [1, 0], "add": {"brow": "M 7 7 L 8 7"}}
	}
}
`;

  it('reads them, each variant whole and by part, and writes them back as they were', () => {
    const font = parseFont('f', file);
    const [a, v, m] = font.glyphs;
    expect(a.variants).toEqual(['M 0 1 L 0 2 M 0 0 L 1 0']);
    expect(a.parts).toEqual([{ eye: 'M 0 1 L 0 2', outline: 'M 0 0 L 1 0' }]);
    expect(v.parts).toEqual([{ body: 'M 0 0 L 1 0' }, null]);
    expect(m.link?.addParts).toEqual({ brow: 'M 7 7 L 8 7' });
    expect(serializeFont(font)).toBe(file);
    expect(checkFonts([font])).toEqual([]);
  });

  it('says what is wrong with a part', () => {
    expect(() => parseFont('f', '{ "glyphs": { "a": {} } }')).toThrow(/no parts/);
    expect(() => parseFont('f', '{ "glyphs": { "a": { "move": "M 0 0" } } }')).toThrow(/can't be named 'move'/);
    const font = parseFont('f', '{ "glyphs": { "a": { "eye": "L 1 1" } } }');
    expect(checkFonts([font]).map((p) => p.message)).toEqual([expect.stringContaining("glyph 'a', part 'eye'")]);
  });
});
