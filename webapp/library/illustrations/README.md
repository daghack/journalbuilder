# Illustration files

An illustration draws lock values as canvases: a StarChart as its pages, a Maze
with a glyph in each cell, a cipher text in balanced-ternary marks. Locks
stay plain data and never draw (see locks/README.md); an illustration attached
to a chain draws what it's wired to, and a journal adds the canvases to
its pages:

```rhai
let lock = new_lock("raven")
	.add("enc", "huffman_encode", #{ input_base: 27, output_base: 3 })
	.add("sky", "star_chart", #{ input_base: 27, output_base: 3 })
	.connect("enc.code", "sky.code")
	.attach("pages", "star_pages", #{ large_star: 33.0 })
	.connect("sky.chart", "pages.chart");
// or, from chains/raven_sky.rhai, illustrations and all:
// let lock = chain("raven_sky");
let result = lock.run(#{ "enc.plain_text": text });
for canvas in result.canvases("pages") {
	let page = new_page(#{ size: vec2(1200, 1600) });
	page.add(canvas);
	journal_entry.add(page);
}
```

`lock.attach("pages", "star_pages", ...)` loads `star_pages.rhai` from
the journal's `illustrations/`, or else from here, the library's. Wiring
a value to an illustration leaves the chain as it was: the value is still an output, or an
input still needing its value, and locking and unlocking never run the
illustration. A chain file attaches illustrations too (see chains/README.md).
Adding an illustration means adding a file; nothing needs recompiling.

A journal can also fetch an illustration and run it on its own, with no chain:

```rhai
let marks = illustration("trit_message", #{ per_row: 24 });
marks.inputs();   // #{ message: "Base3Symbol", heading_style: "TextStyle", ... }
let canvases = marks.run(#{ message: symbols(3, "CAB") });
// Options for one run, over the ones it was fetched with:
let more = marks.run(#{ message: symbols(27, "HI") }, #{ base: 27, title: "HI" });
```

`illustration(name[, options])` finds the file as `attach` does.
`run([inputs[, options]])` gives an array of canvases, as `result.canvases`
does. Its inputs take lock values (`symbols(...)`, `result.get(name)`), values
as lock files write them, strings, and `text_style(...)`, `glyphset(...)` or
`layout(...)`, each checked against its input's type; an input left out takes
its fallback.

## What an illustration file defines

| function | returns |
|---|---|
| `options()` *(optional)* | `#{ NAME: default }`: its options. `lock.attach`, `illustration` and its `run` can give only these, each like its default (a whole number is fine for a number, and comes as one). |
| `inputs(o)` | `#{ NAME: type }`: the values it draws, typed as lock files type them (`Base27Symbol`, `HuffmanCode`, `Maze`, `StarChart`, `Any`). They can follow the options: `trit_message`'s input is `` `Base${o.base}Symbol` ``. |
| `render(o, i)` | a canvas, or an array of canvases |
| `fallbacks(o)` *(optional)* | `#{ NAME: value }`: what inputs nothing's wired to draw with. The library's illustrations take each kind of text they write as a `TextStyle` input, so a chain can wire in a style source, and give fallbacks for them made from their options (a `<role>_size` option for each one's size). A `TextStyle` input comes whole, `#{ style, type, paragraph }`, and what a wired style leaves out (a pen-only style's glyphset and size, say) is taken from the fallback's. An input with no fallback must be wired. |
| `example()` *(optional)* | `#{ NAME: value }`: values to draw when nothing's wired, which the web editor previews and `cargo test` checks it draws |

`o` is the options, its defaults with what `lock.attach`, or `illustration`
and its `run`, gave over them.
`i` holds the values as lock files see them: symbols as arrays of whole
numbers, a value kind's data as its map. An illustration runs in the journal's
engine, so it can call everything a journal can: `new_canvas`, glyphsets,
brushes, `art::`, and a value kind's functions (`maze.path()`,
`maze.cells()`).

```rhai
// maze_glyphs: a Maze drawn on a grid of cell by cell.

fn options() {
	#{ cell: 70.0, corridors: "#9b2318", glyphs: "#2b1d12" }
}

fn inputs(o) {
	#{ maze: "Maze", corridor_style: "TextStyle", glyph_style: "TextStyle" }
}

// A style source gives a text style's bundle, #{ style, type, paragraph }:
// these give what render uses, and fill in what a wired style leaves out.
fn fallbacks(o) {
	let hand = new_handwriting_style();
	#{
		corridor_style: #{ style: new_style(new_brush_style(o.corridors, "Ink Pen", #{ brush_size: 1.6 }), hand) },
		glyph_style: #{
			style: new_style(new_brush_style(o.glyphs, "Ink Pen", #{ brush_size: 2.2 }), hand),
			type: new_type_style(glyphset("balanced_ternary"), o.cell * 0.8),
		},
	}
}

fn render(o, i) {
	let c = new_canvas();
	c.add(i.maze.path().scale_by(vec2(o.cell, o.cell)), i.corridor_style.style);
	let t = i.glyph_style.type;
	// ... a glyph of t.glyphset in each of i.maze.cells(), at its size (no
	// bigger than a cell holds), in i.glyph_style.style
	c
}

fn example() {
	let maze = new_maze(3, 3, #{ seed: 4 });
	maze.fill(symbols(27, "HELLO WORLD").symbols());
	#{ maze: maze }
}
```

The file's opening comment is its description, shown in the web editor's
palette.

## Symbol sets and design slots

A mark an illustration draws for a symbol is a symbol of a symbol set
(`symbolsets/`, see its README), so which mark stands for which symbol is the
journal's choice. An input typed `SymbolSet` takes a set: wired from a
`symbolset` chain source, or given to `run`; `fallbacks(o)` gives it
`symbol_set("name", options)`. A family of marks (the stars of a sky, a
circular maze's cells) is two inputs, a `SymbolSet` and the symbols that go in its
places (typed `Any`, an empty array for none), checked against the set, so the
choice of mark can itself carry a second message.

Each mark is drawn with `write_at(set.text([symbol]), at, #{ type: #{
glyph_scale: size }, turn })`, which gives a symbolic. With the illustration's
`editor` option set, each is committed to the visual editor
(`mark.commit_to_editor(name)`), so the editor can change its symbol or set;
names are the entry's own, so two uses in one entry need two editors.

A set draws in its own styles. Every illustration that draws a set also
takes a `glyph_style` input (a TextStyle; where the set stands in for
glyphs, the style they'd be in) and a `restyle_set` option, false by
default, that draws the set's marks in its pen instead: `style` in
write_at's settings, which a simple set's glyphs take and a scripted set's
every stroke takes too.

## In the web editor

The lock editor's palette lists every illustration. Wire a chain's value to
one to see what it draws of the test run; New and Edit open an illustration
file in the middle, drawing its example as you type. An illustration written
there is used, by chains and journals in this browser, as soon as it
draws; to add it to the repository, put the file here, give it a page in
the showcase's appendix and an entry in docs/api.md, and rebuild the
illustration.
