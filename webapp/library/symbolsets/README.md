# Symbol set files

A symbol set is a glyphset's glyphs as the symbols of a lock, and how each
is drawn: a value of symbols reaches the page without being turned into a
string and then glyphs by hand. `symbol_set("name")` loads one from here (a
journal's own `symbolsets/` stand in front of the library's).

## Simple: `NAME.json`

| key | what |
|---|---|
| `description` | what it's for |
| `glyphset` | the glyphset its glyphs come from (required) |
| `glyphs` | the glyphs' names in symbol order, `null` a blank (a space); left out, all the glyphset's own |
| `style` | a `styles/` file whose pen, hand and size draw them (required) |

Or each symbol named, and maybe from a glyphset of its own and standing for
things: `symbols` in place of `glyphs`, `glyphset` then only the default.

```json
{ "description": "...", "glyphset": "symbols", "style": "heavy_glyphs", "symbols": [
    { "name": "sun", "glyph": "archangel_0", "association": "beginning, fire, origin" },
    { "name": "mountain", "glyphset": "the_four_divine", "glyph": "l", "association": "stability, resistance" },
    { "name": "gap", "glyph": null } ] }
```

| a symbol's key | what |
|---|---|
| `name` | a word for it, its own in the set (required): `set.names` |
| `glyph` | its glyph, or `null` for a blank (required) |
| `glyphset` | where its glyph is, if not the set's `glyphset` |
| `association` | what it stands for, split at commas: `set.associations` |
| `relations` | what it is to others: `[word, other]` (other a symbol's name) or `[word]`, a list of them: `set.lexicon` |

A relation's word is the set's own, from its `words` (`"words": {
"abides": "stays" }`), or one every set knows: becomes and follows
(maps: the symbol becomes the other), opposes and mirrors (swaps),
endures and keeps (stays), unmakes (undoes), and the kinds' own names,
maps, stays, swaps, undoes and identity. A deduction lock steered by the
set (`steer: true`, a `lexicon` source) picks only laws keeping them.

Each glyph keeps its own glyphset's size and padding. A set of `glyphs`
has its glyphs' names as its `names` (`""` for a blank), and no
associations.

## Scripted: `NAME.rhai`

Its opening comment is its description.

| function | gives |
|---|---|
| `options()` *(optional)* | `#{ NAME: default }`, as an illustration's |
| `symbols(o)` | `#{ glyphset, glyphs, style, size }`: as the JSON file (`symbols` too), or `glyph` and `count` for the same glyph that many times; `style` and `size` optional, one of them must give a size |
| `draw(o, symbol, glyph)` | a canvas for each non-blank symbol: `symbol` the whole number, `glyph` its glyph as placed |

The glyph is what layout measures and places: pick one whose box covers
what `draw` draws.
