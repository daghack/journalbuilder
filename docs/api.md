# The Journal API

Everything a journal script can call: each function, method and property, what it takes, and what it gives back, with short examples and what they draw. The showcase journal (`webapp/journals/showcase`) shows it all drawn at length.

- [Reading This](#reading-this)
- [The Entry and Its Pages](#the-entry-and-its-pages)
- [Canvases and Strokes](#canvases-and-strokes)
- [Vectors and Angles](#vectors-and-angles)
- [Paths](#paths)
- [Styles](#styles)
- [Gradients](#gradients)
- [Images](#images)
- [Glyphsets and Glyphs](#glyphsets-and-glyphs)
- [Text](#text)
- [Keeping Text Clear](#keeping-text-clear)
- [Randomness and Messages](#randomness-and-messages)
- [Generators](#generators)
- [Balanced Ternary](#balanced-ternary)
- [Procedural Art](#procedural-art)
- [Books](#books)
- [Page Layouts](#page-layouts)
- [Marked-Up Text](#marked-up-text)
- [Locks](#locks)
- [Value Kinds](#value-kinds)
- [Journals and Their Files](#journals-and-their-files)
- [Lock, Illustration, Layout and Style Files](#lock-illustration-layout-and-style-files)
- [The Library](#the-library)
- [Building](#building)

## Reading This

A journal is a directory of entries and the files they use (see Journals and Their Files). Each entry is a rhai script: it draws strokes onto canvases, puts canvases on pages, and adds the pages to `journal_entry`, which `journalbuild` renders: one image per canvas, or one per page on parchment, or a PDF. This lists every function a script can call, by what it works on.

Each entry's heading is its signature. `receiver.method(arguments)` is called on a value, as `path.line_to(point)`; a bare `name(arguments)` is a global function; `name = value` is a property, which can be read, and set unless the entry says it's read only. Under it, what it does and gives back, then a table of the arguments it must be given and one of its options, each with its default (or required) and the values it takes. An argument written `options` (or `settings`) is a map, `#{ key: value, ... }`, its keys listed as `options.KEY`; unknown keys are errors. Words in the values, such as ramp or flat, are strings: write them in double quotes.

Examples draw on `page`, a canvas, after the prelude below; the image under each is what it draws, made from the code itself (`tests/api_doc.rs` checks they still match). They're SVG renders in plain strokes, as `journalbuild --svg` draws a page with no svg_style: brushes' textures and pressure show in Darkly's renders, as the showcase's pages do.

```rhai prelude
// The inks, pens and type the examples share; each draws on page.
const INK = "#2b1d12";
const RED = "#9b2318";
const PEN = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 2.2 }), new_handwriting_style());
const RED_PEN = new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 2.2 }), new_handwriting_style());
const PLAIN = glyphset("plain");
const TEXT = #{
	style: new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 2, min_pressure: 0.4, pressure_profile: "constant" }), new_handwriting_style()),
	type: new_type_style(PLAIN, 26),
};
let page = new_canvas();
```

Every call has one shape: what it needs, in order, then one map of everything optional, which can be left out: path.hatch(4, #{ angle: 0.3 }). A constructor's options also take any property its value can be set by, checked as setting it is: new_brush_style(colour, brush, #{ brush_size: 2, pressure_profile: constant }) is a brush style with its pressure_profile set. Text calls take one settings map: a style, a type and a paragraph, as layout roles do, so a role can be passed straight in. Canvases, pages, the entry, trees and lock chains all take what's put in them with add, which gives back what it was called on, so calls chain.

Units: coordinates are canvas units, one pixel at --scale 1, with y running down the page. Angles are radians; PI() is rhai's, and degrees(d) converts. Numbers can be whole or decimal anywhere a number is taken, and must be finite; a whole number is needed only where the values say so. Colours are CSS colours: a name, #rgb, #rrggbb, rgb(), rgba(), hsl() or hsla().

Shared values: paths, glyphs, canvases and avoidance trees are shared. Assigning one, passing it or looping over it gives the same value, so changes through any copy reach it; copy() makes an independent one. Their transforms change the value and return it, so calls chain: p.move_to(a).line_to(b). Vecs, glyphsets, styles (of every kind) and pages are plain values: changing one changes that copy only.

A script's own functions and closures: a closure (|x| ...) is called like a function, at(x, y), as well as with at.call(x, y). A call is to a function of its name taking that many arguments if there is one, the script's own or a built-in one, and otherwise to the variable of its name. A script function whose last parameter is o, opts or options can be called without it, f(a) for f(a, #{}), unless the script has an f(a) of its own; a lib's from outside it too, as sky::wash(region, colour). One thing is an error: a closure using a variable from outside it that's named like a function defined earlier in the same script, since rhai would read it as the function. The error names the variable; rename it. A function defined after the closure, or in a file it's run from, makes no difference: what a closure captures is read as itself.

Randomness is seeded, so a journal renders the same every run. random(), hatching, point distributions, random spanning trees, glyphset.glyphs, textbox.fill and place_all, and the procedural art without a seed of its own draw on one generator with a fixed seed. A canvas draws on a stream of its own: the handwriting its strokes are added in, and everything a call that makes it picks (a text call's glyph variants and their places, a layout's pages). Each stream is seeded by the last seed(n) and how many canvases were made since it, not by the generator's numbers, so what's drawn on one canvas, or picked from the generator, leaves every other canvas as it was: only making a canvas before it moves it on.

## The Entry and Its Pages

A script starts with journal_entry, an empty entry, in scope. Whatever journal_entry holds when the script ends is rendered.

### `journal_entry.add(page)`

Adds a copy of a page to the entry. Each page's name, or page_N without one, names its output files. Returns the entry.

| argument | what it does | takes |
|---|---|---|
| `page` | The page to add. | a page, from new_page, page.split or layout.typeset, whose name no other page in the entry has. |

### `journal_entry.add(pages)`

Adds pages, such as split tiles, typeset pages or a book's, in order.

| argument | what it does | takes |
|---|---|---|
| `pages` | The pages to add. | an array of pages, with names no other page in the entry has. |

### `new_page(), new_page(options)`

A new, empty page, its properties (below) set by the options as setting them does.

| option | default | what it does | takes |
|---|---|---|---|
| `options.name` | none | As page.name. | as page.name. |
| `options.size` | () | As page.size. | as page.size. |
| `options.margin` | () | As page.margin. | as page.margin. |
| `options.svg_style` | the defaults below | As page.svg_style. | as page.svg_style. |
| `options.paper` | () | As page.paper. | as page.paper. |
| `options.background` | () | As page.background. | as page.background. |

### `page.add(canvas)`

Adds a copy of the canvas, as it is now, to the page, and returns the page, so new_page(options).add(canvas) is a page. Each canvas renders as an image of its own, darkly_PAGE_CANVAS.png, named after the page and the canvas's name or index.

| argument | what it does | takes |
|---|---|---|
| `canvas` | The canvas to render on the page; later changes to it don't reach the page. | a canvas whose name, or index without one, no other canvas on the page has. |

### `page.add(effect)`

Something happens to the page, over every canvas on it, once they're drawn; returns the page. Effects happen in the order they're added, each to the page as the last left it (a page folded, then torn, is torn across its folds), and several of a kind can be added. They're worked on the page's pixels once Darkly has drawn its ink, so they show in Darkly renders (each canvas's image, and pages on parchment, in PDFs and stitched) but not in SVG output (--svg). On parchment they mark the ink and the paper, and change how the paper catches the light; what's burnt, torn or worn away is transparent, in PNGs and PDFs, or shows the page's background (page.background). On a canvas's own image there's no paper: its ink changes, and what would mark the paper is drawn into the bottom canvas, under the ink. Everything is measured in canvas units, so it looks the same at any --scale, and a split page's tiles each have their part of what happened to the whole.

| argument | what it does | takes |
|---|---|---|
| `effect` | What happens to it. | a PageEffect, from new_water_damage, new_ink_bleed, new_fire_damage, new_fold, new_crumple, new_tear, new_sun_fading, new_stains, new_print_wear, new_gutter or new_deckle. |

### `new_water_damage(region), new_water_damage(region, options)`

Water damage where a page lay wet in a region, to add to a page (page.add(effect)), where it shows. Within the region, its edge roughened into lobes and fibres by noise of its own, the ink lifts in patches, browns as iron gall does, softens and spreads into the paper in a hairy halo along its fibres, and runs downhill in streaks; the paper cockles, carrying the ink a little with it and, on parchment, catching the light. At the edge, what the water carried dried into a tide line, sharp outside and fading in, darker where there was ink nearby to carry, with fainter, broken lines inside it where the water dried back, and a faint mottled stain between.

| argument | what it does | takes |
|---|---|---|
| `region` | Where it was wet, in the page's canvas units. Its subpaths are taken as closed shapes; where they overlap, or one is traced twice, it's still inside (nonzero). | a path enclosing something, all its points finite. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Which noise roughens the edge and places the patches, rings and runs. | a whole number of at least 0. |
| `options.edge` | 14 | How far the edge wanders from the region's outline, in and out, in canvas units: 0 follows it (but for the paper's grain). | a number of at least 0. |
| `options.rings` | 2 | How many fainter tide lines lie inside the rim, where the water dried back. | a whole number of at least 0. |
| `options.ring_gap` | 30 | About how far apart the rim and the rings are, in canvas units. | a number of at least 0. |
| `options.stain` | 1 | How dark the water's own mark is: rim, rings and the stain inside. | a number of at least 0. |
| `options.lift` | 0.4 | How much of the ink lifts where it's soaked, at most (in patches), 0 to 1. | a number of at least 0. |
| `options.bleed` | 1.6 | How far the ink spreads into the paper, in canvas units; its halo spreads four times as far. | a number of at least 0. |
| `options.halo` | 0.6 | How strong the spread ink's halo is. | a number of at least 0. |
| `options.runs` | 0.4 | How much ink runs downhill, in streaks, 0 for none. | a number of at least 0. |
| `options.run_length` | 40 | About how far it runs, in canvas units. | a number of at least 0. |
| `options.cockle` | 1 | How much the wet paper buckles: how far it moves the ink, and how much light it catches. 0 for flat. | a number of at least 0. |
| `options.tide` | #997852 | The colour of what the water left; the paper is darkened toward it. | a CSS colour (its alpha is ignored). |
| `options.wet_ink` | #543824 | The colour wet ink browns toward. | a CSS colour (its alpha is ignored). |
| `options.browning` | 1 | How far wet ink goes toward `wet_ink`, 0 to 1: at 0 it keeps its own colour, and so does what dries at the edge. | a number of at least 0. |
| `options.tolerance` | 0.5 | How closely the region's curves are followed, in canvas units. | a positive number. |

```rhai
// A spill across the text, the foot of the page flooded, and a drop.
let leaf = new_page(#{ name: "drowned", size: vec2(1200, 1600) }).add(text);
leaf.add(new_water_damage(new_circle(vec2(700, 820), 300), #{ seed: 3 }));
leaf.add(new_water_damage(new_rectangle(vec2(600, 1500), 1400, 700), #{ seed: 7, rings: 3, ring_gap: 55, edge: 22, runs: 0.8, run_length: 70 }));
leaf.add(new_water_damage(new_circle(vec2(950, 1250), 55), #{ seed: 14, rings: 0, edge: 6 }));
journal_entry.add(leaf);
```

### `new_ink_bleed(), new_ink_bleed(options)`

The whole page's ink bled into the paper, to add to the page (page.add(effect)), where it shows. Every stroke bleeds alike, wherever it is: its edges soften, it spreads in a halo along the paper's fibres, and it runs downhill a little all along its foot. Water damage (new_water_damage) bleeds ink too, but only within its region, and its runs come and go in patches. Ink keeps its own colour however strong the bleed, and the paper isn't marked. It's the same width on every stroke, so it shows most on fine ones. Add it before what happened to the page later.

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Which noise the paper's fibres are. | a whole number of at least 0. |
| `options.bleed` | 1 | How far the ink spreads into the paper, in canvas units; its halo spreads four times as far. | a number of at least 0. |
| `options.halo` | 0.25 | How strong the spread ink's halo is, 0 for none. | a number of at least 0. |
| `options.runs` | 0.1 | How much ink runs downhill, 0 for none. | a number of at least 0. |
| `options.run_length` | 40 | About how far it runs, in canvas units. | a number of at least 0. |
| `options.grain` | 1 | How much the paper's fibres show, in the halo's hairs and the runs' streaks: 0 for smooth. | a number from 0 to 1. |

```rhai
// Ink that bled as it was written, then a corner that got wet.
journal_entry.add(new_page(#{ name: "bled", size: vec2(1200, 1600) }).add(text)
	.add(new_ink_bleed(#{ seed: 2, halo: 0.4, runs: 0.5, run_length: 12 }))
	.add(new_water_damage(new_circle(vec2(1100, 1500), 300), #{ seed: 3 })));
```

### `new_fire_damage(region), new_fire_damage(region, options)`

A region of a page burnt away, to add to the page (page.add(effect)), where it shows. The fire eats past the region's outline in round bites of its own, and there's nothing left inside. Its edge is black, uneven and crumbling, gone to grey ash here and there, and curls, catching the light; beyond it the paper is toasted brown, then scorched, fainter for a long way, and its ink goes to rust and thins. Sparks burn small holes near it, and smoke stains the page above it.

| argument | what it does | takes |
|---|---|---|
| `region` | What burnt, in the page's canvas units; it can run off the page, to burn an edge or a corner. Its subpaths are taken as closed shapes (nonzero, as new_water_damage's). | a path enclosing something, all its points finite. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Which noise eats the edge and places the sparks, ash and scorching. | a whole number of at least 0. |
| `options.edge` | 26 | How deep the bites the fire takes past the outline are, and how far short of it it stops between them, in canvas units: 0 follows it. | a number of at least 0. |
| `options.char` | 9 | About how wide the black edge is, in canvas units. | a number of at least 0. |
| `options.brown` | 38 | About how far the toasted brown reaches past it, in canvas units; the faint scorch goes several times as far. | a number of at least 0. |
| `options.pinholes` | 1 | How many sparks burnt through near it: 0 for none, 2 for twice as many. | a number of at least 0. |
| `options.soot` | 0.5 | How dark the smoke above it is, 0 for none. | a number of at least 0. |
| `options.curl` | 1 | How much the edge curls and catches the light, 0 for flat. | a number of at least 0. |
| `options.tolerance` | 0.5 | How closely the region's curves are followed, in canvas units. | a positive number. |

```rhai
// A corner burnt off, and a hole burnt through the text.
let leaf = new_page(#{ name: "burnt", size: vec2(1200, 1600) }).add(text);
leaf.add(new_fire_damage(new_circle(vec2(1200, 1600), 380), #{ seed: 4 }));
leaf.add(new_fire_damage(new_circle(vec2(330, 620), 60), #{ seed: 9, edge: 18, brown: 26, soot: 0.8 }));
journal_entry.add(leaf);
```

### `new_fold(lines), new_fold(lines, options)`

A page folded along lines and opened out again, to add to the page (page.add(effect)), where it shows. Beside each fold the paper still stands a little from flat, so either side catches the light its own way. Along the crease the surface is rubbed off in flakes, the ink with it, leaving pale fibre, and dirt has worked in beside it. Where folds of the same path cross, paper worn enough has gone right through.

| argument | what it does | takes |
|---|---|---|
| `lines` | Where it's folded, in the page's canvas units: along each subpath, from its start to its end, so a fold across the whole page runs from edge to edge. Put folds that cross in one path (path.append) for them to wear through where they do. | a path with a line in it, all its points finite. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Which noise wanders the crease off true and places its wear and dirt. | a whole number of at least 0. |
| `options.valley` | true | Folded toward the reader, the crease at the bottom of a valley; false for away, the crease a ridge. Which side is light and which dark changes with it. | a boolean. |
| `options.depth` | 1 | How far from flat the paper still stands: how strongly the light changes across it. 0 for pressed flat. | a number of at least 0. |
| `options.reach` | 150 | How far from the crease the paper bends back to flat, in canvas units. | a positive number. |
| `options.wear` | 0.6 | How much of the surface is rubbed off along it, 0 for none. From about 0.5, crossing folds wear through. | a number of at least 0. |
| `options.grime` | 0.6 | How much dirt has worked in, 0 for none. | a number of at least 0. |
| `options.tolerance` | 0.5 | How closely the lines' curves are followed, in canvas units. | a positive number. |

```rhai
// A letter folded in three and then across, and carried a long time.
let folds = new_line(vec2(0, 530), vec2(1200, 538))
	.append(new_line(vec2(0, 1072), vec2(1200, 1064)))
	.append(new_line(vec2(604, 0), vec2(597, 1600)));
journal_entry.add(new_page(#{ name: "letter", size: vec2(1200, 1600) }).add(text)
	.add(new_fold(folds, #{ seed: 5, wear: 1.3, grime: 1 })));
```

### `new_crumple(), new_crumple(options)`

The whole page balled up and flattened out again, to add to the page (page.add(effect)), where it shows. It's folded over and over at random and opened out, so each crease turns a corner where it meets an earlier one, up on one side and down on the other: ridges, worn pale, and valleys, dirty, with the facets between catching the light.

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Where it creases. | a whole number of at least 0. |
| `options.depth` | 1 | How far from flat it still is: how strongly the facets' light differs. | a number of at least 0. |
| `options.size` | 260 | About how big the big facets are, in canvas units; smaller ones lie among them. | a positive number. |
| `options.wear` | 0.6 | How much ink is rubbed off along the ridges, 0 for none. | a number of at least 0. |
| `options.grime` | 0.6 | How much dirt is in the valleys, 0 for none. | a number of at least 0. |

```rhai
journal_entry.add(new_page(#{ name: "thrown_away", size: vec2(1200, 1600) }).add(text).add(new_crumple(#{ seed: 2 })));
```

### `new_tear(path), new_tear(path, options)`

Paper torn, to add to the page (page.add(effect)), where it shows: a piece torn away inside each closed subpath, and a rip along each open one, widest at its start and closing to nothing at its end. The torn edge is ragged, the paper's surface peeled back from it unevenly to show the pale, matted fibre inside, its ink gone, and lifts a little, catching the light.

| argument | what it does | takes |
|---|---|---|
| `path` | What's torn, in the page's canvas units. A closed subpath can run off the page, to tear off an edge or a corner; start an open one off the page for a rip in from its edge. | a path, all its points finite. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Which noise roughens the edge and peels the surface. | a whole number of at least 0. |
| `options.edge` | 7 | How far the torn edge wanders from the path, in canvas units. | a number of at least 0. |
| `options.peel` | 9 | About how wide the bare strip along the edge is at its widest, in canvas units; 0 for a clean tear. | a number of at least 0. |
| `options.gap` | 9 | How far open a rip is at its start, in canvas units. | a number of at least 0. |
| `options.lift` | 1 | How much the edge lifts and catches the light, 0 for flat. | a number of at least 0. |
| `options.tolerance` | 0.5 | How closely the path's curves are followed, in canvas units. | a positive number. |

```rhai
// A corner torn off, and a rip in from the left edge.
let corner = new_polyline([vec2(820, -60), vec2(880, 90), vec2(1010, 190), vec2(1090, 330), vec2(1260, 400), vec2(1260, -60)], #{ closed: true });
let rip = new_polyline([vec2(-10, 800), vec2(130, 770), vec2(260, 812), vec2(400, 790), vec2(470, 830)]);
journal_entry.add(new_page(#{ name: "torn", size: vec2(1200, 1600) }).add(text).add(new_tear(corner.append(rip), #{ seed: 3 })));
```

### `new_sun_fading(), new_sun_fading(options)`

The whole page left in the sun, to add to the page (page.add(effect)), where it shows. Its ink fades to a thin brown, the faintest first, and the paper bleaches toward bone, a little more on the side the light came from. Where something lay on it, the ink and the paper's colour are kept, leaving its silhouette, its edges softened as the shadows moved through the day, with dust along them.

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Which noise makes the fading uneven and places the dust. | a whole number of at least 0. |
| `options.covered` | none | What lay on the page, in its canvas units. Its subpaths are taken as closed shapes (nonzero, as new_water_damage's). | a path enclosing something, or () for nothing. |
| `options.fade` | 0.65 | How much of the ink goes, 0 for none to 1 for nearly all. | a number of at least 0. |
| `options.bleach` | 0.6 | How far the paper bleaches, 0 to 1. | a number of at least 0. |
| `options.angle` | -0.9 | Which way the light came from, in radians clockwise from the right: -0.9 is the top right. | a number, in radians. |
| `options.drift` | 7 | How far the shadows moved, in canvas units: how soft the silhouette's edges are. | a number of at least 0. |
| `options.dust` | 0.6 | How much dust gathered along the edges, 0 for none. | a number of at least 0. |
| `options.tolerance` | 0.5 | How closely the covering shapes' curves are followed, in canvas units. | a positive number. |

```rhai
// A card left lying on a page in a window.
let card = new_rectangle(vec2(330, 1270), 330, 220).rotated(vec2(330, 1270), -0.13);
journal_entry.add(new_page(#{ name: "window", size: vec2(1200, 1600) }).add(text).add(new_sun_fading(#{ covered: card, seed: 2 })));
```

### `new_stains(), new_stains(options)`

Stains soaked into the page, to add to the page (page.add(effect)), where they show: tea, coffee, a watercolourist's spilt water, smoke. Each is a lobed blot, its edge wandering, mottled inside and darker at its rim where it dried, laid over the paper and the ink alike, as a transparent colour is. They fall about the page, or within a region of it, and stains that overlap darken each other.

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Where they fall, how big each is, and the noise that shapes them. | a whole number of at least 0. |
| `options.count` | 5 | How many. | a whole number of at least 0. |
| `options.size` | 260 | About how wide the biggest is, in canvas units; others are smaller, down to about a third of it. | a positive number. |
| `options.color` | #998770 | Their colour, which the paper and ink are darkened toward. | a CSS colour (its alpha is ignored). |
| `options.strength` | 0.45 | How dark they are, 0 for none. | a number of at least 0. |
| `options.rim` | 0.6 | How much darker their rims are, where they dried: 0 for none, as smoke leaves them. | a number of at least 0. |
| `options.soft` | 0 | How far their edges fade over, in canvas units: 0 for an edge that dried, more for smoke or damp. | a number of at least 0. |
| `options.region` | the whole page | Where they fall (their middles; they spread past it). Its subpaths are taken as closed shapes (nonzero, as new_water_damage's). | a path enclosing something, or () for the whole page. |
| `options.tolerance` | 0.5 | How closely the region's curves are followed, in canvas units. | a positive number. |

```rhai
// Grey-violet stains, and dark smoke along the foot of a page.
let leaf = new_page(#{ name: "stained", size: vec2(1200, 1600) }).add(text);
leaf.add(new_stains(#{ seed: 3, count: 4, size: 420, color: "#8f86a0", strength: 0.35, rim: 0.5 }));
leaf.add(new_stains(#{ seed: 8, size: 500, color: "#5d5b59", rim: 0, soft: 90, region: new_rectangle(vec2(600, 1450), 1200, 300) }));
journal_entry.add(leaf);
```

### `new_print_wear(), new_print_wear(options)`

The page's ink as old print, or a photocopy, gives it back, to add to the page (page.add(effect)), where it shows: its edges roughened, faint ink dropped out and the rest gone solid, the paper showing through solid ink in fine specks, and toner scattered in dots near it.

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Where the specks and dots fall. | a whole number of at least 0. |
| `options.wear` | 0.25 | How much of the paper shows through the ink, in specks, and how rough its edges are: 0 for none, 1 for about a third. | a number from 0 to 1. |
| `options.contrast` | 0.5 | How hard ink is pushed to all or nothing: 0 leaves it as it is, 1 drops what's under half there and makes the rest solid. | a number from 0 to 1. |
| `options.scatter` | 0.4 | How much toner lands near the ink, 0 for none. | a number of at least 0. |

```rhai
journal_entry.add(new_page(#{ name: "copied", size: vec2(1200, 1600), paper: "photocopy" }).add(text).add(new_print_wear(#{ scatter: 0.6 })));
```

### `new_gutter(), new_gutter(options)`

The shadow of a book's binding along one side of the page, to add to the page (page.add(effect)), where it shows: dark at the spine, falling away fast and then slowly, the page catching the light where it turns down into it. It's measured from the edge of the page (its size, or its strokes' region without one).

| option | default | what it does | takes |
|---|---|---|---|
| `options.side` | left | Which side the spine is on: left for a right-hand page, right for a left-hand one. | left, right, top or bottom. |
| `options.width` | 160 | How far into the page its shadow reaches, in canvas units. | a positive number. |
| `options.depth` | 0.45 | How dark it is at the spine: 0 for none, 1 for black. | a number from 0 to 1. |

```rhai
journal_entry.add(new_page(#{ name: "recto", size: vec2(1200, 1600) }).add(text).add(new_gutter(#{ width: 200 })));
```

### `new_deckle(), new_deckle(options)`

The page's edges deckled, to add to the page (page.add(effect)), where they show: ragged and thinning to fibres, as handmade paper's are, nothing past them (transparent, in PNGs and PDFs, unless the page has a page.background). It's measured from the edge of the page (its size, or its strokes' region without one).

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Which noise makes the edge wander. | a whole number of at least 0. |
| `options.sides` | all four | Which edges are deckled; the rest are left cut. | an array of left, right, top and bottom, at least one. |
| `options.width` | 9 | How far in from the edge it wanders, in canvas units. | a number of at least 0. |
| `options.feather` | 4 | How far it thins to nothing over, in canvas units. | a number of at least 0. |

```rhai
// A book's page: deckled but for the bound edge, in the binding's shadow.
journal_entry.add(new_page(#{ name: "leaf", size: vec2(1200, 1600) }).add(text)
	.add(new_deckle(#{ sides: ["top", "right", "bottom"] }))
	.add(new_gutter()));
```

### `page.name = text`

The page's name in output files.

| argument | what it does | takes |
|---|---|---|
| `text` | The page's name in output files. | a string of letters, digits, underscores, hyphens and dots, not starting with a dot, unique among its siblings. Reading it gives () until it's set. |

### `page.size = size`

A set size: the page is exactly the region from the origin to this, and strokes past its edges are cut off.

| argument | what it does | takes |
|---|---|---|
| `size` | The page's width and height. | a vec, vec2(width, height), each at least 1; or () (the default) for as big as the page it's drawn on (page.paper), or as its strokes. |

### `page.paper = name`, `page.paper = page`

What the page is drawn on when it's rendered on paper (journalbuild --parchment, and its PDFs): parchment, an old scroll's, mottled cream and tan and browning toward ragged edges; cream, greyer and quieter, its edges barely darkened; or photocopy, white paper as a photocopier gives it back, veined with the creases of the sheet it was copied from, clouded grey, gritty with toner in patches and toward its edges. The GPU draws parchment; the others are drawn on the CPU. Reading it gives () until it's set, or the journal's paper once the entry is built.

Or it's another page, drawn on as it is now (later changes to it don't reach this one): its ink, its own paper and everything that's happened to it are this page's paper, so an old page can be faded and written over. What happens to this page then happens to that ink as it does to paper: water stains it but doesn't make it run, and the sun bleaches it. Where the old page is burnt or torn away, there's nothing to draw on. The old page needn't be in the entry, can be blank, and can be drawn on another page itself. This page is as big as it is unless its own size is set, which must then be the same; splitting this page, or journalbuild --crop, cuts both alike. Rendered other than on paper (each canvas by itself, or --svg), only this page's own canvases are drawn.

| argument | what it does | takes |
|---|---|---|
| `name` | The paper. | parchment, cream or photocopy; or () (the default) for the journal's (journal.json's paper), or parchment. |
| `page` | The page to draw on. | a page with a size (page.size, or a typeset page's), not a split page's tile. |

```rhai
// A page left in the sun until it's hardly there, and written over.
let old = new_page(#{ name: "old", size: vec2(1200, 1600) }).add(text).add(new_sun_fading(#{ fade: 1.1, bleach: 1.1 }));
let newer = write_line("written since", vec2(200, 700), #{ style: PEN, type: new_type_style(glyphset("plain"), 90) });
journal_entry.add(new_page(#{ name: "over_it", paper: old }).add(newer));
```

### `page.background = colour`

What shows behind the page where its paper's gone, when it's rendered on paper (journalbuild --parchment, and its PDFs): where it's burnt, torn, worn through or deckled away. What's left of the paper covers it. A page drawn on another (page.paper) shows its own background through that page's holes, not that page's. A split page's tiles keep it. Rendered other than on paper (each canvas by itself, or --svg), it isn't drawn. Reading it gives the colour as it was given, or ().

| argument | what it does | takes |
|---|---|---|
| `colour` | The colour behind it. | a CSS colour, which can be partly transparent; or () (the default) for nothing, leaving what's gone transparent. |

```rhai
// A burnt corner, black behind it.
let leaf = new_page(#{ name: "on_black", size: vec2(1200, 1600), background: "black" }).add(text);
journal_entry.add(leaf.add(new_fire_damage(new_circle(vec2(1200, 1600), 380), #{ seed: 4 })));
```

### `page.margin = number`

Space round each canvas's strokes.

| argument | what it does | takes |
|---|---|---|
| `number` | How much space, in canvas units, 0 for none. | a number of at least 0; or () (the default) for half the largest brush size on the canvas, enough that brush marks at the edges aren't cut off. |

### `page.svg_style = options`

How the page's SVG output (--svg) is drawn.

| argument | what it does | takes |
|---|---|---|
| `options` | Keys left out keep their defaults. | a map of the keys below, or () for plain strokes. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.roughness` | 1 | How far each stroke is roughened. | a number of at least 0. |
| `options.point_sample_distance` | 1 | How far apart strokes are sampled, in canvas units. | a positive number. |
| `options.trail_off_percent` | 0.15 | How much of each end of a stroke tapers away, as a fraction of it. | a number of at least 0. |
| `options.noise_amplitude` | 0.3 | How much noise is in the opacity of the image the SVG is rasterised to. | a number of at least 0. |

### `page.split(), page.split(options)`

Cuts a named page into a grid of tiles, each a page of its own named NAME_ROW_COLUMN (counting from 0), row by row, the tiles counted or of a set size, across and down. Each tile renders exactly its share of the pixels of the whole page's render, strokes crossing a seam drawn whole and cut off at it, so a canvas's tiles placed side by side make up its render. Gives the tiles as an array. Fails for a page with no name, nothing drawn, or that is a tile itself.

| option | default | what it does | takes |
|---|---|---|---|
| `options.columns` | 1 | How many tiles across. Not with tile_width. | a whole number from 1 to 1000. |
| `options.rows` | 1 | How many tiles down. Not with tile_height. | a whole number from 1 to 1000. |
| `options.tile_width` | none | Tiles this wide, in canvas units: the grid grows evenly round the page to a whole number of them. Not with columns. | a positive number. |
| `options.tile_height` | none | Tiles this tall, as tile_width. Not with rows. | a positive number. |

### `page.tile`

Read only: a tile's place in its page's grid, #{ row, column, rows, columns }, or () for a page that isn't a tile.

## Canvases and Strokes

A canvas holds strokes, each a path drawn in a style. It's cropped to its strokes when rendered, plus the page's margin.

### `new_canvas(), new_canvas(options)`

A new, empty canvas, with a random stream of its own for the strokes added to it: the next from the last seed(n) (see seed).

| option | default | what it does | takes |
|---|---|---|---|
| `options.name` | none | As canvas.name. | as canvas.name. |

canvas.add puts a copy of what it's given on the canvas, as it is now (later changes don't reach the canvas), and returns the canvas, so adds chain.

### `canvas.add(path, style), canvas.add(path, style, options)`

Adds the path, drawn in the style. With covers, it lies over what's on the canvas already: what's there is cut back out of the shape it covers, by the width its ink spreads, so a figure drawn over a ground shows the ground's strokes stopping at its edge rather than running under it.

| argument | what it does | takes |
|---|---|---|
| `path` | The lines to draw. | a path whose points are all finite (no infinity or NaN). |
| `style` | How the strokes are drawn: their brush style and handwriting. | a style, from new_style or default_style. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.covers` | false | What the path covers of the strokes already on the canvas: they're cut out of it. true is the path's own shape, every subpath closed. | true, false, or a path (closed shapes, as for hatching). |
| `options.fill_rule` | holes | Which parts of the covering shape's overlapping subpaths are inside. Only with covers. | holes, evenodd or nonzero, as for hatch. |
| `options.reach` | each stroke's own | How far outside the shape the strokes are cut back, in place of how far each one's ink spreads (2.4 times its brush_size at its max_pressure, half what Darkly draws). Only with covers. | a number of at least 0. |

```rhai render=canvas_add
page.add(new_circle(vec2(50, 50), 45), PEN);
page.add(new_rectangle(vec2(170, 50), 120, 80), RED_PEN);
```

![canvas_add](images/canvas_add.svg)

```rhai render=canvas_add_covers
let ground = new_rectangle(vec2(150, 50), 300, 100);
page.add(ground.hatch(5.0, #{ angle: 0.6 }), PEN);
page.add(new_circle(vec2(150, 50), 38), RED_PEN, #{ covers: true });
```

![canvas_add_covers](images/canvas_add_covers.svg)

### `canvas.keep_bare(shape), canvas.keep_bare(shape, options)`

Keeps the canvas's strokes out of a closed shape: those on it now, and those added to it later, each cut back from the shape by the width its ink spreads, so the shape is left bare as an engraver leaves a lit face or the moon's road. Gives the canvas.

| argument | what it does | takes |
|---|---|---|
| `shape` | What's kept bare. Every subpath is taken as a closed shape, as for hatching. | a path, all its points finite. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.fill_rule` | holes | Which parts of the shape's overlapping subpaths are inside. | holes, evenodd or nonzero, as for hatch. |
| `options.reach` | each stroke's own | How far outside the shape strokes are cut back, in place of how far each one's ink spreads. | a number of at least 0. |

```rhai render=keep_bare
let ground = new_canvas().keep_bare(new_circle(vec2(150, 50), 30));
ground.add(new_rectangle(vec2(150, 50), 300, 100).hatch(5.0, #{ angle: 0.6 }), PEN);
page.add(ground);
```

![keep_bare](images/keep_bare.svg)

### `canvas.add(glyph, style), canvas.add(glyphs, style)`

Adds a placed glyph's strokes, or each of an array of glyphs', drawn in the style; an array's glyphs join up as glyphset.joined says.

| argument | what it does | takes |
|---|---|---|
| `glyph`, `glyphs` | What to draw, where it's placed. | a glyph, or an array of them (as glyphset.glyphs or textbox.fill give); a blank one (a space) adds nothing. |
| `style` | How the strokes are drawn: their brush style and handwriting. | a style, from new_style or default_style. |

### `canvas.add(glyph, styles)`

Adds a placed glyph's parts (see glyph.parts), each in the style styles has under its name, in name order, as canvas.add(parts, styles) does; parts with no style aren't drawn.

| argument | what it does | takes |
|---|---|---|
| `glyph` | What to draw, where it's placed. | a glyph. |
| `styles` | Its parts' styles, by name. | a map of part names to styles, every name one of the glyph's parts. |

```rhai render=glyph_parts
let figures = glyphset("figures");
let fine = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.2 }), new_handwriting_style());
let dots = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 3 }), new_handwriting_style());
let gull = figures.glyph("gull", #{ scale: 150.0, position: vec2(90, 80) });
page.add(gull, #{ outline: PEN, lines: fine, legs: fine, mantle: RED_PEN, tips: dots, eye: dots, spot: RED_PEN });
let pig = figures.glyph("pig", #{ scale: 150.0, position: vec2(260, 80) });
page.add(pig, #{ outline: PEN, legs: PEN, far_legs: fine, hooves: fine, snout: fine, nostrils: dots, ear: RED_PEN, eye: dots, mouth: fine, tail: RED_PEN });
```

![glyph_parts](images/glyph_parts.svg)

### `canvas.add(other), canvas.add(other, options), canvas.add(canvases)`

Adds every stroke on another canvas, or each of an array of canvases (as fill_with_text gives), in its own style. The symbolics the other canvas holds (see Symbol Sets: a symbolic itself, and those added to a canvas) come with their strokes, so this canvas holds them too, after its own, and commit_to_editor offers each to the visual editor. With covers, the other canvas lies over what's on this one already: what's there is cut back out of the shape it covers, as an added path's covers does, so a figure drawn on a canvas of its own stands in front of the layers behind it without each of them being drawn around it.

| argument | what it does | takes |
|---|---|---|
| `other`, `canvases` | The canvases whose strokes are copied. | a canvas (this one included), or an array of them. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.covers` | false | What the other canvas covers of the strokes already on this one: they're cut out of it. A canvas has no shape of its own, so this is the shape: its silhouette, holes and all, rather than where its ink is. | false, or a path (closed shapes, as for hatching). |
| `options.fill_rule` | holes | Which parts of the covering shape's overlapping subpaths are inside. Only with covers. | holes, evenodd or nonzero, as for hatch. |
| `options.reach` | each stroke's own | How far outside the shape the strokes are cut back, in place of how far each one's ink spreads. Only with covers. | a number of at least 0. |

```rhai render=canvas_add_canvas_covers
let ground = new_canvas().add(new_rectangle(vec2(150, 50), 300, 100).hatch(5.0, #{ angle: 0.6 }), PEN);
let disc = new_circle(vec2(150, 50), 38);
let figure = new_canvas().add(disc, RED_PEN).add(disc.hatch(6.0, #{ angle: -0.6 }), RED_PEN);
page.add(ground).add(figure, #{ covers: disc });
```

![canvas_add_canvas_covers](images/canvas_add_canvas_covers.svg)

### `canvas.add(parts, styles)`

Adds each path of a map of parts, as art::bramble, art::eye, art::huffman_stars, art::moon and art::snake give them, in the style styles has under its name, in name order; parts with no style aren't drawn. A part named fill, or starting fill_, is laid flat in its style's colour, as path.flood lays a shape, rather than drawn.

| argument | what it does | takes |
|---|---|---|
| `parts` | The paths, by name. | a map of names to paths, and to anything else so long as it isn't styled (as an eye's iris_radius). |
| `styles` | Their styles, by part name. | a map of part names to styles, every name one of the parts'. |

### `canvas.name = text`

The canvas's name in output files; without one, its index on the page.

| argument | what it does | takes |
|---|---|---|
| `text` | The canvas's name in output files. | a string of letters, digits, underscores, hyphens and dots, not starting with a dot, unique among its siblings. Reading it gives () until it's set. |

### `canvas.bounds()`

What the canvas's strokes cover, their widths included: #{ min, max, center, width, height }, min, max and center being vecs. Fails for an empty canvas.

### `canvas.translate_by(offset)`

Moves every stroke. Returns the canvas.

| argument | what it does | takes |
|---|---|---|
| `offset` | How far to move, across and down. | a vec. |

### `canvas.scale_by(factor)`

Scales every stroke about the origin, across and down separately; brush sizes stay as they are. Returns the canvas.

| argument | what it does | takes |
|---|---|---|
| `factor` | How many times bigger, across and down: below 1 shrinks, and negative flips through the origin. vec2(s, s) scales both ways alike. | a vec. |

```rhai render=canvas_scale_by
let ring = new_canvas().add(new_circle(vec2(30, 30), 25), PEN);
page.add(ring.copy());
page.add(ring.copy().scale_by(vec2(3, 1)).translate_by(vec2(50, 0)));
page.add(ring.copy().scale_by(vec2(0.6, 1.6)).translate_by(vec2(222, 0)));
```

![canvas_scale_by](images/canvas_scale_by.svg)

### `canvas.size_to(target), canvas.size_to(target, options)`

Scales the canvas about the origin and moves it so that what its strokes cover, their widths included (as canvas.bounds() gives), fills the target's box less the padding: stretched across and down separately, or, keeping its proportions, as big as fits and centred. Brush sizes stay as they are, so its lines are scaled to leave room for them. Lines with no extent one way, as a straight line across, can't be stretched that way and are centred. Returns the canvas. Fails for an empty canvas or target, a page with no size, or padding that leaves no room.

| argument | what it does | takes |
|---|---|---|
| `target` | What to fill: a page from the origin to its page.size, or another canvas's bounds. | a page with a size, or a canvas or symbolic with strokes (this one included). |

| option | default | what it does | takes |
|---|---|---|---|
| `options.padding` | 0 | Room left inside the target's edges, all round. | a number of at least 0. |
| `options.keep_proportions` | false | Scale both ways alike, as big as fits, and centre it, instead of stretching it to fill. | true or false. |

```rhai render=canvas_size_to
let star = new_canvas().add(new_star(vec2(0, 0), 10, 4, 5), PEN);
for (keep, i) in [false, true] {
	let frame = new_canvas().add(new_rectangle(vec2(90 + i * 200, 55), 170, 100), RED_PEN);
	page.add(frame);
	page.add(star.copy().size_to(frame, #{ padding: 10, keep_proportions: keep }));
}
```

![canvas_size_to](images/canvas_size_to.svg)

### `canvas.rotate_around(point, angle)`

Turns every stroke about a point. Returns the canvas.

| argument | what it does | takes |
|---|---|---|
| `point` | The centre of the turn. | a vec. |
| `angle` | How far to turn. Positive turns clockwise, y being down. | a number, in radians. |

```rhai render=canvas_rotate_around
let bar = new_canvas().add(new_rectangle(vec2(60, 60), 110, 24), PEN);
for i in 0..4 {
	page.add(bar.copy().rotate_around(vec2(60, 60), i * PI() / 4.0));
}
```

![canvas_rotate_around](images/canvas_rotate_around.svg)

### `canvas.translated(offset), canvas.rotated(point, angle), canvas.scaled(factor)`

A copy of the canvas moved as translate_by, rotate_around and scale_by move it in place; the canvas itself is unchanged. The copy's random stream is split off the canvas's, as canvas.copy's is.

| argument | what it does | takes |
|---|---|---|
| `offset` | How far to move, across and down. | a vec. |
| `point`, `angle` | The centre of the turn, and how far: positive turns clockwise. | a vec, and a number in radians. |
| `factor` | How many times bigger, across and down, about the origin. | a vec. |

```rhai render=canvas_translated
let mark = new_canvas().add(new_star(vec2(40, 50), 36, 14, 5), PEN);
page.add(mark).add(mark.translated(vec2(100, 0)).rotated(vec2(140, 50), 0.6)).add(mark.scaled(vec2(0.6, 0.6)).translated(vec2(210, 20)));
```

![canvas_translated](images/canvas_translated.svg)

### `canvas.warp(f), canvas.warp(f, options)`

Bends every stroke on the canvas point by point, in place: each stroke's lines are cut to at most step long and each point put where f says. Gives the canvas. What it held as symbolics is strokes after, and can't be drawn again as other symbols.

| argument | what it does | takes |
|---|---|---|
| `f` | Where each point goes. | a function \|p\| giving a vec for the vec p. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.step` | 4 | How long the lines are cut to, at most, before they're bent: shorter bends more smoothly. | a number above 0. |

### `canvas.copy()`

An independent copy of the canvas. Its random stream is split off the canvas's (moving the canvas's on), so strokes added to each later are gone over each their own way.

### `canvas.commit_to_editor(name)`

Hands the canvas to the web editor's visual editor (the Ctrl/⌘+P preview), to place by hand there: moved, turned, scaled, stretched, flipped, skewed, its corners pinned, hidden, locked, aligned and re-inked. The edit is kept in the journal's edits/ENTRY.json (see Journals and Their Files) and applied to the canvas here, in place, as the call runs, before anything later in the script, so what the script does with the canvas afterward (translate_by, add, page.add) goes on top of it. Strokes added to the canvas after the call aren't edited. An edit draws nothing from the random generator, so the rest of the entry draws as it would without it; without an edit, the call changes nothing. Returns the canvas.

A canvas keeps track of the symbolics it holds (see Symbol Sets): a symbolic holds itself, and a canvas those added to it, alone, in arrays or on other canvases, in the order they were added. Each has an id, made from the call that drew it (which call, where, and its settings, not its symbols), so it's the same every run and an edit stays its own whatever else the script draws before or after it; those of a canvas drawn by calls alike in all that (the same plate added twice) are numbered among themselves, ID, ID.2 and on. The editor lists them for a committed canvas (click one on the page to pick it) and offers each one's symbols and set; the edit's symbolics key draws those it changes again, before anything else is applied, each where it was: what's been done to it since it was drawn (moves, size_to, earlier edits), on its own or with a canvas it was added to, is done again. An edit for a symbolic the canvas doesn't hold is left out, with a warning; the editor drops it.

Gradients laid across the page (from and to, center and radius) and image paint turn, scale and move with an edit's strokes, as the brush's texture does; the corners' pinning leaves them where they are. A hidden canvas's strokes still count toward its bounds() and anything laid out round it, but aren't drawn. In the editor, a canvas the script stops committing loses its edit: the next run without it takes it out of the file.

| argument | what it does | takes |
|---|---|---|
| `name` | Which canvas it is to the editor, and to the edits file. | a string of letters, digits, underscores, hyphens and dots, not starting with a dot, committed once a run. |

```rhai render=canvas_commit_to_editor
fn sign(pen) {
	new_canvas()
		.add(new_rectangle(vec2(70, 50), 100, 60), pen)
		.add(new_line(vec2(70, 80), vec2(70, 130)), pen)
}
// Red: as drawn. Placed by hand in the editor, the edit applies here;
// translate_by goes on top of it.
page.add(sign(RED_PEN));
page.add(sign(PEN).commit_to_editor("sign").translate_by(vec2(140, 0)));
```

![canvas_commit_to_editor](images/canvas_commit_to_editor.svg)

## Vectors and Angles

Vecs are points and directions: vec2s on the page, and vec3s and vec4s for points of more coordinates, such as distribute_points gives with extra coordinates. They're values: methods give new vecs and leave the one they're called on as it was. Where an entry says a vec, it means a vec2.

### `vec2(x, y)`

A vec2, a point or direction on the page.

| argument | what it does | takes |
|---|---|---|
| `x` | How far across, growing to the right. | a finite number; infinity and NaN (from a division by zero, say) are refused. |
| `y` | How far down, growing down the page. | a finite number. |

### `v.x = number, v.y = number`

Its coordinates.

| argument | what it does | takes |
|---|---|---|
| `number` | The coordinate. | a finite number. |

### `a + b, a - b, -a`

Sums, differences and negation.

| argument | what it does | takes |
|---|---|---|
| `a`, `b` | The vecs. | vecs. |

### `v * number, number * v, v / number`

Scaled by a number.

| argument | what it does | takes |
|---|---|---|
| `v` | The vec. | a vec. |
| `number` | What it's multiplied, or divided, by. | a finite number, whole or decimal; not 0 to divide by. |

### `a * b, a / b`

Multiplied or divided coordinate by coordinate: vec2(2, 3) * vec2(4, 5) is vec2(8, 15), to stretch a shape's points across and down by different amounts.

| argument | what it does | takes |
|---|---|---|
| `a`, `b` | The vecs. | vec2s; b has no 0 coordinate to divide by. |

### `a == b, a != b`

Whether two vecs are the same.

| argument | what it does | takes |
|---|---|---|
| `a`, `b` | The vecs. | vecs. |

### `v.length()`

How long it is.

### `v.distance(other)`

How far it is from another vec.

| argument | what it does | takes |
|---|---|---|
| `other` | The other point. | a vec. |

### `v.dot(other)`

The dot product.

| argument | what it does | takes |
|---|---|---|
| `other` | The other vec. | a vec. |

### `v.angle()`

Its angle from the x axis, from -PI() to PI(); with y down, positive angles turn clockwise.

### `v.normalized()`

A vec of length 1, the same way. Fails for the zero vec.

### `v.rotated(angle)`

The vec turned about the origin.

| argument | what it does | takes |
|---|---|---|
| `angle` | How far to turn. Positive turns clockwise, y being down. | a number, in radians. |

### `v.to_string(), v.to_debug()`

The vec as text, (x, y), for print and debug.

### `vec3(x, y, z), vec3(v, z)`

A vec3: three coordinates.

| argument | what it does | takes |
|---|---|---|
| `x`, `y`, `z` | Its coordinates. | finite numbers. |
| `v` | Its x and y, from a vec2, with z after. | a vec2. |

### `vec4(x, y, z, w), vec4(v, w)`

A vec4: four coordinates.

| argument | what it does | takes |
|---|---|---|
| `x`, `y`, `z`, `w` | Its coordinates. | finite numbers. |
| `v` | Its x, y and z, from a vec3, with w after. | a vec3. |

### `v.x = number, v.y = number, v.z = number, v.w = number`

A vec3's or vec4's coordinates; only a vec4 has w.

| argument | what it does | takes |
|---|---|---|
| `number` | The coordinate. | a finite number. |

### `a + b, a - b, -a, v * number, number * v, v / number, a == b, a != b`

For vec3s and vec4s as for vec2s: sums, differences, scaling and comparison, between vecs of one size.

| argument | what it does | takes |
|---|---|---|
| `a`, `b` | The vecs. | two vec3s or two vec4s. |
| `number` | What it's multiplied, or divided, by. | a finite number; not 0 to divide by. |

### `v.length(), v.distance(other), v.dot(other), v.normalized()`

For vec3s and vec4s as for vec2s: how long, how far from another, the dot product, and length 1 the same way (failing for the zero vec).

| argument | what it does | takes |
|---|---|---|
| `other` | The other vec. | a vec of the same size. |

### `v.xy()`

A vec3's or vec4's first two coordinates, as a vec2: to draw it.

### `v.xyz()`

A vec4's first three coordinates, as a vec3.

### `a.cross(b)`

The cross product of two vec3s: at right angles to both, as long as the area they span.

| argument | what it does | takes |
|---|---|---|
| `b` | The other vec. | a vec3. |

### `degrees(d)`

An angle given in degrees, as the radians every angle is: degrees(180) is PI().

| argument | what it does | takes |
|---|---|---|
| `d` | The angle, in degrees. | a finite number. |

### `radians(r)`

An angle given in radians, as it is: for saying which unit a number is in.

| argument | what it does | takes |
|---|---|---|
| `r` | The angle, in radians. | a finite number. |

## Paths

A path is lines and curves, in one or more subpaths. Every path function changes the path and returns it, so statements, assignments and chains all work.

```rhai render=shapes
page.add(new_line(vec2(0, 0), vec2(80, 90)), PEN);
page.add(new_circle(vec2(150, 45), 40), PEN);
page.add(new_arc(vec2(250, 55), 45, 3.6, 5.8), RED_PEN);
page.add(new_ellipse(vec2(360, 45), 55, 28, #{ angle: 0.4 }), PEN);
page.add(new_polygon(vec2(480, 45), 42, 6), PEN);
page.add(new_polygon(vec2(580, 45), 42, 5, #{ step: 2 }), RED_PEN);
page.add(new_star(vec2(680, 45), 45, 18, 5), PEN);
```

![shapes](images/shapes.svg)

### `new_path()`

A new, empty path.

```rhai render=new_path
let p = new_path().move_to(vec2(0, 80))
	.quad_to(vec2(80, -40), vec2(160, 80))
	.cubic_to(vec2(200, 160), vec2(280, 0), vec2(320, 80));
page.add(p, PEN);
```

![new_path](images/new_path.svg)

### `path.move_to(point)`

Starts a new subpath.

| argument | what it does | takes |
|---|---|---|
| `point` | Where it starts. | a vec. |

### `path.line_to(point)`

A straight line from where the path is.

| argument | what it does | takes |
|---|---|---|
| `point` | Where the line ends. | a vec. |

### `path.quad_to(control, point)`

A quadratic curve from where the path is.

| argument | what it does | takes |
|---|---|---|
| `control` | The point the curve bends toward. | a vec. |
| `point` | Where it ends. | a vec. |

### `path.cubic_to(control1, control2, point)`

A cubic curve from where the path is.

| argument | what it does | takes |
|---|---|---|
| `control1` | The point the curve leaves toward. | a vec. |
| `control2` | The point it arrives from. | a vec. |
| `point` | Where it ends. | a vec. |

### `path.close()`

Closes the subpath back to its start.

### `path.append(other)`

Adds a copy of another path's subpaths, so several shapes are one path: to hatch a shape with holes, say. A path built up in a loop can append each new shape as it is: the copy's already made.

| argument | what it does | takes |
|---|---|---|
| `other` | The path whose subpaths are added. | a path, this one included. |

### `path.append(paths)`

Adds a copy of each of an array of paths' subpaths, in order: path.append([a, b, c]) for path.append(a).append(b).append(c).

| argument | what it does | takes |
|---|---|---|
| `paths` | The paths whose subpaths are added. | an array of paths, this one among them or not. |

### `new_line(start, end)`

A straight line between two points.

| argument | what it does | takes |
|---|---|---|
| `start` | Where it starts. | a vec. |
| `end` | Where it ends. | a vec. |

### `new_circle(center, radius)`

A circle.

| argument | what it does | takes |
|---|---|---|
| `center` | Its centre. | a vec. |
| `radius` | How far its edge is from the centre. | a number. |

### `new_rectangle(center, width, height)`

A rectangle about its centre, its sides square to the page.

| argument | what it does | takes |
|---|---|---|
| `center` | Its centre. | a vec. |
| `width` | Its size across. | a number. |
| `height` | Its size down. | a number. |

### `new_arc(center, radius, start_angle, end_angle)`

An arc of a circle, from one angle to another, either way round.

| argument | what it does | takes |
|---|---|---|
| `center` | The circle's centre. | a vec. |
| `radius` | The circle's radius. | a number. |
| `start_angle` | Where the arc starts, from the x axis; positive angles are clockwise, y being down. | a number, in radians. |
| `end_angle` | Where it ends: it runs from start_angle toward this. | a number, in radians. |

### `new_polyline(points), new_polyline(points, options)`

Straight lines through points, in order.

| argument | what it does | takes |
|---|---|---|
| `points` | The corners. | an array of vecs. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.closed` | false | Whether the last joins back to the first. | true or false. |

### `new_polygon(center, radius, sides), new_polygon(center, radius, sides, options)`

A regular polygon, its corners radius from the centre; or, with step, a star in one line.

| argument | what it does | takes |
|---|---|---|
| `center` | Its centre. | a vec. |
| `radius` | How far its corners are from the centre. | a number. |
| `sides` | How many corners. | a whole number from 3 to 10000. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.angle` | -PI() / 2, up the page | Where its first corner is, from the centre. | a number, in radians. |
| `options.step` | 1 | Each corner joined to the step-th on: 5 sides and step 2 is a five-pointed star in one line. Where step and sides share a factor, there's a closed outline for each cycle of corners. | a whole number from 1 to sides - 1. |

### `new_star(center, outer, inner, points), new_star(center, outer, inner, points, options)`

A star's outline: its points outer from the centre, the corners between them inner.

| argument | what it does | takes |
|---|---|---|
| `center` | Its centre. | a vec. |
| `outer` | How far its points reach. | a number. |
| `inner` | How far in the corners between them are. | a number. |
| `points` | How many points. | a whole number from 2 to 10000. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.angle` | -PI() / 2, up the page | Where its first point is, from the centre. | a number, in radians. |

### `new_ellipse(center, rx, ry), new_ellipse(center, rx, ry, options)`

An ellipse, as four curves.

| argument | what it does | takes |
|---|---|---|
| `center` | Its centre. | a vec. |
| `rx`, `ry` | Its radii across and down, before it's turned. | numbers. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.angle` | 0 | How far it's turned. | a number, in radians. |

### `new_wave(start, end), new_wave(start, end, options)`

A wavy line from start to end, each wave a curve rising to its left and falling to its right: up first, going left to right across the page.

| argument | what it does | takes |
|---|---|---|
| `start` | Where it starts. | a vec. |
| `end` | Where it ends. | a vec. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.amplitude` | a twentieth of its length | How far it rises and falls; negative falls first. | a number. |
| `options.waves` | 3 | How many waves. | a whole number from 1 to 10000. |

```rhai render=new_wave
page.add(new_wave(vec2(0, 30), vec2(360, 30), #{ amplitude: 25, waves: 3 }), PEN);
```

![new_wave](images/new_wave.svg)

### `new_curve(points), new_curve(points, options)`

A smooth curve through the points, in order, each span a cubic (uniform Catmull-Rom: the curve shapes::curve samples).

| argument | what it does | takes |
|---|---|---|
| `points` | What it goes through. | an array of vec2s. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.closed` | false | Whether it comes round back to the first point, smooth there too. | true or false. |

### `new_tube(spine, widths), new_tube(spine, widths, options)`

A closed band along a spine, as wide at each place as widths says: a limb, a stem, a ribbon's edge, to fill or hatch.

| argument | what it does | takes |
|---|---|---|
| `spine` | What it runs along: the curve through an array of points (as new_curve draws it), or a path. | an array of vec2s, or a path of one subpath. |
| `widths` | How wide it is: all along; at each of the spine's points, eased between them; or by how far along it is. | a number of at least 0; an array of them, one for each point of the spine (each point of a path's lines and curves); or a function \|t\| of how far along, from 0 at the start to 1 at the end, giving one. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.caps` | flat | How its ends are closed. | flat or round. |

```rhai render=new_tube
let spine = [vec2(10, 80), vec2(80, 20), vec2(160, 70), vec2(240, 20)];
page.add(new_curve(spine), RED_PEN);
page.add(new_tube(spine, |t| 4.0 + 26.0 * (t * PI()).sin(), #{ caps: "round" }), PEN);
page.add(new_tube(new_line(vec2(270, 10), vec2(270, 90)), [4, 20]), PEN);
```

![new_tube](images/new_tube.svg)

### `path.area()`

How much the path encloses: each subpath's area, closed back to its start, taken away where it's inside an odd number of the others, as a hole is. 0 for open lines.

### `path.bounds()`

What the path's lines cover: #{ min, max, center, width, height }. Fails for an empty path.

### `path.contains(point), path.contains(point, options)`

Whether the point is inside the path, read as a shape: every subpath closed, as for hatching.

| argument | what it does | takes |
|---|---|---|
| `point` | Where to look. | a vec. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.fill_rule` | holes | Which parts of overlapping subpaths are inside. | holes, evenodd or nonzero, as for hatch. |

### `path.distance_to(point)`

How far the point is from the path's line, the nearest of it: 0 on it, and from inside a closed shape as from outside. Its curves are measured as the short straight pieces they're drawn by, so to within a few hundredths. Fails for an empty path.

| argument | what it does | takes |
|---|---|---|
| `point` | Where to measure from. | a vec. |

```rhai render=path_contains
let moon = new_circle(vec2(150, 80), 60).subtract(new_circle(vec2(185, 60), 50));
page.add(moon, PEN);
for p in distribute_points("grid", 300, new_rectangle(vec2(150, 80), 290, 150)) {
	if moon.contains(p) {
		page.add(new_circle(p, 2), RED_PEN);
	} else if moon.distance_to(p) < 12.0 {
		page.add(new_circle(p, 1), PEN);
	}
}
```

![path_contains](images/path_contains.svg)

### `path.translate_by(offset)`

Moves the path.

| argument | what it does | takes |
|---|---|---|
| `offset` | How far to move, across and down. | a vec. |

### `path.scale_by(factor)`

Scales the path about the origin, across and down separately.

| argument | what it does | takes |
|---|---|---|
| `factor` | How many times bigger, across and down: below 1 shrinks, and negative flips through the origin. vec2(s, s) scales both ways alike. | a vec. |

### `path.rotate_around(point, angle)`

Turns the path about a point.

| argument | what it does | takes |
|---|---|---|
| `point` | The centre of the turn. | a vec. |
| `angle` | How far to turn. Positive turns clockwise, y being down. | a number, in radians. |

### `path.translated(offset), path.rotated(point, angle), path.scaled(factor)`

A copy of the path moved as translate_by, rotate_around and scale_by move it in place; the path itself is unchanged, so one shape can be set down in several places without copy().

| argument | what it does | takes |
|---|---|---|
| `offset` | How far to move, across and down. | a vec. |
| `point`, `angle` | The centre of the turn, and how far: positive turns clockwise. | a vec, and a number in radians. |
| `factor` | How many times bigger, across and down, about the origin. | a vec. |

### `path.copy()`

An independent copy of the path.

### `path.hatch(spacing), path.hatch(spacing, options)`

Shading for the inside of a closed path, as a new path (the path itself is unchanged), each line a stroke of its own. Every subpath is taken as a closed shape, and shapes inside or across others cut holes in them.

| argument | what it does | takes |
|---|---|---|
| `spacing` | How far apart the lines are; with a function, as far apart as it says at each place: lines start in the gaps where it shrinks, and end as they crowd where it grows, as an engraver's do. | a positive number, or a function \|p\| giving one for the vec p. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.angle` | PI() / 4 | Which way the lines run; with a function, whichever way it says at each place, so they curve to follow it, evenly spaced. | a number in radians, a function \|p\| giving one, or an array of either for a layer each (cross-hatching). |
| `options.roughness` | 0 | How far each line's ends are jittered, at most. | a number of at least 0. |
| `options.bow` | 0 | How far each line bends from straight, at most. | a number of at least 0. |
| `options.inset` | 0 | How far inside the outline lines stop. | a number of at least 0. |
| `options.fill_rule` | holes | Which parts of overlapping shapes are inside. | holes (shapes inside or across others cut holes in them), evenodd (which also leaves out where a single subpath crosses itself) or nonzero (overlapping shapes merge, as SVG fills do). |
| `options.grid` | false | Lines on a lattice, each a whole number of spacings from a point, rather than centred on the shape: shapes side by side, hatched apart at one spacing and angle, line up as if hatched as one. Straight lines only. | true (the lattice through the page's corner, vec2(0, 0)), false, or a vec2 the lattice runs through. |
| `options.holes` | none | Shapes left bare: the hatching cut where it crosses them, as erase_inside cuts it with fill_rule nonzero, so every shape is bare, where they overlap too. | a path. |

```rhai render=hatch
let disc = new_circle(vec2(50, 50), 45);
page.add(disc, PEN);
page.add(disc.hatch(6.0, #{ angle: 0.8 }), RED_PEN);
```

![hatch](images/hatch.svg)

```rhai render=hatch_field
let disc = new_circle(vec2(60, 50), 45);
page.add(disc, PEN);
page.add(disc.hatch(|p| 2.5 + (p.x - 15.0) * 0.12, #{ angle: |p| (p - vec2(60, 50)).angle() + PI() / 2.0 }), RED_PEN);
```

![hatch_field](images/hatch_field.svg)

```rhai render=hatch_grid
let left = new_rectangle(vec2(40, 50), 70, 80);
let right = new_circle(vec2(110, 50), 38);
page.add(left.hatch(5.0, #{ grid: true, holes: new_circle(vec2(40, 50), 15) }), PEN);
page.add(right.hatch(5.0, #{ grid: true }), RED_PEN);
```

![hatch_grid](images/hatch_grid.svg)

### `path.tone(t, style), path.tone(t, style, options)`

The inside of a closed path drawn in a tone, from 0 (bare) to 1 (black), as an engraver lays one, as a canvas; the path itself is unchanged. The tone is one, or a function's, which can change from place to place (a glow, a gloom, light falling off): it's read every two gaps and taken in levels steps, each drawn as its tone is, lines running on from one into the next.

The engraver's ramp (kind engrave): lines four gaps apart, then two, then one, as the tone darkens, the pen widening with it (as wide as covers the tone, as far as the style's brush_size); a second layer crossing in at cross and a third at cross2, each widening and closing up as the first did; and black, every line of the first layer wide enough to close up, from solid. Lines lie on a lattice through the page's corner, so regions toned apart, side by side, meet as if toned as one.

| argument | what it does | takes |
|---|---|---|
| `t` | How dark: 0 is bare, 1 black. | a number from 0 to 1, or a function \|p\| giving one for the vec p (outside 0 to 1, taken as the nearer). |
| `style` | The pen; its brush_size is the widest a line gets (but black). | a style, or a map of style settings over default_style(). |

| option | default | what it does | takes |
|---|---|---|---|
| `options.kind` | engrave | How it's toned. | engrave (above), hatch (one layer, lines four, two then one gap apart, widening on to black), stipple (dots half a gap apart, as many as the tone, as wide as half that or the pen), contour (rings following the outline inward a gap apart, every fourth, second then each as the tone darkens, widening) or mezzotint (short strokes every way, a third of a gap apart, as many as the tone). |
| `options.gap` | 3 | The closest lines' spacing. | a positive number. |
| `options.angle` | PI() / 4, then 3 * PI() / 4 and 0 for the engraver's second and third layers | Which way the lines run. | a number in radians, or an array of them, one a layer (repeated if there are fewer). |
| `options.levels` | 16 | How many tones it's taken in, 0 and 1 among them. | a whole number of at least 2. |
| `options.cross`, `options.cross2`, `options.solid` | 0.47, 0.72, 0.92 | The tones the engraver's second and third layers cross in at, and black from. | numbers rising from above 0.04 to at most 1. |
| `options.grid` | true | The lattice lines lie on, as hatch takes it; false centres them on the shape. Dots and short strokes lie on it too. | true, false or a vec2. |
| `options.holes` | none | Shapes left bare, every one, where they overlap too (nonzero). | a path. |
| `options.roughness`, `options.bow`, `options.inset`, `options.fill_rule` | 0, 0, 0, holes | As hatch takes them. | as hatch takes them. |

```rhai render=tone
let i = 0;
for kind in ["engrave", "hatch", "stipple", "contour", "mezzotint"] {
	for k in 0..5 {
		page.add(new_rectangle(vec2(20 + k * 42, 20 + i * 42), 38, 38).tone(k / 4.0, PEN, #{ kind: kind, gap: 3.0 }));
	}
	i += 1;
}
```

![tone](images/tone.svg)

```rhai render=tone_field
let disc = new_circle(vec2(60, 60), 55);
page.add(disc.tone(|p| min(1.0, (p - vec2(40, 40)).length() / 80.0), PEN, #{ gap: 3.0 }));
page.add(new_rectangle(vec2(150, 60), 50, 110).tone(0.35, RED_PEN, #{ gap: 3.0, holes: new_circle(vec2(150, 60), 15) }));
```

![tone_field](images/tone_field.svg)

### `path.flood(style), path.flood(style, options)`

The inside of a closed path laid flat in a colour, as a printer's solid or a colourist's wash rather than built up from lines, as a canvas; the path itself is unchanged. Its colour is the style's: a colour, a gradient (across the page; one down each path, or along it, runs down the shape) or image paint, each point the picture's colour there, jittered by its color_jitter. Its brush and hand go unused: the shape is laid as it is, not gone over. Open subpaths are closed.

In Darkly renders it's laid over what's drawn before it and under what's drawn after, so a line drawn after it lies on it; a brush that moves ink (Smudge, Blur) doesn't reach into it. In SVG it's a filled path, crisp and ungrained. On parchment it keeps its colour, where pens' light inks are drawn dark. Kept bare of a shape (canvas.keep_bare, or a covers that lies over it), it has the shape cut out of it, grown by the reach given, if any: a flood has no pen's reach.

| argument | what it does | takes |
|---|---|---|
| `style` | Its colour. | a style, or a map of style settings over default_style(): #{ color: RED }. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.fill_rule` | holes | Which parts of overlapping subpaths are inside. | holes, evenodd or nonzero, as for hatch. |
| `options.holes` | none | Shapes left bare, every one, where they overlap too (nonzero). | a path. |
| `options.inset` | 0 | How far inside the path the colour stops, all round, so a line drawn over it covers its edge. | a number of at least 0. |
| `options.offset` | vec2(0, 0) | How far it's shifted from the path, as colour printed or laid out of register is. | a vec2. |
| `options.soft` | 0 | How wide its edge fades over, from all colour to none, centred on the path; 0 is crisp. Darkly renders only. | a number of at least 0. |
| `options.ragged` | 0 | How far its edge wanders in and out of the path, in bumps a few times that across. Darkly renders only. | a number of at least 0. |
| `options.grain` | 0 | How much of the paper shows through it, its pits first, as specks, then more, as worn print or a dry brush leaves it. Darkly renders only. | a number from 0 to 1. |
| `options.texture` | flat | What it's laid as. leaf: metal leaf in its colour (gold, silver or copper, as the colour is), crumpled into facets large and small that catch the light their own ways under a broad sheen, its edge burnished darker. wash: a watercolour wash, pooled darker along its edge where it dried, laid heavier here and lighter there, mottled, blooming paler in patches edged where the water stopped, settled in the paper's pits, its colour drifting a little warmer and cooler; its colour's alpha is how strong it is, the pooling stronger. Darkly renders only: SVGs have it flat. Each flood's texture is its own. | flat, leaf or wash. |
| `options.wear` | 0 | How worn leaf is: cracks along its folds, showing what it's laid on, and flakes lost, most at its edge. Only leaf wears. | a number from 0 to 1. |

```rhai render=flood
let ring = new_circle(vec2(60, 60), 50).append(new_circle(vec2(60, 60), 25));
page.add(ring.flood(#{ color: INK }));
let star = new_star(vec2(180, 60), 55, 24, 7);
page.add(star.flood(#{ color: "rgba(155, 35, 24, 0.75)" }, #{ inset: 3, offset: vec2(4, 3) }));
page.add(star, PEN);
let disc = new_circle(vec2(300, 60), 52);
page.add(disc.flood(#{ color: new_gradient([RED, INK], #{ center: vec2(285, 45), radius: 70 }) }, #{ holes: new_star(vec2(300, 60), 26, 11, 7) }));
```

![flood](images/flood.svg)

```rhai
// A gold roundel under its ring, and a wash of violet.
let roundel = new_circle(vec2(200, 200), 120);
page.add(roundel.flood(#{ color: "#d4a640" }, #{ texture: "leaf", wear: 0.2 }));
page.add(roundel, PEN);
page.add(new_polygon(vec2(500, 200), 120, 6).flood(#{ color: "rgba(110, 80, 190, 0.45)" }, #{ texture: "wash", ragged: 0.8 }));
```

### `path.erase_inside(shape), path.erase_inside(shape, options)`

Cuts away the parts of the path a closed shape covers, as lines behind a figure are, in place; gives the same path. Lines and curves are cut where they cross the shape's outline and stay lines and curves; pieces that run on stay one stroke, and a closed subpath the shape doesn't touch stays closed.

| argument | what it does | takes |
|---|---|---|
| `shape` | What covers the path. Every subpath is taken as a closed shape, as for hatching. | a path, all its points finite. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.fill_rule` | holes | Which parts of overlapping shapes are inside. | holes, evenodd or nonzero, as for hatch. |

```rhai render=erase_inside
let lines = new_path();
for i in 0..8 {
	lines.append(new_line(vec2(0, i * 14), vec2(300, i * 14)));
}
let disc = new_circle(vec2(150, 50), 42);
page.add(lines.erase_inside(disc), PEN);
page.add(disc, RED_PEN);
```

![erase_inside](images/erase_inside.svg)

### `path.erase_outside(shape), path.erase_outside(shape, options)`

Cuts away the parts of the path outside a closed shape, keeping what it covers, in place; gives the same path. Cut as erase_inside cuts.

| argument | what it does | takes |
|---|---|---|
| `shape` | What to keep the path inside. Every subpath is taken as a closed shape, as for hatching. | a path, all its points finite. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.fill_rule` | holes | Which parts of overlapping shapes are inside. | holes, evenodd or nonzero, as for hatch. |

### `path.union(other), path.union(other, options), path.intersect(other), path.intersect(other, options), path.subtract(other), path.subtract(other, options)`

The shape the path encloses joined with another's, cut down to where they overlap, or with the other's taken away, in place: the path becomes the outline of what's left, as closed subpaths. Gives the path. Both are taken as closed shapes, every subpath closed, as for hatching.

| argument | what it does | takes |
|---|---|---|
| `other` | The other shape. | a path, all its points finite (this one included). |

| option | default | what it does | takes |
|---|---|---|---|
| `options.fill_rule` | holes | Which parts of each shape's overlapping subpaths are inside it. | holes, evenodd or nonzero, as for hatch. |

```rhai render=booleans
let a = || new_circle(vec2(40, 50), 36);
let b = || new_circle(vec2(80, 50), 36);
page.add(a().union(b()), PEN);
page.add(a().intersect(b()).translate_by(vec2(120, 0)), RED_PEN);
page.add(a().subtract(b()).translate_by(vec2(220, 0)), PEN);
```

![booleans](images/booleans.svg)

### `path.offset(distance), path.offset(distance, options)`

The shape the path encloses grown outward by distance, or shrunk with a negative one, in place, as an outline of closed subpaths; an open path is taken as a line, and becomes the band distance either side of it. Gives the path.

| argument | what it does | takes |
|---|---|---|
| `distance` | How far out (or, below 0, in). | a number. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.join` | round | How corners are turned. | round, miter or bevel. |
| `options.caps` | round | How an open path's ends are closed. | round, flat or square. |
| `options.fill_rule` | holes | Which parts of overlapping subpaths are inside. | holes, evenodd or nonzero, as for hatch. |

```rhai render=offset
let star = new_star(vec2(50, 50), 44, 18, 5);
page.add(star, RED_PEN);
page.add(star.copy().offset(8.0, #{ join: "miter" }), PEN);
page.add(new_wave(vec2(130, 50), vec2(290, 50)).offset(6.0, #{ caps: "flat" }), PEN);
```

![offset](images/offset.svg)

### `path.points_along(count), path.points_along(count, options)`

count points evenly spaced along a path of one subpath, by length, each #{ position, angle }: where it is, and which way the path runs there (the angle a glyph turned to the path has). On a path that comes back to its start, as circles do, they go once round without doubling up at the start; on an open one the first and last are at its ends.

| argument | what it does | takes |
|---|---|---|
| `count` | How many points. | a whole number from 0 to 1000000. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.start` | 0 | Where the first is, as a fraction of the length: 0.75 is the top of a circle, which starts at its right and runs clockwise. | a number from 0 to 1. |

```rhai render=points_along
let ring = new_circle(vec2(60, 60), 50);
page.add(ring, PEN);
for at in ring.points_along(12) {
	page.add(new_line(at.position, at.position + vec2(14, 0).rotated(at.angle - PI() / 2.0)), RED_PEN);
}
```

![points_along](images/points_along.svg)

### `path.length()`

How long the path's lines and curves are, all its subpaths together, a closed one's closing line included; moves draw nothing, so add nothing.

### `path.point_at(distance)`

Where the path is distance along it, as #{ position, angle }: the point, and which way the path runs there. Distance runs over each subpath in turn, closing lines included, and is held to the path's ends.

| argument | what it does | takes |
|---|---|---|
| `distance` | How far along. | a number; below 0 is the start and past the length the end. |

### `path.facing(direction), path.facing(direction, options)`

The parts of the path's outline that face a way, as a new path: where the outline's outward side (away from what it encloses; an open subpath's as if closed back to its start) points within spread of direction, each part kept a subpath of lines. A shape's lit edge, say, to draw heavier, or its shadow side to hatch.

| argument | what it does | takes |
|---|---|---|
| `direction` | Which way. | a vec of some length. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.spread` | PI() / 2 | How far from direction the outline may face and still be kept, either way. | a number from 0 to PI(). |

```rhai render=facing
let rock = new_curve([vec2(20, 90), vec2(40, 30), vec2(110, 12), vec2(170, 50), vec2(180, 90)], #{ closed: true });
page.add(rock, PEN);
page.add(rock.facing(vec2(-1, -1), #{ spread: 0.9 }), new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 5.0 }), new_handwriting_style()));
```

![facing](images/facing.svg)

### `path.points`

Read only: the points its lines and curves end at, in order, each a vec2: the points it goes through, not its curves' control points.

### `path.warp(f), path.warp(f, options)`

Bends the path point by point, in place: its lines cut to at most step long, and each point put where f says. Gives the path.

| argument | what it does | takes |
|---|---|---|
| `f` | Where each point goes. | a function \|p\| giving a vec for the vec p. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.step` | 4 | How long the lines are cut to, at most, before they're bent. | a number above 0. |

```rhai render=warp
let grid = new_path();
for i in 0..=6 {
	grid.append(new_line(vec2(10, 10 + i * 13), vec2(160, 10 + i * 13)));
	grid.append(new_line(vec2(10 + i * 25, 10), vec2(10 + i * 25, 88)));
}
page.add(grid.copy(), RED_PEN);
page.add(grid.warp(|p| vec2(p.x + 170.0, p.y + 8.0 * (p.x * 0.05).sin())), PEN);
```

![warp](images/warp.svg)

### `path.band(art), path.band(art, options)`

Art repeated along the path and bent to it, as a printer's border runs: each subpath on its own, with as many whole repeats as fit it best, each stretched along a little to fill it exactly, and bent to every turn, the art's top on the path's left (outward round a path that runs clockwise, as circles and rectangles do). A closed subpath, or one that comes back to its start as circles do, is gone round once, the last repeat meeting the first. Corners are mitred: a band round a sharp corner crowds there, so frame a rectangle with art::frame. The path is unchanged. Gives a path for a path, and parts for a glyph or a map of paths, named as the art's are, for canvas.add(parts, styles): a part named fill or fill_... is a shape, each repeat's inside by the holes rule and all of them one shape, which canvas.add lays flat; the rest are lines.

| argument | what it does | takes |
|---|---|---|
| `art` | What's repeated. It's fitted by its bounds: their height is the band's breadth, their top its outer edge. | a path; a glyph (its parts as placed, or one part, glyph, for a glyph without parts), as glyphset("ornaments").glyph("bead"); or a map of paths, as art::star gives. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.breadth` | the art's own height | How broad the band is, across the path. | a number above 0. |
| `options.count` | as many as fit best | How many repeats along each subpath. | a whole number from 0 to 100000. |
| `options.gap` | 0 | Room left between repeats. | a number of at least 0. |
| `options.offset` | 0 | How far the band's middle is to the left of the path, or to its right if negative. | a number. |
| `options.flip` | false | The art's top on the path's right, mirrored. | true or false. |

```rhai render=band
let o = glyphset("ornaments");
page.add(new_circle(vec2(70, 70), 58).band(o.glyph("bead"), #{ breadth: 10, gap: 2 }), #{ fill: PEN, lines: PEN });
page.add(new_circle(vec2(70, 70), 40).band(o.glyph("rosette"), #{ breadth: 16 }), #{ fill: RED_PEN, lines: PEN });
page.add(new_wave(vec2(160, 70), vec2(430, 70), #{ amplitude: 18 }).band(o.glyph("leaf_band"), #{ breadth: 36 }), #{ fill: RED_PEN, lines: PEN });
page.add(new_line(vec2(460, 70), vec2(600, 70)).band(new_circle(vec2(0, 0), 1), #{ breadth: 14, gap: 6 }), PEN);
```

![band](images/band.svg)

### `path.dashed(dash, gap), path.dashed(dash, gap, options)`

The path in dashes, as a new path: each subpath from its start (a closed one round to its start again), dash long and gap apart, following its curves. A border on a map, a doubtful line of descent.

| argument | what it does | takes |
|---|---|---|
| `dash` | How long each dash is. | a number above 0. |
| `gap` | How far apart the dashes are. | a number of at least 0. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.fit` | false | Each subpath's dashes and gaps stretched alike so it starts and ends with a whole dash. | true or false. |

```rhai render=dashed
page.add(new_wave(vec2(10, 30), vec2(300, 30)).dashed(12, 6), PEN);
page.add(new_circle(vec2(370, 40), 34).dashed(14, 8, #{ fit: true }), RED_PEN);
```

![dashed](images/dashed.svg)

### `path.faces(), path.faces(options)`

The faces the path's lines part the page into, as an array of paths: every region its lines close all round, each a path of its outline (and the outlines of what's inside it, as holes), to fill or flood one by one: a star's facets, a rose window's panes, a yantra's triangles. Lines that end inside a region, or run out past the drawing, part nothing; curves are followed to within a tenth of a unit, and a circle counts once round. They come outward from the middle of the drawing's box, those about as far out (a ring of them) clockwise from the top, so every other face of a ring is every other petal.

| option | default | what it does | takes |
|---|---|---|---|
| `options.min_area` | 1 | Faces smaller than this are left out: slivers where lines nearly meet. | a number of at least 0. |

```rhai render=faces
let star = new_polygon(vec2(100, 100), 92, 8, #{ step: 3 });
for (face, k) in star.faces() {
	if k % 2 == 1 { page.add(face.flood(RED_PEN)); }
}
page.add(star, PEN);
let rose = new_circle(vec2(300, 55), 45).radial(vec2(300, 100), 6);
rose.append(new_circle(vec2(300, 100), 90));
for (face, k) in rose.faces() {
	if k % 2 == 0 { page.add(face.flood(RED_PEN)); }
}
page.add(rose, PEN);
```

![faces](images/faces.svg)

### `path.radial(center, count), path.radial(center, count, options), canvas.radial(center, count), canvas.radial(center, count, options)`

count copies of a path or a canvas round center, each turned a count-th of the way round from the one before, the first where the art is: petals round a rose, marks round a ring, a figure facing out all round. As one new path or canvas; the art is left as it was. A canvas's copies are drawn as it would be, each on a stream split off its own.

| argument | what it does | takes |
|---|---|---|
| `center` | What they go round. | a vec. |
| `count` | How many copies, the art in its place the first. | a whole number from 1 to 10000. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.phase` | 0 | How much further every copy is turned, the first too. | a number, in radians. |
| `options.flip` | false | Every other copy mirrored across the line from the centre through the middle of its box, so a motif that leans leans each way in turn. | true or false. |
| `options.upright` | false | Copies moved round without turning: each keeps the art's way up. | true or false. |
| `options.alternate` | none | Other art for every other copy, the second, the fourth and so on, set round as the art is: a path's for a path, a canvas for a canvas. | a path, or a canvas. |

```rhai render=radial
let comma = new_curve([vec2(100, 15), vec2(125, 40), vec2(112, 66), vec2(90, 60)]);
page.add(comma.radial(vec2(100, 110), 10, #{ flip: true }), PEN);
let tick = new_canvas().add(new_line(vec2(300, 20), vec2(300, 48)), PEN);
let dot = new_canvas().add(new_circle(vec2(300, 34), 6), RED_PEN);
page.add(tick.radial(vec2(300, 110), 16, #{ alternate: dot }));
let letter = new_canvas().add(PLAIN.glyph("R", #{ position: vec2(500, 32), scale: 34 }), PEN);
page.add(letter.radial(vec2(500, 110), 8, #{ upright: true }));
```

![radial](images/radial.svg)

### `path.subpaths()`

Each subpath, from one move to the next, as a path of its own, in order: to give each piece of art its own style, say. Moves that draw nothing are left out.

### `path.is_empty`

Read only: whether the path has nothing in it, as a new moon's lit side.

### `path.to_string(), path.to_debug()`

The path's commands as text, for print and debug.

## Styles

A style is what strokes are drawn in: a brush style, the ink (a colour, a Darkly brush, how wide its marks are and how it presses), and a handwriting style, the hand (how it goes over its strokes, and sets glyphs and lines). A style's settings are its two parts', read and set on the style as one: style.color, style.passes. Styles and their parts are values: changing one changes that copy only. Every jitter is in canvas units (rotations in radians, scales a fraction), drawn from the journal's generator as strokes are added to a canvas.

### `new_style(brush_style, handwriting_style)`

A style: the ink and the hand. Its properties are both parts', below.

| argument | what it does | takes |
|---|---|---|
| `brush_style` | The ink; the style keeps a copy. | a brush style, from new_brush_style. |
| `handwriting_style` | The hand; the style keeps a copy. | a handwriting style, from new_handwriting_style. |

### `default_style()`

The plainest style: black, in an Ink Pen 1.2 wide pressing from 0.3 to 0.7, by a steady hand. Text calls, roles and borders given a map of style settings take them over this.

### `brush_names()`

The name of every brush, sorted: the library's (see The Library) and the journal's own, brushes/NAME.yaml (see Brush files), a journal's standing in for the library's of the same name.

### `new_brush_style(color, brush), new_brush_style(color, brush, options)`

A brush style. It starts as its brush's file says (its defaults: see Brush files), then options set its properties (below) as setting them does; a setting neither gives has the default here. Pressure runs from min_pressure to max_pressure along each stroke, as its pressure_profile says. In SVG output (--svg) a stroke is brush_size \* max_pressure wide, drawn as its brush's look says (see Brush files: solid, unless its file tags it).

| argument | what it does | takes |
|---|---|---|
| `color` | The ink. | a CSS colour, a gradient or image paint. |
| `brush` | Which brush draws, by its name: the journal's or the library's. | one of brush_names(). |

| option | default | what it does | takes |
|---|---|---|---|
| `options.brush_size` | the brush's, or 1.2 | As brush_style.brush_size: how wide its marks are, in canvas units. | as brush_style.brush_size. |
| `options.min_pressure` | 0.3 | As brush_style.min_pressure. | as brush_style.min_pressure. |
| `options.max_pressure` | 0.7 | As brush_style.max_pressure. | as brush_style.max_pressure. |
| `options.pressure_profile` | ramp | As brush_style.pressure_profile. | as brush_style.pressure_profile. |
| `options.pressure_wander` | 0 | As brush_style.pressure_wander. | as brush_style.pressure_wander. |
| `options.pressure_wander_length` | 12 | As brush_style.pressure_wander_length. | as brush_style.pressure_wander_length. |
| `options.pool` | 0 | As brush_style.pool. | as brush_style.pool. |
| `options.pool_depth` | 0.3 | As brush_style.pool_depth. | as brush_style.pool_depth. |
| `options.color_jitter` | 0 | As brush_style.color_jitter. | as brush_style.color_jitter. |
| `options.ink_load` | 0 | As brush_style.ink_load. | as brush_style.ink_load. |
| `options.redip_every` | 40 | As brush_style.redip_every. | as brush_style.redip_every. |
| `options.redip_by` | glyphs | As brush_style.redip_by. | as brush_style.redip_by. |
| `options.inputs` | #{} | As brush_style.inputs. | as brush_style.inputs. |

### `brush_style.color = color`

The ink.

| argument | what it does | takes |
|---|---|---|
| `color` | The ink. | a CSS colour, a gradient or image paint. |

### `brush_style.brush = name`

The brush, by its name: reading it gives the name.

| argument | what it does | takes |
|---|---|---|
| `name` | Which brush draws: the journal's or the library's. | one of brush_names(). |

### `brush_style.inputs = map`

Inputs of the brush's nodes, set as its file would set them: to turn Hatcher's needle, say, or move a noise's seed, without a file of its own. Reading it gives the map. A new brush keeps the inputs, so it must have the same nodes: set inputs to #{} first to change to one that hasn't.

| argument | what it does | takes |
|---|---|---|
| `map` | Each input, NODE.PORT (the node as the brush's file names it, and an input of it that isn't wired from another node), to its value. | a map of those to numbers: a whole number for a choice, 0 or 1 (or true or false) for a toggle. |

```rhai
let hatch = new_brush_style(INK, "Hatcher", #{ brush_size: 10, inputs: #{ "needle.rotation": 0.4 } });
```

### `brush_style.brush_size = number`

How wide its marks are.

| argument | what it does | takes |
|---|---|---|
| `number` | The width, in canvas units. | a positive number. |

### `brush_style.min_pressure = number, brush_style.max_pressure = number`

The least and most pressure along a stroke: heavier marks the harder it presses, how much depending on the brush.

| argument | what it does | takes |
|---|---|---|
| `number` | The pressure. | a number from 0 to 1, min_pressure at most max_pressure (checked once a constructor's options are all set). |

### `brush_style.pressure_profile = name`

How pressure runs along each stroke.

| argument | what it does | takes |
|---|---|---|
| `name` | The profile. | ramp (min to max, the default), taper (min to max at the middle and back), constant (max all along) or pointed (by direction, as a pointed nib: max going down, min going up or across). |

```rhai render=pressure_profile
for (profile, i) in ["ramp", "constant", "pointed"] {
	let brush = new_brush_style(INK, "Ink Pen", #{ brush_size: 5, pressure_profile: profile });
	page.add(new_line(vec2(0, i * 40), vec2(260, i * 40)), new_style(brush, new_handwriting_style()));
	page.add(write_line(profile, vec2(290, i * 40), TEXT));
}
```

![pressure_profile](images/pressure_profile.svg)

### `brush_style.pressure_wander = number`

Pressure wanders along a stroke, so ramps and tapers look less mechanical.

| argument | what it does | takes |
|---|---|---|
| `number` | How far it wanders either way, as a fraction of the pressure. Default 0. | a number from 0 up to, not including, 1. |

### `brush_style.pressure_wander_length = number`

How far apart the wandering pressure rises and falls.

| argument | what it does | takes |
|---|---|---|
| `number` | The distance, in canvas units. Default 12. | a positive number. |

### `brush_style.pool = number`

Ink pooling: strokes heavier at the very bottom of each path (each glyph, for text).

| argument | what it does | takes |
|---|---|---|
| `number` | How much heavier, as a fraction: 0.4 is 40% heavier. Default 0. | a number of at least 0. |

### `brush_style.pool_depth = number`

How far up the pooling rises.

| argument | what it does | takes |
|---|---|---|
| `number` | The height, as a fraction of the path's. Default 0.3. | a number above 0 and at most 1. |

### `brush_style.color_jitter = number`

Each stroke a little off its colour, each its own way: every subpath, so every pass of a stroke gone over, too. Colours move in OKLab, so steps look alike whatever the colour: lightness up to number either way, hue and chroma (OKLab's a and b) up to half that times the colour's lightness, so dark inks keep their hue, alpha kept. A gradient's colours move with its stroke, and image paint's with each stroke. Drawn from the journal's generator as strokes are added to a canvas.

| argument | what it does | takes |
|---|---|---|
| `number` | How far lightness moves, OKLab lightness running from 0 (black) to 1 (white): 0.05 is a slight variation. Default 0. | a number from 0 to 1. |

### `brush_style.ink_load = number`

A dip pen running dry: each stroke lighter and thinner than the last, its pressure and its colour's opacity falling off, slowly at first and faster as the dip runs out, until it's written redip_every since it was dipped, when it's this far down, and it's dipped again before its next word (a word it's in the middle of is finished dry). Strokes are counted in the order they're drawn on a canvas, every canvas starting freshly dipped, and each pen apart: strokes in another brush or colour have ink of their own. Nothing is drawn from the journal's generator.

| argument | what it does | takes |
|---|---|---|
| `number` | How far the ink falls off by the time the pen is dipped again, as a fraction: 0.4 is 40% lighter. Default 0, never running dry. | a number from 0 up to, not including, 1. |

### `brush_style.redip_every = number`

How much the pen writes between dips, as redip_by measures it.

| argument | what it does | takes |
|---|---|---|
| `number` | How many glyphs, or canvas units of stroke. Default 40. | a positive number. |

### `brush_style.redip_by = name`

What a dip is measured in: glyphs, each glyph written counting one (and a path that isn't text, one too), or the length of the strokes drawn, passes and all.

| argument | what it does | takes |
|---|---|---|
| `name` | Default glyphs. | glyphs or length. |

### `new_handwriting_style(), new_handwriting_style(options)`

A handwriting style: one clean pass, nothing astray, unless the options set its properties (below), as setting them does.

| option | default | what it does | takes |
|---|---|---|---|
| `options.passes` | 1 | As handwriting_style.passes. | as handwriting_style.passes. |
| `options.pass_end_jitter` | 0 | As handwriting_style.pass_end_jitter. | as handwriting_style.pass_end_jitter. |
| `options.stroke_point_jitter` | 0 | As handwriting_style.stroke_point_jitter. | as handwriting_style.stroke_point_jitter. |
| `options.stroke_warp` | 0 | As handwriting_style.stroke_warp. | as handwriting_style.stroke_warp. |
| `options.stroke_warp_length` | 20 | As handwriting_style.stroke_warp_length. | as handwriting_style.stroke_warp_length. |
| `options.glyph_position_jitter` | 0 | As handwriting_style.glyph_position_jitter. | as handwriting_style.glyph_position_jitter. |
| `options.glyph_rotation_jitter` | 0 | As handwriting_style.glyph_rotation_jitter. | as handwriting_style.glyph_rotation_jitter. |
| `options.glyph_scale_jitter` | 0 | As handwriting_style.glyph_scale_jitter. | as handwriting_style.glyph_scale_jitter. |
| `options.baseline_wander` | 0 | As handwriting_style.baseline_wander. | as handwriting_style.baseline_wander. |

```rhai render=handwriting
let steady = new_handwriting_style();
let shaky = new_handwriting_style(#{ passes: 3, pass_end_jitter: 3.0, stroke_warp: 3.0 });
page.add(new_circle(vec2(50, 50), 45), new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.6 }), steady));
page.add(new_circle(vec2(170, 50), 45), new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.6 }), shaky));
```

![handwriting](images/handwriting.svg)

### `handwriting_style.passes = number`

Draws each stroke this many times over, as a hand going over its writing.

| argument | what it does | takes |
|---|---|---|
| `number` | How many passes. Default 1. | a whole number from 1 to 64. |

### `handwriting_style.pass_end_jitter = number`

How far each pass's ends stray, each its own way, so a pass shifts, turns and stretches. With one pass it just roughens a hand.

| argument | what it does | takes |
|---|---|---|
| `number` | How far, in canvas units. Default 0. | a number of at least 0. |

### `handwriting_style.stroke_point_jitter = number`

How far every point of every pass strays, control points included, each its own way, so curves change shape rather than just shifting. On top of pass_end_jitter.

| argument | what it does | takes |
|---|---|---|
| `number` | How far, in canvas units. Default 0. | a number of at least 0. |

### `handwriting_style.stroke_warp = number`

A hand's slow tremor: every pass of every stroke bent by smooth noise along it, so lines waver and curves wobble rather than fuzz, each pass its own way. Long straight segments are cut into pieces to bend too. After pass_end_jitter, before stroke_point_jitter. Drawn from the journal's generator as strokes are added to a canvas.

| argument | what it does | takes |
|---|---|---|
| `number` | How far a point moves, at most, across and down, in canvas units. Default 0. | a number of at least 0. |

### `handwriting_style.stroke_warp_length = number`

How far along a stroke the tremor takes to turn.

| argument | what it does | takes |
|---|---|---|
| `number` | The distance, in canvas units: short shakes, long sways. Default 20. | a positive number. |

### `handwriting_style.glyph_position_jitter = number`

How far each glyph text calls place strays, at most, either way.

| argument | what it does | takes |
|---|---|---|
| `number` | How far, in canvas units. Default 0. | a number of at least 0, or [across, down]. |

### `handwriting_style.glyph_rotation_jitter = number`

How far each placed glyph turns, at most, either way.

| argument | what it does | takes |
|---|---|---|
| `number` | How far, in radians. Default 0. | a number of at least 0. |

### `handwriting_style.glyph_scale_jitter = number`

How much each placed glyph's size changes, at most, either way.

| argument | what it does | takes |
|---|---|---|
| `number` | How much, as a fraction. Default 0. | a number from 0 up to, not including, 1. |

### `handwriting_style.baseline_wander = number`

How far the lines write_line, write_block, text boxes and write_inside_path write along wander up and down from straight: smoothly, at random, starting where they're put and bending every few glyph scales. Glyphs follow them; in a text box, a glyph a line's wander takes past the shape's edge (further than the paragraph's overhang) goes on the next line.

| argument | what it does | takes |
|---|---|---|
| `number` | How far, at most, either way, in canvas units. Default 0. | a number of at least 0. |

### `style.SETTING = value`

Any brush style or handwriting style setting, read and set on the style: style.color, style.brush_size, style.passes, style.glyph_rotation_jitter and the rest, each taking what it takes above.

| argument | what it does | takes |
|---|---|---|
| `value` | The setting's value. | as its part takes it. |

### `style.changed(settings)`

A copy of the style with some settings changed, checked together as its constructor checks them; the style itself is unchanged. Brush, handwriting, type, paragraph and flex styles, and styles, all have it. (with is a reserved word in rhai.)

| argument | what it does | takes |
|---|---|---|
| `settings` | What to change. | a map of the properties its constructor's options take. |

```rhai render=changed
let pen = new_brush_style(INK, "Ink Pen", #{ brush_size: 1.0 });
for i in 0..5 {
	page.add(new_line(vec2(10 + i * 40, 10), vec2(10 + i * 40, 90)), new_style(pen.changed(#{ brush_size: 0.6 + i }), new_handwriting_style()));
}
```

![changed](images/changed.svg)

### `blend(a, b, t)`

Settings part way from a to b, for a hand that changes as it goes. Numbers, vecs and lists of numbers go between the two (whole numbers rounded); colours go between in linear light, so halfway between black and white is lighter than #808080; what can't go between (a brush, a glyphset, a pressure profile, a gradient, a switch, a setting only one side has) is a's below halfway and b's from halfway on. A brush's inputs go between only if both are of one brush. Gives what it's given: a colour (#rrggbb, or rgba() if it isn't opaque); a style, a brush, handwriting, type or paragraph style, checked as its constructor checks it; or a map, key by key, the maps in it too, so two text settings maps, roles or text_style bundles blend, their styles, types, paragraphs and spans with them.

| argument | what it does | takes |
|---|---|---|
| `a`, `b` | What to blend. | two colours, two styles, brush styles, handwriting styles, type styles or paragraph styles of one kind, or two maps. |
| `t` | How far from a to b: 0 is a, 1 is b. | a number from 0 to 1. |

```rhai render=blend
let neat = #{ style: #{ color: INK, brush_size: 1.2, glyph_rotation_jitter: 0.0 }, type: new_type_style(PLAIN, 20) };
let wild = #{ style: #{ color: RED, brush_size: 3.0, glyph_rotation_jitter: 0.25, glyph_position_jitter: 2.0 }, type: new_type_style(PLAIN, 28) };
for i in 0..5 {
	page.add(write_line("Lorem ipsum dolor", vec2(0, i * 36), blend(neat, wild, i / 4.0)));
}
```

![blend](images/blend.svg)

## Gradients

### `new_gradient(colors)`

A gradient along each stroke from its start to its end, to use in place of a colour.

| argument | what it does | takes |
|---|---|---|
| `colors` | The colours, in order. Unplaced colours at the ends sit at 0 and 1, and the others evenly between their placed neighbours. | an array of at least two, each a CSS colour or [position, colour] with the position from 0 to 1; positions mustn't go back. |

```rhai render=gradient
let brush = new_brush_style(new_gradient([RED, INK]), "Ink Pen", #{ brush_size: 8, pressure_profile: "constant" });
page.add(new_wave(vec2(0, 30), vec2(400, 30), #{ amplitude: 20, waves: 2 }), new_style(brush, new_handwriting_style()));
```

![gradient](images/gradient.svg)

### `new_gradient(colors, options)`

A gradient laid out another way: give from and to, center and radius, or vertical, or no key for along each stroke. In Darkly renders a gradient stroke keeps its brush's texture; in SVG, gradients along or down a stroke are drawn in short pieces.

| argument | what it does | takes |
|---|---|---|
| `colors` | The colours, as above. | an array of at least two colours or [position, colour] pairs. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.from` | none | With to: the gradient runs across the page from this point. | a vec or [x, y], not the same as to. |
| `options.to` | none | With from: the point it runs to. | a vec or [x, y]. |
| `options.center` | none | With radius: the gradient spreads out from this point. | a vec or [x, y]. |
| `options.radius` | none | With center: how far it spreads. | a positive number. |
| `options.vertical` | false | True runs the gradient down each path (each glyph, for text) from its top to its bottom. | true or false; true takes no other key. |

### `gradient.to_string(), gradient.to_debug()`

The gradient as text, for print and debug.

A colour option of a style, layout or illustration file, one whose default is a colour or a gradient, takes a colour or a gradient: whole, from new_gradient, or as data, a map of colors and new_gradient's options, as the web editor and JSON write it: #{ colors: [...], vertical: true }. It takes image paint too, whole. The file sees a colour, a gradient or image paint either way, and can give it to new_brush_style or style.color as it stands.

## Images

A journal's pictures are its images/ files, NAME.png or NAME.jpg, the journal's own or the library's. Image paint lays one over the canvas to draw in: each stroke drawn in it, each subpath of a path (each pen stroke of a glyph, each pass of a stroke gone over), is all one colour, the picture's where the stroke is halfway along, blended between its nearest pixels. Small text in it draws the picture. In Darkly renders each stroke is drawn in its colour, so every brush works with it; in SVG, each subpath is drawn in its colour. Image paint that avoids colours keeps text off the parts of the picture in them: text drawn in it (any text call whose style is in it, and typeset roles) wraps round them as round anything in its avoid, and it can be given to avoid, or added to a tree, as what to keep clear of.

### `image(name)`

A picture, images/NAME.png or NAME.jpg, decoded once however often it's asked for.

| argument | what it does | takes |
|---|---|---|
| `name` | Which picture; there mustn't be both a .png and a .jpg of that name. | a picture's name without its extension: no slashes, not starting with a dot. |

### `image.name, image.width, image.height`

The picture's name, and its size in pixels: read only.

### `image.to_string(), image.to_debug()`

The picture as text, its name and size, for print and debug.

### `new_image_paint(image), new_image_paint(image, options)`

Image paint, to use in place of a colour: the picture laid over the canvas, its top-left corner at at. Beyond the picture, strokes take the colour at its nearest edge. It's laid in canvas units, as a gradient across the page is: moving a canvas after drawing on it moves its strokes, not the picture. style.color reads it back.

| argument | what it does | takes |
|---|---|---|
| `image` | The picture. | an image, from image. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.at` | vec2(0, 0) | Where the picture's top-left corner is. | a vec. |
| `options.width` | the picture's width in pixels, or from height | How wide it's laid. With only height, the width keeps the picture's shape. | a positive number of canvas units. |
| `options.height` | the picture's height in pixels, or from width | How tall it's laid. With only width, the height keeps the picture's shape; with both, the picture's stretched. | a positive number of canvas units. |
| `options.avoid` | none | Colours text keeps clear of: where the picture is in one of them is avoided, as if covered by a region. The picture is looked at in a grid of at most 512 cells along its longer side, a cell being avoided when its pixels' average colour is within avoid_tolerance of one of them. | a colour, or an array of colours. |
| `options.avoid_tolerance` | 0.1 | How near a colour must be to one avoided, as a distance in OKLab: 0 matches it exactly; about 0.1 takes its shades. | a number of at least 0. |

### `image_paint.to_string(), image_paint.to_debug()`

The image paint as text, its picture and where it's laid, for print and debug.

## Glyphsets and Glyphs

Glyphsets come from the glyphset files, glyphsets/NAME.json, the journal's own and the library's, one per glyphset (copper.json is the glyphset copper), each with its glyphs and how text is set in it by default; sets of symbols are glyphsets too. A glyphset is a value: changing one changes that copy. A character is looked for as it is in a glyphset and its fallbacks, then in the other case, so a glyphset of capitals sets lowercase text in them. A type style can override a glyphset's settings for the text it sets (see Text).

### `glyphset(name)`

A glyphset, as its file sets it.

| argument | what it does | takes |
|---|---|---|
| `name` | Which glyphset. | one of glyphset_names(). |

### `glyphset(name, options)`

A glyphset with settings changed, as setting the properties below does.

| argument | what it does | takes |
|---|---|---|
| `name` | Which glyphset. | one of glyphset_names(). |

| option | default | what it does | takes |
|---|---|---|---|
| `options.glyph_outline_gap` | the file's | Room between glyphs' outlines, in glyph scales. | a number of at least 0. |
| `options.space_width` | the file's | A space's width, in glyph scales. | a positive number. |
| `options.skew` | the file's | Leans the glyphs into italics, tops forward. | a number, in radians, between -PI() / 2 and PI() / 2. |
| `options.joined` | true if the file gives joins | As glyphset.joined. | as glyphset.joined. |
| `options.fallback` | the file's | Where characters the glyphset hasn't are looked for. | a glyphset, a glyphset's name, or () for nowhere. |

### `glyphset_names()`

Every glyphset's name, sorted.

### `ternary_glyphset(name), ternary_glyphset(name, options)`

A glyphset whose letters are balanced-ternary digits: a to m are 1 to 13, n to z are -13 to -1.

| argument | what it does | takes |
|---|---|---|
| `name` | The glyphset whose glyphs draw the digits. | one of glyphset_names(). |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | none | The glyphset's settings, as glyphset(name, options) takes them. | a map of glyph_outline_gap, space_width, skew, joined and fallback. |

### `glyphset.name`

Read only: the glyphset's name.

### `glyphset.glyph_outline_gap = number`

Text is set with each glyph as close to the last as their outlines allow, plus this.

| argument | what it does | takes |
|---|---|---|
| `number` | The room between outlines, in glyph scales. | a number of at least 0. |

### `glyphset.space_width = number`

A space's width.

| argument | what it does | takes |
|---|---|---|
| `number` | The width, in glyph scales. | a positive number. |

### `glyphset.skew = angle`

Leans the glyphset's glyphs, and its fallbacks', into italics. Spacing isn't opened up.

| argument | what it does | takes |
|---|---|---|
| `angle` | How far they lean, tops forward; negative leans them back. | a number, in radians, between -PI() / 2 and PI() / 2. |

### `glyphset.joined = on`

Whether a cursive glyphset's words are joined up, each written in one stroke: each glyph's first stroke, joined to the next's by a stroke along both, then their lifts (dots and crossbars). Glyphs join where the file's joins says they do and they're less than 2.6 x-heights apart, end to start (the glyphset's x-height, from the file's joins baseline up to its x_height, at the larger glyph's scale), so text set apart (at a line's end, round what it avoids, by hand) isn't joined; blanks, and changes of ink in marked-up text, break joins. Text calls and canvas.add(glyphs, style) join glyphs; canvas.add(glyph, style) and glyph.path() don't. A glyph after one in the file's leave_high is drawn as a variant entered high, if it has one.

| argument | what it does | takes |
|---|---|---|
| `on` | Whether they join. Default true for a glyphset whose file gives joins. | true or false; true only for a glyphset whose file gives joins. |

### `glyphset.fallback = glyphset`

Where characters the glyphset hasn't are looked for.

| argument | what it does | takes |
|---|---|---|
| `glyphset` | The fallback. | a glyphset, a glyphset's name, or () for nowhere. |

### `glyphset.characters()`

The characters the glyphset has glyphs for.

### `glyphset.glyphs(text)`

A text's glyphs, each at the origin with scale 1, variants picked from the seeded generator, looked for in the fallbacks too.

| argument | what it does | takes |
|---|---|---|
| `text` | The text to set. | a string; characters with no glyph anywhere come out as X (see missing_glyphs). |

### `glyphset.glyph(name), glyphset.glyph(name, options)`

One glyph, its first variant, from the glyphset's own glyphs (not its fallbacks), placed as the options say.

| argument | what it does | takes |
|---|---|---|
| `name` | Which glyph. | a character or a glyph's name, as a string, a number (as ternary.glyph(-13)), or a balanced-ternary value (its number). |

| option | default | what it does | takes |
|---|---|---|---|
| `options.position` | the origin | As glyph.position. | as glyph.position. |
| `options.scale` | 1 | As glyph.scale. | as glyph.scale. |
| `options.rotation` | 0 | As glyph.rotation. | as glyph.rotation. |
| `options.skew` | 0 | As glyph.skew. | as glyph.skew. |

```rhai render=glyph
let symbols = glyphset("symbols");
for (name, i) in symbols.characters() {
	page.add(symbols.glyph(name, #{ scale: 40, position: vec2(i * 60, 0) }), PEN);
}
```

![glyph](images/glyph.svg)

### `glyphset.block(text), glyphset.block(text, options)`

A few glyphs composed into one, as cartouches hold names and some scripts build their blocks: the glyphs of text, spaces left out, set in rows in a box, each stretched to fill its cell, and the box framed. A glyph like any other, spanning -1 to 1 its longer way, to scale, place, turn, set in a ring or add to a canvas. Its parts are its glyphs' own, merged by name ("glyph" for glyphs of one part), and frame: canvas.add(block, #{ glyph, frame }) styles them apart.

| argument | what it does | takes |
|---|---|---|
| `text` | Its glyphs: each character as glyphset.glyphs picks it, or each name as glyphset.glyph takes it. | a string, or an array of glyph names: from 1 to 9 glyphs, spaces left out. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.rows` | by how many: [1], [2], [1, 2], [2, 2], [2, 3], [3, 3], [2, 3, 2], [3, 2, 3] or [3, 3, 3] | How many glyphs each row holds, top to bottom, the glyphs in order. | an array of whole numbers from 1, holding all the glyphs between them. |
| `options.frame` | round | Its frame: a box with rounded corners, a square one, an oval, or none. | round, square, oval or none. |
| `options.corner` | 0.35 | A round frame's corners' radius, as a fraction of half its shorter side. | a number from 0 to 1. |
| `options.inset` | 0.16 | Room between the frame and the glyphs, in glyph units (2 across the block its longer way). | a number from 0 to 0.9. |
| `options.gap` | 0.08 | Room between glyphs, in glyph units. | a number from 0 to 1. |
| `options.squeeze` | true | Each glyph stretched to fill its cell; with false, scaled evenly to fit it. | true or false. |
| `options.aspect` | 1 | The block's width over its height. | a number from 0.1 to 10. |
| `options.position`, `options.scale`, `options.rotation`, `options.skew` | as glyphset.glyph's | The block's properties, set as glyph.position and the rest set them. | as the properties take. |

```rhai render=block
let el = glyphset("eldritch");
page.add(el.block("ab", #{ position: vec2(60, 60), scale: 90 }), #{ glyph: PEN, frame: RED_PEN });
page.add(el.block("cde", #{ position: vec2(170, 60), scale: 90 }), #{ glyph: PEN, frame: RED_PEN });
page.add(el.block("fghi", #{ position: vec2(280, 60), scale: 90 }), #{ glyph: PEN, frame: RED_PEN });
page.add(el.block("jkl", #{ position: vec2(390, 60), scale: 90, frame: "oval", aspect: 0.6, rows: [1, 1, 1] }), PEN);
page.add(el.block("mn", #{ position: vec2(500, 60), scale: 90, frame: "square", squeeze: false }), PEN);
```

![block](images/block.svg)

### `glyphset.variants(name)`

Every variant of one of the glyphset's own glyphs.

| argument | what it does | takes |
|---|---|---|
| `name` | Which glyph. | a character or a glyph's name, as a string, or a number. |

### `missing_glyphs()`

Characters drawn with the fallback X so far, for want of a glyph: #{ CHARACTER: #{ count, tried } }. journalbuild --strict-glyphs fails on them instead.

A glyph is a symbol placed with a position, scale, rotation and skew. Its path spans -1 to 1 and is drawn at half its scale, so scale is its size in canvas units.

### `glyph.position = vec`

Where its centre is.

| argument | what it does | takes |
|---|---|---|
| `vec` | The centre. | a vec. |

### `glyph.scale = number`

Its size.

| argument | what it does | takes |
|---|---|---|
| `number` | The size, in canvas units. | a number. |

### `glyph.rotation = angle`

Its turn about its own centre.

| argument | what it does | takes |
|---|---|---|
| `angle` | The turn. Positive turns clockwise, y being down. | a number, in radians. |

### `glyph.skew = angle`

Its lean about its centre, before it's turned.

| argument | what it does | takes |
|---|---|---|
| `angle` | How far it leans, top forward. | a number, in radians, between -PI() / 2 and PI() / 2. |

### `glyph.is_blank`

Read only: whether it draws nothing, as a space.

### `glyph.translate_by(offset)`

Moves it. Returns the glyph.

| argument | what it does | takes |
|---|---|---|
| `offset` | How far to move, across and down. | a vec. |

### `glyph.scale_by(factor)`

Multiplies its scale. Returns the glyph.

| argument | what it does | takes |
|---|---|---|
| `factor` | How many times bigger. | a number. |

### `glyph.rotate_by(angle)`

Turns it further. Returns the glyph.

| argument | what it does | takes |
|---|---|---|
| `angle` | How much further. Positive turns clockwise, y being down. | a number, in radians. |

### `glyphs.translate_by(offset), glyphs.scale_by(factor), glyphs.rotate_around(point, angle)`

An array of glyphs moved, scaled about the origin (positions and sizes alike), or turned about a point, as one: each glyph changed. Returns the array.

| argument | what it does | takes |
|---|---|---|
| `offset` | How far to move, across and down. | a vec. |
| `factor` | How many times bigger. | a number. |
| `point` | The centre of the turn. | a vec. |
| `angle` | How far to turn. Positive turns clockwise, y being down. | a number, in radians. |

### `glyph.path()`

Its strokes, placed, as a new path; empty for blanks. Parts it lays flat (see Glyphset files) aren't strokes: glyph.parts() gives them.

### `glyph.parts()`

Its parts, placed, as new paths by name: a glyph its glyphset draws in parts (see Glyphset files) gives each, and any other the one part "glyph"; a blank gives none.

```rhai
let pig = glyphset("figures").glyph("pig", #{ scale: 120.0, position: vec2(100, 100) });
pig.parts().keys();   // ["ear", "eye", "far_legs", "hooves", "legs", "mouth", "nostrils", "outline", "snout", "tail"]
```

### `glyph.copy()`

An independent copy of the glyph.

## Text

Text layouts place glyphs, scaling each by the glyph scale and turning it to its line on top of any scale and rotation it has. Every text call takes one settings map: a style (what the glyphs are drawn in, and the hand that sets them), a type (which glyphs, how big, shaped how) and a paragraph (how lines are built and set), each whole or a map of some of its settings, and the call's own options. A map of style settings is over default_style(); of type settings, over no glyphset and no glyph scale; of paragraph settings, over the defaults. A call uses the settings it needs and ignores the rest, spans among them, so a role or a text_style(name) can be passed straight in; unknown keys are errors.

Text is a string, markdown(text) or symbols of a symbol set, set.text(symbols) (see Symbol Sets): where a call says it takes text, it takes any of these.

Settings every text call takes:

| key | default | what it does | takes |
|---|---|---|---|
| `settings.style` | default_style() | What the glyphs are drawn in; its hand's glyph jitters set each a little off true, and its baseline_wander bends write_line's and write_block's lines. | a style, or a map of style settings. |
| `settings.type` | none | The glyphset and glyph scale, and how glyphs are shaped and spaced. Calls that set text from a string need its glyphset; all but fit_text and art::spiral_text need its glyph_scale. | a type style, or a map of type settings. |
| `settings.paragraph` | the defaults below | How lines are built and set. | a paragraph style, or a map of paragraph settings. |
| `settings.spans` | none | Named spans for marked-up text, as a role has them: `[text]{name}` sets text in one. Plain text ignores them. | a map of span names to spans (see Marked-Up Text). |

### `new_type_style(glyphset, glyph_scale), new_type_style(glyphset, glyph_scale, options)`

A type style: the glyphs text is set in and their scale, shaped as the options say, as setting the properties below does. Settings left unset are the glyphset's.

| argument | what it does | takes |
|---|---|---|
| `glyphset` | The glyphs text is set in. | a glyphset, from glyphset or ternary_glyphset. |
| `glyph_scale` | The size glyphs are set at, in canvas units. | a positive number. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.glyph_scale_factor` | 1 | As type_style.glyph_scale_factor. | as type_style.glyph_scale_factor. |
| `options.glyph_outline_gap` | the glyphset's | As type_style.glyph_outline_gap. | as type_style.glyph_outline_gap. |
| `options.glyph_tracking` | 0 | As type_style.glyph_tracking. | as type_style.glyph_tracking. |
| `options.space_width` | the glyphset's | As type_style.space_width. | as type_style.space_width. |
| `options.skew` | the glyphset's | As type_style.skew. | as type_style.skew. |
| `options.italic` | the glyphset's | As type_style.italic. | as type_style.italic. |
| `options.joined` | the glyphset's | As type_style.joined. | as type_style.joined. |
| `options.small_caps` | false | As type_style.small_caps. | as type_style.small_caps. |
| `options.raise` | 0 | As type_style.raise. | as type_style.raise. |
| `options.underline` | false | As type_style.underline. | as type_style.underline. |
| `options.strike` | false | As type_style.strike. | as type_style.strike. |

### `type_style.glyphset = glyphset`

The glyphs text is set in.

| argument | what it does | takes |
|---|---|---|
| `glyphset` | The glyphset. | a glyphset. |

### `type_style.glyph_scale = number`

The size glyphs are set at.

| argument | what it does | takes |
|---|---|---|
| `number` | The size, in canvas units. | a positive number. |

### `type_style.glyph_scale_factor = number`

Multiplies the glyph scale. In a span, it multiplies the size of the text round it.

| argument | what it does | takes |
|---|---|---|
| `number` | How many times bigger. Default 1. | a positive number. |

### `type_style.glyph_outline_gap = number`

Room between glyphs' outlines, over the glyphset's; glyphs from its fallbacks take it too in spans.

| argument | what it does | takes |
|---|---|---|
| `number` | The room, in glyph scales. | a number of at least 0. |

### `type_style.glyph_tracking = number`

Extra room after each glyph; negative tightens.

| argument | what it does | takes |
|---|---|---|
| `number` | The room, in glyph scales. Default 0. | a number above -0.5. |

### `type_style.space_width = number`

A space's width, over the glyphset's.

| argument | what it does | takes |
|---|---|---|
| `number` | The width, in glyph scales. | a positive number. |

### `type_style.skew = angle, type_style.italic = on`

Leans the glyphs, over the glyphset's skew: italic true leans them 0.25 radians, false sets them upright.

| argument | what it does | takes |
|---|---|---|
| `angle` | How far they lean, tops forward. | a number, in radians, between -PI() / 2 and PI() / 2. |
| `on` | Whether the text is italic. | true or false. |

### `type_style.joined = on`

Whether a cursive glyphset's words are joined up, over the glyphset's (see glyphset.joined).

| argument | what it does | takes |
|---|---|---|
| `on` | Whether they join; true joins only a glyphset whose file gives joins. | true or false. |

### `type_style.small_caps = on`

Sets small letters as small capitals: each its capital (found as a capital is, in the glyphset or its fallbacks), at 0.76 of the glyph scale, on the baseline; capitals, digits and the rest stay as they are. In a span, it makes a run-in head of a paragraph's first words: `[Of the Deathbrides.]{head}`, the role's spans having `head: #{ type: #{ small_caps: true } }`.

| argument | what it does | takes |
|---|---|---|
| `on` | Whether small letters are small capitals. Default false. | true or false. |

```rhai render=small_caps
page.add(write_line("Of the Deathbrides", vec2(0, 0), #{ style: TEXT.style, type: new_type_style(PLAIN, 30, #{ small_caps: true }) }));
```

![small_caps](images/small_caps.svg)

### `type_style.raise = number`

How far above the baseline glyphs are set, in glyph scales of the text they're in, as a note's marker is (markdown's `[^label]`, whose span note is by default #{ type: #{ glyph_scale_factor: 0.6, raise: 0.45 } }). Page layouts' typesetting lifts them; other text calls leave them on the line.

| argument | what it does | takes |
|---|---|---|
| `number` | How far. Default 0; negative lowers them. | a number. |

### `type_style.underline = lines, type_style.strike = lines`

Lines under the text, one below another, or through it, back and forth as one stroke, scribbling it out. A strike can instead hide the text under one stroke made by hand, reaching a little above and below it: a scribble, a tight zigzag back and forth across it working down it; loops, a coil of loops along it; or a blot, rows back and forth filling a lumpy round of ink. Drawn where text is typeset (flows and labels, and spans in markdown); lines run across the spaces between words and break where the text does.

| argument | what it does | takes |
|---|---|---|
| `lines` | Which lines. | true for one, false for none, a number of lines from 1 to 20, or #{ count, spacing, style }: count lines (default 1), spacing glyph scales apart (default as the pen sets them), drawn in style, a style or a map of style settings over the text's (default the text's). A strike also takes kind, and a kind's name alone (strike: scribble is #{ kind: scribble }). |

| option | default | what it does | takes |
|---|---|---|---|
| `lines.kind` | lines | How a strike strikes the text out; count is then how many times across (a scribble down and back up, loops there and back) or a blot's coats, and spacing (in glyph scales) how far apart a scribble's sweeps are (default 0.08), a coil's loops (default 0.3) or a blot's rows (default half the pen's width). | lines, scribble, loops or blot; strikes only. |

### `new_paragraph_style(), new_paragraph_style(options)`

A paragraph style: the defaults below unless the options set them, as setting the properties does.

| option | default | what it does | takes |
|---|---|---|---|
| `options.KEY` | as below | Any of the properties below. | as each takes. |

### `paragraph_style.line_height = number`

How far apart lines are, in glyph scales. Text boxes and write_inside_path space lines by their ink (each line as far below the last as its tallest glyph) unless it's set; set, lines are that far apart, or further where a line's ink is taller.

| argument | what it does | takes |
|---|---|---|
| `number` | Default 1.25 (unset, for text boxes). | a positive number. |

### `paragraph_style.paragraph_gap = number, paragraph_style.indent = number`

Extra room between paragraphs, in lines (default 0.5); and how much further in a paragraph's first line starts, in glyph scales (default 0). Typeset text.

| argument | what it does | takes |
|---|---|---|
| `number` | The room. | a number of at least 0. |

### `paragraph_style.hang = number`

How much further in a line starts that goes on from the last, wrapped rather than after a line break: verse's run-over lines, each line of verse a line of the text and stanzas paragraphs. Page layouts only, as indent.

| argument | what it does | takes |
|---|---|---|
| `number` | The room, in glyph scales. Default 0. | a number of at least 0. |

### `paragraph_style.align = name`

Where each line's glyphs go along it: from its start; moved along as far as they still fit, or half that; or spread so the last goes as far as it fits (at the blanks, with layout: words), all but the text's last line. In write_block, a line's room is its width: its glyphs go as far along as leaves the room after the last's ink what's before the first's, or half that, or spread so the last does.

| argument | what it does | takes |
|---|---|---|
| `name` | Default left. | left, center, right or justify. |

### `paragraph_style.valign = name`

Where text sits down a text box or slot: from as high as its glyphs fit, or set again lower by half, or all, of the room left under its last line.

| argument | what it does | takes |
|---|---|---|
| `name` | Default top. | top, center or bottom. |

### `paragraph_style.fit = on`

Shrinks the text until all of it fits its slot. Typeset text, and write_inside_path (all of it inside the path).

| argument | what it does | takes |
|---|---|---|
| `on` | Default false. | true or false. |

### `paragraph_style.layout = name`

How glyphs are placed: glyph by glyph, or words kept whole, wrapping at spaces.

| argument | what it does | takes |
|---|---|---|
| `name` | Default the call's: words for write_block, flat otherwise. | flat or words. |

### `paragraph_style.angle = angle`

In a text box, which way its lines run (0, the default, left to right, each line below the last; other angles turn them, the next line always to their right-hand side). Along a path, holds every glyph at this angle instead of turning it with the path (0 is upright).

| argument | what it does | takes |
|---|---|---|
| `angle` | Default none: 0 in a box, turned to the path along one. | a number, in radians. |

### `paragraph_style.split_words = setting, paragraph_style.split_padding = number`

With layout: words, breaks words round what's avoided rather than moving them past it whole, or on to the next line, broken again round each thing in the way if need be; and how much further the pieces keep from it.

| argument | what it does | takes |
|---|---|---|
| `setting` | Default false. | true, false, or the fewest glyphs a piece may have (a whole number of at least 1; true is 2). |
| `number` | The extra room, in glyph scales. Default 0. Needs split_words. | a number of at least 0. |

### `paragraph_style.break_words = setting`

With layout: words, cuts a word that doesn't fit at the end of a line (or of a piece of one, beside what's avoided or a shape's edge), as much of it as fits going there and the rest on the next. Otherwise words are kept whole, and only a word longer than a whole line is broken. In text boxes, write_inside_path, fill_with_text and layouts.

| argument | what it does | takes |
|---|---|---|
| `setting` | Default false. | true, false, or the fewest glyphs a piece may have, either side of the cut (a whole number of at least 1; true is 2). |

### `paragraph_style.clearance = number`

How far glyphs keep from what they avoid, on top of any margin a tree was built with.

| argument | what it does | takes |
|---|---|---|
| `number` | In canvas units. Default 3. | a number of at least 0. |

### `paragraph_style.line_start_jitter = number, paragraph_style.line_gap_jitter = number`

How much further each line starts, at most, at random; and how much each line's distance from the last varies, at most, either way (write_block, text boxes, write_inside_path and typeset text). In a text box, a line that starts further in isn't aligned. In write_block, it's aligned within what's left: a line set right ends up to that much short of the width instead, and a centred one starts in or ends short, either, at random, so its middle strays up to half that from the width's.

| argument | what it does | takes |
|---|---|---|
| `number` | In canvas units. Default 0. | a number of at least 0. |

### `paragraph_style.overhang = number`

How far glyphs' ink may reach past a text box's edge (new_textbox and write_inside_path): a glyph reaching further goes on the next line. Lines may start that far above the shape's top.

| argument | what it does | takes |
|---|---|---|
| `number` | In canvas units. Default 0: ink wholly inside. | a number of at least 0. |

### `new_textbox(settings)`

A box, or any closed shape, glyphs flow into, line by line, each glyph's own ink wholly inside the shape: lines run from where the first glyph fits to where the last does, so ink meets the shape's edges, and the first line starts as near its top as glyphs fit. Takes the type's glyph_scale and glyph_tracking, the paragraph's line_height (if set, lines at least that far apart; unset, spaced by their ink), layout (default flat), align, valign, angle, line_start_jitter, line_gap_jitter, overhang, clearance, splitting and breaking words, and the style's glyph jitters and baseline_wander.

| option | default | what it does | takes |
|---|---|---|---|
| `settings.center` | none: give center, width and height, or shape | The box's centre. | a vec. |
| `settings.width` | none: needed with center | Its width. | a positive number. |
| `settings.height` | none: needed with center | Its height. | a positive number. |
| `settings.shape` | none: give it, or center, width and height | The shape to fill instead of a box. Each subpath is an outline, closed back to its start, filled where it winds round (so one drawn on past its start, as circles are, is still filled); a place inside an even number of outlines, as in one inside another, is outside. A rectangle at angle 0 fills just as a box does. | a path with a subpath of at least three points. |
| `settings.avoid` | nothing | What glyphs keep clear of (see Keeping Text Clear). | an avoidance tree, a path, a canvas, a glyph or image paint, or an array of any of these. |

### `textbox.fill(glyphs)`

Places what fits: #{ placed, unplaced }, arrays of glyphs. Add the placed ones to a canvas with canvas.add(placed, style).

| argument | what it does | takes |
|---|---|---|
| `glyphs` | The glyphs to place, in order. | an array of glyphs, as glyphset.glyphs gives. |

### `textbox.place_all(glyphs)`

Fills the box again and again until every glyph is placed: an array of arrays of placed glyphs, one per box. Fails if a glyph won't fit even an empty box.

| argument | what it does | takes |
|---|---|---|
| `glyphs` | The glyphs to place, in order. | an array of glyphs. |

### `path.fill_with_text(text, settings)`

The text along the path, each glyph turned to it (or held at the paragraph's angle), over as many copies of the path as it takes: an array of canvases, one per copy. Takes the type's glyphset, glyph_scale and glyph_tracking, the paragraph's layout (default flat; words aren't split between subpaths unless it has break_words), angle, clearance, splitting and breaking words, and the style. Fails if a glyph won't fit the path at all.

| argument | what it does | takes |
|---|---|---|
| `text` | The text to write; marked up, its spans are set as it's written (see Marked-Up Text). | a string, or markdown(text). |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.avoid` | nothing | What glyphs keep clear of (see Keeping Text Clear). | an avoidance tree, a path, a canvas, a glyph or image paint, or an array of any of these. |

```rhai render=fill_with_text
let wave = new_wave(vec2(0, 40), vec2(420, 40), #{ amplitude: 30, waves: 2 });
page.add(wave.fill_with_text("lorem ipsum dolor sit amet, consectetur adipiscing elit ", #{ style: TEXT.style, type: new_type_style(PLAIN, 20) })[0]);
```

![fill_with_text](images/fill_with_text.svg)

### `path.fit_text(text, settings)`

The text along the path at the largest glyph scale that fits all of it, as a canvas; a glyph_scale is ignored. Otherwise as fill_with_text.

| argument | what it does | takes |
|---|---|---|
| `text` | The text to write; marked up, its spans are set as it's written (see Marked-Up Text). | a string, or markdown(text). |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.avoid` | nothing | What glyphs keep clear of (see Keeping Text Clear). | an avoidance tree, a path, a canvas, a glyph or image paint, or an array of any of these. |

```rhai render=fit_text
let arc = new_arc(vec2(200, 200), 180, 3.6, 5.8);
page.add(arc, RED_PEN);
page.add(arc.fit_text("lorem ipsum dolor sit amet", #{ style: TEXT.style, type: #{ glyphset: PLAIN } }));
```

![fit_text](images/fit_text.svg)

### `path.write_along(text, settings)`

The text written once along the path, its subpaths one after another, each glyph turned to it (or held at the paragraph's angle): `#{ canvas, rest, length }`. `rest` is what didn't fit (the blanks it starts with trimmed; the symbols left, for a symbol set's text), and `length` how far along the path the text ends, the end of its last glyph, to start what's written next from. A word isn't split between subpaths unless it's longer than one. Takes the type's glyphset, glyph_scale and glyph_tracking, the paragraph's angle, clearance and breaking words, and the style.

| argument | what it does | takes |
|---|---|---|
| `text` | The text to write; marked up, its spans are set as it's written (see Marked-Up Text). | a string, markdown(text), or a symbol set's text. |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.avoid` | nothing | What glyphs keep clear of (see Keeping Text Clear). | an avoidance tree, a path, a canvas, a glyph or image paint, or an array of any of these. |
| `settings.scale_along` | none | Each glyph's scale, a factor of the glyph_scale, by how far along the path it's set, its pen's brush_size scaled with it: shrinking text in a spiral. Glyphs and the gaps between them are set at their size. | a function \|d\| giving a positive number. |
| `settings.offset` | 0 | How far off the path the glyphs' middles sit, toward their tops. | a number. |
| `settings.flip` | false | The path written backward, its last subpath first: the glyphs' tops to the other side. | true or false. |
| `settings.from` | 0 | How far along the path to start. | a number, 0 or more. |
| `settings.toward` | none | A second style: glyph by glyph, the text's style blends into it (as blend does), from the first glyph in the text's own to the last in this. Where glyphs go is left as it is. | a style, or a map of its settings. |
| `settings.stop_at` | "glyph" | Unless all of it fits, the text cut back to the last whole word or sentence (ending at . ! or ?) that fits, the rest going to rest. | "glyph", "word" or "sentence"; a symbol set's text has no sentences. |

```rhai render=write_along
let spiral = [];
for i in 0..400 { let a = i * 0.04; spiral.push(vec2(110, 110) + vec2(a.cos(), a.sin()) * (100 - a * 5.5)); }
let way = new_polyline(spiral);
let len = way.length();
let hand = #{ style: TEXT.style, type: new_type_style(PLAIN, 22) };
page.add(way.write_along("round and round it goes, and smaller as it goes, and round again and in and round, and in to the middle of it all", hand + #{ scale_along: |d| 1.0 - 0.75 * d / len }).canvas);
let walls = new_path().move_to(vec2(240, 30)).line_to(vec2(440, 30)).move_to(vec2(240, 90)).line_to(vec2(420, 90));
page.add(walls, RED_PEN);
let w = walls.write_along("lorem ipsum dolor sit. amet consectetur adipiscing elit sed do", hand + #{ offset: 14, stop_at: "sentence" });
page.add(w.canvas);
page.add(write_line(w.rest, vec2(240, 150), #{ style: RED_PEN, type: new_type_style(PLAIN, 14) }));
let wild = new_style(new_brush_style(RED, "Ink Pen", #{ brush_size: 3.5 }), new_handwriting_style(#{ stroke_warp: 3.0 }));
page.add(new_line(vec2(240, 210), vec2(440, 210)).write_along("neat to wild", hand + #{ toward: wild }).canvas);
```

![write_along](images/write_along.svg)

### `write_line(text, at, settings)`

The text written from at to the right, on the line through at (wandering by the hand's baseline_wander), as a canvas: glyphs' centres on it, as along any path. Otherwise as fill_with_text.

| argument | what it does | takes |
|---|---|---|
| `text` | The text to write; marked up, its spans are set as it's written (see Marked-Up Text). | a string, or markdown(text). |
| `at` | Where the line starts. | a vec. |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.avoid` | nothing | What glyphs keep clear of (see Keeping Text Clear). | an avoidance tree, a path, a canvas, a glyph or image paint, or an array of any of these. |

```rhai render=write_line
page.add(write_line("Lorem ipsum dolor sit amet", vec2(0, 0), TEXT));
```

![write_line](images/write_line.svg)

### `write_at(text, at, settings)`

One line of text as write_line sets it, but with the middle of the run (from its first glyph's centre to its last's) put at `at`, and the line turned about `at` by `settings.turn`: a single symbol's glyph sits exactly on `at`. The text is a string, markdown(text) or symbols of a symbol set (see Symbol Sets), which give a symbolic. Otherwise as write_line.

| argument | what it does | takes |
|---|---|---|
| `text` | The text to write; marked up, its spans are set as it's written (see Marked-Up Text); symbol text is set.text(symbols). | a string, markdown(text) or set.text(symbols). |
| `at` | Where the middle of the line goes. | a vec. |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.turn` | 0 | How far the line is turned about `at`. | a number, in radians. |
| `settings.avoid` | nothing | What glyphs keep clear of (see Keeping Text Clear). | an avoidance tree, a path, a canvas, a glyph or image paint, or an array of any of these. |

```rhai render=write_at
page.add(write_at("MIDDLE", vec2(150, 50), TEXT));
page.add(write_at("TURNED", vec2(150, 50), TEXT + #{ turn: 0.5 }));
page.add(new_circle(vec2(150, 50), 3), RED_PEN);
```

![write_at](images/write_at.svg)

### `write_block(text, at, width, settings)`

The text wrapped into lines width long, the first from at (on its line, as write_line sets it) and each line_height glyph scales below the last (give or take line_gap_jitter), each wandering by the hand's baseline_wander, each set as the paragraph's align says, ragged by line_start_jitter (see paragraph_style.line_start_jitter), words kept whole unless the paragraph's layout is flat or it has break_words. Gives #{ canvas, bottom }: the text, and where a line after it would go, for stacking blocks.

| argument | what it does | takes |
|---|---|---|
| `text` | The text to write; marked up, its spans are set as it's written (see Marked-Up Text). | a string, or markdown(text). |
| `at` | Where the first line starts. | a vec. |
| `width` | How long lines are. | a positive number. |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.avoid` | nothing | What glyphs keep clear of (see Keeping Text Clear). | an avoidance tree, a path, a canvas, a glyph or image paint, or an array of any of these. |

```rhai render=write_block
let block = write_block("Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.", vec2(0, 0), 500, TEXT);
page.add(block.canvas);
page.add(new_line(vec2(0, block.bottom), vec2(500, block.bottom)), RED_PEN);
```

![write_block](images/write_block.svg)

Aligned, and ragged: centred lines each start in or end short by up to line_start_jitter.

```rhai render=write_block_align
let text = "Follow the red thread until you find To Fall Endlessly, then use the crawlspace beneath the broken shelf.";
let x = 0;
for align in ["right", "center", "justify"] {
	page.add(write_block(text, vec2(x, 0), 260, TEXT + #{ paragraph: #{ align: align, line_start_jitter: 40 } }).canvas);
	page.add(new_line(vec2(x, -20), vec2(x, 170)), RED_PEN).add(new_line(vec2(x + 260, -20), vec2(x + 260, 170)), RED_PEN);
	x += 300;
}
```

![write_block_align](images/write_block_align.svg)

### `write_inside_path(text, path, settings)`

The text written inside a closed path, as a text box of that shape writes it: line by line, each glyph's ink wholly inside, with the type's glyph_scale and glyph_tracking, the paragraph's line_height (if set, lines at least that far apart; unset, spaced by their ink), layout (default flat), align, valign, angle, line_start_jitter, line_gap_jitter, overhang, clearance, splitting and breaking words, and the style's glyph jitters and baseline_wander. Each subpath of the path is an outline, closed back to its start; one inside another is a hole. Gives #{ canvas, rest }: the text written, and the text that didn't fit (blanks it starts with left off), or an empty string, so what's left can go on into the next path. With the paragraph's fit, the glyphs are set as big as they can be (to within a hundredth of their size), up to the glyph_scale, and still all fit, so rest is always empty; that fails if the text fits at no size.

| argument | what it does | takes |
|---|---|---|
| `text` | The text to write; marked up, its spans are set as it's written (see Marked-Up Text). | a string, or markdown(text). |
| `path` | Where it goes: the inside of its subpaths. | a path enclosing something: a subpath of at least three points. |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.avoid` | nothing | What glyphs keep clear of (see Keeping Text Clear). | an avoidance tree, a path, a canvas, a glyph or image paint, or an array of any of these. |

```rhai render=write_inside_path
let ring = new_circle(vec2(90, 90), 85);
page.add(ring, RED_PEN);
page.add(write_inside_path("Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation.", ring, #{
	style: TEXT.style, type: new_type_style(PLAIN, 18), paragraph: #{ layout: "words", clearance: 6 },
}).canvas);
```

![write_inside_path](images/write_inside_path.svg)

### `canvas.scatter_notes(messages, width_range, height_range, settings)`

Scatters messages over the canvas in random boxes, clear of its strokes and of each other; gives a canvas of just the messages. Each note's glyphs turn and scale by the hand's glyph_rotation_jitter and glyph_scale_jitter before notes are placed, and stray by its glyph_position_jitter after. Fails for an empty canvas.

| argument | what it does | takes |
|---|---|---|
| `messages` | The notes, a box each; marked-up ones set their spans (see Marked-Up Text). | an array of strings and markdown(text)s. |
| `width_range` | Box widths to try, at random between the two. | [least, most]: positive numbers, least at most most. |
| `height_range` | Box heights to try. | [least, most]: positive numbers, least at most most. |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.max_attempts` | 100 | How many boxes are tried for each message before backing off. | a whole number of at least 1. |
| `settings.avoid` | nothing | What glyphs keep clear of, besides the canvas and other notes (see Keeping Text Clear). | an avoidance tree, a path, a canvas, a glyph or image paint, or an array of any of these. |

```rhai render=scatter_notes
let board = new_canvas().add(new_rectangle(vec2(150, 110), 300, 220), RED_PEN);
page.add(board);
page.add(board.scatter_notes(["lorem ipsum", "dolor sit", "amet", "consectetur"], [140, 180], [22, 26], #{
	style: TEXT.style, type: new_type_style(PLAIN, 20), paragraph: #{ clearance: 10, layout: "words" },
}));
```

![scatter_notes](images/scatter_notes.svg)

## Keeping Text Clear

avoid, in every text layout, is a tree, a path, a canvas, a glyph or image paint, or an array of any of these. Text whose style is in image paint that avoids colours keeps clear of those parts of the picture as well. Glyphs keep their whole outline (the hull of their strokes) at least the paragraph's clearance from all of it (3 canvas units unless it says), on top of any margin a tree was built with. Glyphs placed by one call keep clear of each other too.

### `new_avoidance_tree()`

An empty tree of what to keep clear of. Trees are shared: a text box made with one sees what's added to it later, so tree.add(placed) keeps later text off what's just been placed.

```rhai render=avoid
let disc = new_circle(vec2(250, 45), 45);
page.add(disc, RED_PEN);
page.add(write_block("Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.", vec2(0, 0), 500, #{
	style: TEXT.style, type: TEXT.type, avoid: new_avoidance_tree().add(disc, #{ margin: 8 }),
}).canvas);
```

![avoid](images/avoid.svg)

### `tree.add(item), tree.add(item, options)`

Adds what to keep clear of, as it is now. Returns the tree.

| argument | what it does | takes |
|---|---|---|
| `item` | What to keep clear of. | a path (its lines), a canvas (its marks), a glyph (its outline, insides included), another tree (with its own margins), image paint (the parts of the picture in the colours it avoids), or an array of any of these. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.margin` | 0 | How far to keep from it, in canvas units, on top of the clearance text asks for. | a number of at least 0. |

### `tree.add_hull(item), tree.add_hull(item, options)`

Keeps out of everything inside the item's outline (the convex hull of its ink, each mark as wide as its own brush draws it), not just off its marks. Returns the tree.

| argument | what it does | takes |
|---|---|---|
| `item` | What to take the outline of. | a path, a canvas or a glyph, or an array of any of these; not a tree. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.margin` | 0 | How far to keep from the outline, in canvas units. | a number of at least 0. |
| `options.parts` | false | An outline round each part rather than one round all of it: each of a canvas's marks, a path's subpaths and glyphs is a part, and those whose ink touches or crosses go together. So a written word is kept out of letter by letter, and text runs in over its short letters and between them, where one outline would bridge them. | true or false. |

### `tree.add_region(path), tree.add_region(path, options)`

Keeps out of a closed shape. Returns the tree.

| argument | what it does | takes |
|---|---|---|
| `path` | The shape. | a path. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.margin` | 0 | How far to keep from it, in canvas units. | a number of at least 0. |

### `tree.blocks(point), tree.blocks(glyph)`

Whether something is too close to what's in the tree.

| argument | what it does | takes |
|---|---|---|
| `point or glyph` | What to test. | a vec, or a placed glyph (a blank one is never blocked). |

### `tree.is_empty`

Read only: whether the tree holds nothing.

### `tree.copy()`

An independent copy of the tree.

### `free_regions(area, avoid), free_regions(area, avoid, options)`

The stroke-free space inside an area, as paths to write text into, largest first (see order): write_inside_path(text, region, settings) fills one, its rest going on into the next. The area is cut into a grid of square cells; a cell is free where its middle is inside the area and clear of what's avoided, and free cells joined side to side are one region. Each region is one path: its outline, then a subpath for each hole, outlines running half a cell from free cells' middles, so they keep inside the area and the clearance from what's avoided. Fails for a grid of more than four million cells.

| argument | what it does | takes |
|---|---|---|
| `area` | Where to look. | a path enclosing something, such as the page's rectangle. |
| `avoid` | What isn't free. | anything a text call's avoid takes: a path (its lines), a canvas (its marks' edges), a glyph, an avoidance tree, image paint, or an array of any of these. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.clearance` | one resolution | How far outlines keep from what's avoided, in canvas units. | a number of at least 0. |
| `options.resolution` | the area's longer side over 400 | The cells' size: smaller follows strokes more closely, and takes longer. | a positive number. |
| `options.min_width` | 0 | Free space narrower than this is left out, and narrow necks part regions: each region grows from a core further than half this from anything, the nearer core taking what two could reach. | a number of at least 0. |
| `options.min_area` | four cells square | Regions with less room than this, holes taken away, are left out. | a number of at least 0. |
| `options.outline` | polygon | polygon: straight edges, the grid's outline thinned to the points it needs; smooth: curves through it, rounding the corners. | polygon or smooth. |
| `options.tolerance` | half a resolution | How far a polygon's edges may stray from the grid's outline. | a number of at least 0. |
| `options.order` | largest | Which regions come first, by the room they enclose (path.area()): largest or smallest. For any other order, sort the array with regions.sort(f), f taking two regions and giving true when the first goes first: comparing their bounds().min.y puts the highest first. | largest or smallest. |

### `free_regions_in_canvas(canvas), free_regions_in_canvas(canvas, options)`

free_regions in the canvas's bounds (its marks, strokes' widths included), avoiding the canvas: free_regions(rectangle, canvas, options), the rectangle being the bounds grown by the margin. Fails for an empty canvas, or a margin that shrinks the bounds to nothing.

| argument | what it does | takes |
|---|---|---|
| `canvas` | What to look round, and in. | a canvas with something on it. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.margin` | vec2(0, 0) | How much further than the bounds to look, on each side: x left and right, y above and below. Negative looks only inside them, that far in. | a vec2. |
| `options.clearance`, `resolution`, `min_width`, `min_area`, `outline`, `tolerance`, `order` | as free_regions | As free_regions takes them. | as free_regions takes them. |

### `free_regions_in_page(page), free_regions_in_page(page, options)`

free_regions over the page as it's rendered, avoiding all its canvases: a page with a set size is the region from the origin to it; otherwise each canvas's bounds and margin, all of them together; a tile is its own part of the page. Fails for an empty page, or a margin that shrinks it to nothing.

| argument | what it does | takes |
|---|---|---|
| `page` | What to look over, and round. | a page with something on it, or a set size. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.margin` | vec2(0, 0) | How much further than the page's edges to look, on each side: x left and right, y above and below. Negative keeps that far in from them. | a vec2. |
| `options.clearance`, `resolution`, `min_width`, `min_area`, `outline`, `tolerance`, `order` | as free_regions | As free_regions takes them. | as free_regions takes them. |

## Randomness and Messages

### `seed(n)`

Starts the generator again from n: the one random, hatching, distributions, random trees, glyphset.glyphs, textbox.fill and place_all, and the art without a seed draw on. Canvases' streams start again from it too: the first canvas made after seed(n) gets the same stream wherever the call is, the second the next, and so on. So a part of an entry that starts with seed(n) is drawn the same whatever comes before it.

| argument | what it does | takes |
|---|---|---|
| `n` | Where the generator and the canvases' streams start again: the same seed gives the same numbers, and the same canvases, after it. | a whole number. |

### `random()`

A decimal from 0 up to 1.

### `random_range(low, high)`

A number from low up to, not including, high.

| argument | what it does | takes |
|---|---|---|
| `low` | The least it can give. | a number. |
| `high` | What it stays below. Whole numbers at both ends give a whole number, and a decimal at either end gives a decimal. | a number above low. |

### `warn(message)`

Reports something, with the script line, without stopping the script. Errors give the script line too.

| argument | what it does | takes |
|---|---|---|
| `message` | What to report. | a string. |

### `assert(condition, message)`

Stops the script, with the message and the script line, unless the condition holds: for checking a journal's own sums.

| argument | what it does | takes |
|---|---|---|
| `condition` | What must hold. | true or false. |
| `message` | What went wrong, if it doesn't. | a string. |

## Ranges, Numbers and Text

Small things scripts kept writing for themselves. Lock and chain files have them too.

### `range.map(f), range.filter(f), range.reduce(f), range.reduce(f, initial)`

What arrays' map, filter and reduce do, on a range of whole numbers, a..b or a..=b, without making the array first: (0..5).map(|k| k * k) is [0, 1, 4, 9, 16].

| argument | what it does | takes |
|---|---|---|
| `f` | For map, what each number becomes; for filter, whether it's kept; for reduce, the running value and the next number made one. | a function \|k\| (map), \|k\| giving true or false (filter), or \|sum, k\| (reduce). |
| `initial` | Where reduce starts. | anything; () if left out. |

### `bool.to_int()`

1 for true, 0 for false: to count what's true, or step by it.

### `text.replaced(find, with)`

A copy of the text with every find replaced by with.

| argument | what it does | takes |
|---|---|---|
| `find`, `with` | What to replace, and with what. | two strings, or two characters. |

### `letters(text)`

The text's letters, as capitals, and nothing else: no spaces, digits or punctuation. What a cipher reads: letters("She sang, for none!") is SHESANGFORNONE.

| argument | what it does | takes |
|---|---|---|
| `text` | The text. | a string. |

## Generators

Points to draw from, and the trees that join them. Distributions and the depth_first and random trees draw on the script's generator, so seed(n) fixes them.

### `distribute_points(kind, count, region), distribute_points(kind, count, region, options)`

Points scattered through a region, as an array of vec2s, or with extra, vec3s or vec4s. Count points are scattered through the region's box, region.bounds(), and those inside the region kept: every one when the region is that box, as new_rectangle gives. With avoid or density, fewer still: none in the avoided shape, and only those the density keeps.

| argument | what it does | takes |
|---|---|---|
| `kind` | How they're scattered. uniform_random: each anywhere, so clumps and gaps. poisson_disk: evenly at random, none close, by weighted sample elimination. jittered_grid: one at random in each of count cells of a grid. grid: the cells' centres, row by row, x fastest, every cell when count fills the grid. halton: the Halton sequence, quasi-random and even, shifted at random. golden: the generalised golden-ratio sequence, like halton but more even. | uniform_random, poisson_disk, jittered_grid, grid, halton or golden. |
| `count` | How many points are scattered through the region's box. | a whole number from 0 to 1000000. |
| `region` | Where they go: the shape inside the path, every subpath closed, as for hatching. A box from x0 to x1 and y0 to y1 is new_rectangle(vec2((x0 + x1) / 2.0, (y0 + y1) / 2.0), x1 - x0, y1 - y0). | a path that encloses something. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | the journal's generator | A generator of its own, so the points are the same whatever came before, and the journal's generator is left as it was. | a whole number. |
| `options.fill_rule` | holes | Which parts of overlapping subpaths are inside, for the region and for the avoided shape. | holes, evenodd or nonzero, as for hatch. |
| `options.avoid` | none | A shape the points stay out of: a figure standing in the field, say. | a path (closed shapes, as for the region). |
| `options.clearance` | 0 | How far outside the avoided shape the points stay too. Only with avoid. | a number of at least 0. |
| `options.density` | 1 | The chance each point is kept: the same everywhere, or by where it is, to thin them toward an edge. | a number from 0 to 1, or a function \|p\| giving one. |
| `options.extra` | none | A third coordinate for each point, and a fourth, each from its low up to its high: a depth, say, or a colour. | an array of 1 or 2 [low, high] pairs of numbers, low below high. |

```rhai render=distribute_points
page.add(new_rectangle(vec2(150, 80), 300, 160), RED_PEN);
for p in distribute_points("poisson_disk", 80, new_rectangle(vec2(150, 80), 290, 150)) {
	page.add(new_circle(p, 3), PEN);
}
```

![distribute_points](images/distribute_points.svg)

```rhai render=distribute_points_inside
let moon = new_circle(vec2(150, 80), 70);
page.add(moon, RED_PEN);
for p in distribute_points("poisson_disk", 400, moon, #{ seed: 3, density: |p| (p.x - 80.0) / 140.0 }) {
	page.add(new_circle(p, 1.5), PEN);
}
```

![distribute_points_inside](images/distribute_points_inside.svg)

```rhai render=distribute_points_avoid
let field = new_rectangle(vec2(150, 80), 290, 150);
let stone = new_star(vec2(150, 80), 50, 22, 5);
page.add(stone, RED_PEN);
for p in distribute_points("poisson_disk", 300, field, #{ seed: 2, avoid: stone, clearance: 8 }) {
	page.add(new_circle(p, 1.5), PEN);
}
```

![distribute_points_avoid](images/distribute_points_avoid.svg)

### `points.spanning_tree(), points.spanning_tree(options)`

A tree joining every point by one way only, as an array of [parent, child] index pairs into points, each pointing away from the root, in the order the algorithm added them: draw them in order and the tree grows. Every pair is compared, so at most 20000 points. Under 2 points gives [].

| argument | what it does | takes |
|---|---|---|
| `points` | What to join. | an array of vec2s, vec3s or vec4s, all one size. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.algorithm` | prim | Which tree. prim (or minimum): the shortest in all, grown from the root a nearest point at a time. kruskal: the same tree, its edges shortest first, fragments joining up. maximum: the longest in all, long crossing lines. shortest_path: each point by its shortest way to the root, veins radiating out. breadth_first: by hops from the root, nearest neighbours first. depth_first: a random walk deep before it backtracks, long corridors. random: a uniformly random tree, an even maze. The last four go between neighbours only. | prim, minimum, kruskal, maximum, shortest_path, breadth_first, depth_first or random. |
| `options.metric` | euclidean | How far apart points are. euclidean: straight. squared_euclidean: straight, squared, the same minimum tree but shortest paths take many short hops. manhattan: along the axes, as streets in a grid. chebyshev: the farthest along any one axis. | euclidean (or euclidian), squared_euclidean, manhattan (or taxicab) or chebyshev. |
| `options.root` | 0 | The point the tree grows from. | a whole number, the index of a point. |
| `options.neighbours` | 4 per coordinate, less 2: 6 for vec2s | For the neighbour algorithms, how many nearest points each point is joined to (and they to it); the shortest tree's edges are added too, so it's in one piece. | a whole number of at least 1. |

```rhai render=spanning_tree
let points = distribute_points("poisson_disk", 60, new_rectangle(vec2(150, 80), 300, 160));
page.add(new_edges(points, points.spanning_tree()), PEN);
for p in points {
	page.add(new_circle(p, 3), RED_PEN);
}
```

![spanning_tree](images/spanning_tree.svg)

### `nearest(points, point)`

The index of the point nearest point: a root for a tree, say.

| argument | what it does | takes |
|---|---|---|
| `points` | Where to look. | a non-empty array of vecs, all one size. |
| `point` | What to be near. | a vec of the same size. |

### `new_edges(points, pairs)`

A path of straight lines, one between the two points each pair indexes: a spanning tree drawn.

| argument | what it does | takes |
|---|---|---|
| `points` | The points. | an array of vec2s. |
| `pairs` | Which to join. | an array of [a, b] indices into points, as spanning_tree gives. |

## Balanced Ternary

A balanced-ternary value is a number's digits, -1, 0 and 1, most significant first, each worth three times the next: 5 is +--, 9 - 3 - 1. It's a value: glyphsets draw it as a glyph and paths write it as marks.

### `balanced_ternary(n, options), balanced_ternary(text), balanced_ternary(digits)`

A balanced-ternary value: from a whole number, in as few digits as it needs (0 is 0) or at least options.width of them, or from its digits as given, leading 0s kept, as many as there are.

| argument | what it does | takes |
|---|---|---|
| `n` | The number. | a whole number. |
| `text` | The digits as text: - for -1, 0, and + for 1. | a non-empty string of -, 0 and +. |
| `digits` | The digits. | a non-empty array of -1, 0 and 1. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.width` | 1 | The fewest digits: a shorter number is padded with 0s in front. balanced_ternary(5, #{ width: 5 }) is 00+--. | a whole number of at least 1. |

```rhai render=balanced_ternary
let ternary = glyphset("balanced_ternary");
for n in -13..=13 {
	page.add(ternary.glyph(balanced_ternary(n), #{ scale: 30, position: vec2((n + 13) * 40, 0) }), PEN);
}
```

![balanced_ternary](images/balanced_ternary.svg)

### `bt.value`

Read only: the whole number it is; an error for more digits than a whole number holds (over 39).

### `bt.digits()`

Its digits, an array of -1, 0 and 1.

### `bt.digits(width)`

Its digits in chunks of width, an array of arrays, the first padded with 0s in front so every chunk reads as a number: balanced_ternary(2026).digits(3) is [[0, 1, 0], [-1, 1, 0], [0, 0, 1]], 3, -6 and 1.

| argument | what it does | takes |
|---|---|---|
| `width` | Digits to a chunk. | a whole number of at least 1. |

### `bt.to_string(), bt.to_debug(), a == b, a != b`

Its digits as text, such as +--, for print and debug; and whether two values have the same digits.

### `path.fill_with_text(bt, settings)`

The digits written along the path from its start, as the balanced_ternary glyphset writes them down its stems, the type's glyph scale apart, over as many copies of the path as it takes: an array of canvases, one per copy. A 0 is a bar across the path, and a -1 or 1 a stroke that runs alongside the path for most of its slot, then bends sharply out to the left or right of a traveller going along the path (for a path running left to right across the page, 1 is down). The path must be one subpath, and isn't drawn.

| argument | what it does | takes |
|---|---|---|
| `bt` | The digits. | a balanced-ternary value. |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.style` | default_style() | What the marks are drawn in. | a style, or a map of style settings. |
| `settings.type` | required | How far along the path each digit's slot runs: its glyph_scale. | a type style or a map with a glyph_scale no longer than the path. |
| `settings.width` | 0.6 of the slot | How far the marks reach out from the path. | a positive number. |

### `path.fit_text(bt, settings)`

The digits written along the whole path, each a share of its length, as a canvas; otherwise as above.

| argument | what it does | takes |
|---|---|---|
| `bt` | The digits. | a balanced-ternary value. |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.style` | default_style() | What the marks are drawn in. | a style, or a map of style settings. |
| `settings.width` | 0.6 of the slot | How far the marks reach out from the path. | a positive number. |

## Procedural Art

The art module draws shapes from a few parameters and a seed of their own: the same seed gives the same drawing, and the script's generator is neither used nor changed.

### `art::snake(head_center, tail_end, length), art::snake(head_center, tail_end, length, options)`

A snake seen from above, winding from its head to the tip of its tail. Gives #{ outline, spine }: its outline, which is several strokes, since where it crosses itself the strand beneath stops at the edge of the one on top (the head always goes over); and its centre line, from the back of its head to the tip of its tail, a path to write along.

| argument | what it does | takes |
|---|---|---|
| `head_center` | Where the centre of its head is. | a vec. |
| `tail_end` | Where the tip of its tail is: near enough for a snake this long to reach. | a vec. |
| `length` | How long it is along its spine. | a number at least 4 times max_width. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.head_angle` | facing away from the tail | Which way its head faces: 0 is +x, PI() / 2 down the page. | a number, in radians. |
| `options.max_width` | length / 12 | How wide it is at its widest. | a positive number. |
| `options.seed` | one from the generator | Which winding it draws: the same seed gives the same drawing, without touching the script's generator; left out, the journal's generator picks one. | a whole number. |

```rhai render=snake
page.add(art::snake(vec2(40, 60), vec2(300, 60), 600, #{ head_angle: 0, max_width: 32, seed: 5 }).outline, PEN);
```

![snake](images/snake.svg)

### `art::snake_along(path, max_width), art::snake_along(path, max_width, options)`

A many-headed serpent along a path, as a path: its body follows the path, slithering a little off it and forking where it forks, its tail at the dead end nearest the path's start and a head at every other.

| argument | what it does | takes |
|---|---|---|
| `path` | The lines its body follows. | a path with lines. |
| `max_width` | How wide it is at its widest. | a positive number. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | one from the generator | Which serpent it draws: the same seed gives the same drawing, without touching the script's generator; left out, the journal's generator picks one. | a whole number. |

### `art::bramble(base, length), art::bramble(base, length, options)`

A blackberry bramble. Gives #{ vines, leaves, flowers }: canes, thorns and stalks; leaflets and veins; flowers, buds and sepals, as paths to stroke in different colours (canvas.add(parts, styles) draws them). Parts in front hide the lines behind them.

| argument | what it does | takes |
|---|---|---|
| `base` | Where the cane grows from. | a vec. |
| `length` | How far it grows. | a number at least 2 times flower_size. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.angle` | -PI() / 2, up the page | Which way it grows: 0 is +x. | a number, in radians. |
| `options.flower_size` | length / 5 | About how wide its flowers are, which everything else is sized by. | a positive number. |
| `options.seed` | one from the generator | Which bramble it draws: the same seed gives the same drawing, without touching the script's generator; left out, the journal's generator picks one. | a whole number. |
| `options.origin` | none | A growth origin: canes and branches are thicker toward it, as old wood is. Thorns, stalks, leaves and flowers keep their size. Needed for thickness and reach. | a vec. |
| `options.thickness` | 3 | How many times their usual width canes and branches are at the origin, easing back to it at the reach. | a number of at least 1. |
| `options.reach` | as far as the cane could grow from the origin | How far from the origin canes and branches are back to their usual width. | a positive number. |

```rhai render=bramble
let plant = art::bramble(vec2(150, 300), 260, #{ flower_size: 50, seed: 4 });
page.add(plant.vines, PEN);
page.add(plant.leaves, PEN);
page.add(plant.flowers, RED_PEN);
```

![bramble](images/bramble.svg)

### `art::bramble_along(path, flower_size), art::bramble_along(path, flower_size, options)`

A bramble grown along a path, such as a maze's: vines follow its lines, branch at junctions and flower at its dead ends. Gives #{ vines, leaves, flowers }.

| argument | what it does | takes |
|---|---|---|
| `path` | The lines its vines follow. | a path with lines, all its points finite. |
| `flower_size` | About how wide its flowers are, which everything else is sized by. | a positive number. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | one from the generator | Which bramble it draws: the same seed gives the same drawing, without touching the script's generator; left out, the journal's generator picks one. | a whole number. |
| `options.origin` | none | A growth origin: vines are thicker toward it, as old wood is. Thorns, stalks, leaves and flowers keep their size. Needed for thickness and reach. | a vec. |
| `options.thickness` | 3 | How many times their usual width vines are at the origin, easing back to it at the reach. | a number of at least 1. |
| `options.reach` | the farthest point of the path from the origin | How far from the origin vines are back to their usual width. | a positive number. |

### `art::eye(center, length), art::eye(center, length, options)`

An eye as a hand sketches one. Gives #{ lines, accent, wash, rim, iris_radius }: lines, the lids gone over and running past the corners, the iris ringed, and a line through the iris bowed toward where it looks; accent, a second outline of the lids, to go round in the iris's colour; wash, a spiral filling the iris; rim, rings round the iris's edge where its wash pools; and iris_radius, a number, to size the wash's brushes by (a third of it suits the wash, an eighth the rim). The iris's parts are hidden where the lids cover it. Draw the colour before the lines, part by part: canvas.add(parts, styles) draws in name order, which would put the wash over the lines.

| argument | what it does | takes |
|---|---|---|
| `center` | Its centre. | a vec. |
| `length` | How long it is from corner to corner. | a positive number. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.gaze_angle` | 0 | Which way it looks, on the page: 0 is +x, -PI() / 2 up. | a number, in radians. |
| `options.gaze` | 0.5 | How far it looks toward gaze_angle: 0 straight ahead, 1 as far as it goes. | a number from 0 to 1. |
| `options.messiness` | 0.3 | From neat, each line drawn once, to as messy as it gets, lines gone over four or five times, wandering and overshooting. Neat lines are as few curves as their shape needs (a flat lid is two straight lines), so a style's point_jitter bends them whole; messier ones are drawn through more points, to wander. | a number from 0 to 1. |
| `options.seed` | one from the generator | Which eye it draws: the same seed gives the same drawing, without touching the script's generator; left out, the journal's generator picks one. | a whole number. |
| `options.angle` | 0 | The eye's tilt; 0 keeps the corners level. | a number, in radians. |
| `options.openness` | 0.32 | Its height over its length. | a number above 0.05 and at most 1. |
| `options.flat` | false | Lids of straight lines from each corner to a point above and below the middle, as the symbols glyphset's eye has, rather than arcs. | true or false. |

### `art::spiral_text(text, center, radius, settings)`

The text written in a spiral out from the middle of a circle, clockwise from the top, each glyph turned to the spiral (or held at the paragraph's angle), as large as all of it fits, as a canvas. Glyphs keep one size until they'd come nearer the circle than the paragraph's clearance; from there each fills the room left between the circle and the glyphs on the turn inside it, corners and all, shrinking as that narrows, and the spiral ends where they'd be smaller than minimum_scale of the rest. Turns are the paragraph's line height apart, measured in the height of the text's tallest glyph rather than in glyph scales, so 1 sets turns touching. Takes the type's glyphset, glyph_scale and glyph_tracking, the paragraph's layout (default flat), angle, line_height, clearance, splitting and breaking words, and the style. Fails if the text doesn't fit at any size.

| argument | what it does | takes |
|---|---|---|
| `text` | The text to write; marked up, its spans are set as it's written (see Marked-Up Text). | a string, or markdown(text). |
| `center` | The circle's centre. | a vec. |
| `radius` | The circle's radius: glyphs keep the clearance inside it. | a number bigger than the clearance. |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.type.glyph_scale` | none: as large as fits | The largest glyphs are set; smaller if the text doesn't fit at it. | a positive number. |
| `settings.inner` | 0.85 of the glyph scale | How far from the centre the spiral starts. | a number of at least 0. |
| `settings.minimum_scale` | 1/3 | The smallest the outer turn's glyphs shrink to, as a fraction of the rest; 1 keeps them all one size. | a positive number, at most 1. |
| `settings.avoid` | nothing | What glyphs keep clear of (see Keeping Text Clear). | an avoidance tree, a path, a canvas, a glyph or image paint, or an array of any of these. |

```rhai render=spiral_text
let ring = new_circle(vec2(120, 120), 115);
page.add(ring, RED_PEN);
page.add(art::spiral_text("Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.", vec2(120, 120), 115, #{ style: TEXT.style, type: #{ glyphset: PLAIN } }));
```

![spiral_text](images/spiral_text.svg)

### `art::star(center, radius), art::star(center, radius, options)`

A star that isn't right, as parts to ink apart. Gives #{ rays, body, dark, wash, tears, dots }: its rays, spikes, lashes or needles; its body's lines (lids and iris, a spiral, rings, a lumpy core); closed shapes to fill dark (a pupil, a core, every other band; hatch them, or draw them as outlines); strokes to wash in colour; tears running down from it, each ending in a drop; and small rings dotted round it. Nothing about one is even: rays differ in length and lean, rings wobble, by its seed.

| argument | what it does | takes |
|---|---|---|
| `center` | Its centre. | a vec. |
| `radius` | Its body's radius: rays reach beyond. | a positive number. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.kind` | needle | Which star: lashed, an eye (art::eye) ringed with lashes like spikes; spiral, a spiral out from a pupil to a dotted rim; banded, rings one inside another round a pupil, every other band dark; needle, hair-thin rays of every length from a small dark core, some bent; weeping, a dark lumpen core with stubby rays, weeping. | one of those names. |
| `options.rays` | the kind's own | How many rays. | a whole number from 0 to 400. |
| `options.reach` | the kind's own | How far the longest ray reaches, in radii. | a number of at least 1. |
| `options.tears` | the kind's own (3 for weeping) | How many tears run down from it. | a whole number from 0 to 400. |
| `options.unevenness` | 0.6 | How much its rays differ in length: 0 all alike, 1 some hardly there. | a number from 0 to 1. |
| `options.angle` | 0 | How far it's turned. | a number, in radians. |
| `options.seed` | one from the generator | Which star it draws: the same seed gives the same drawing, without touching the script's generator. | a whole number. |

### `art::moon(center, radius, phase)`

The moon in a phase, seen from the northern hemisphere. Gives #{ outline, terminator, lit, dark }: the disc's outline; the terminator, the half ellipse from the top of the disc to the bottom between light and dark (an empty path at new and full); and the lit and dark sides as closed shapes, to hatch or fill (the lit side empty at new, the dark side at full). It takes no seed: the same phase draws the same moon.

| argument | what it does | takes |
|---|---|---|
| `center` | Its centre. | a vec. |
| `radius` | Its radius. | a positive number. |
| `phase` | How far through its month it is: 0 new, 0.25 first quarter (the right half lit), 0.5 full, 0.75 last quarter (the left half lit). Phases wrap, so 1.25 is 0.25 and -0.25 is 0.75. | a number. |

```rhai render=moon
for (phase, i) in [0.125, 0.25, 0.5, 0.75, 0.875] {
	let moon = art::moon(vec2(50 + i * 110, 50), 45, phase);
	page.add(moon, #{ outline: PEN, terminator: PEN });
	if !moon.dark.is_empty {
		page.add(moon.dark.hatch(5.0, #{ angle: 0.8 }), RED_PEN);
	}
}
```

![moon](images/moon.svg)

### `art::frame(center, width, height), art::frame(center, width, height, options)`

A frame of printer's ornament round a rectangle: corner art in each corner's square, mirrored into place (or turned), and edge art repeated along each side between them, turned so its top faces out, as many whole repeats as fit the side best, each stretched along a little to fill it exactly. Drawing only some sides makes a bar: a heading's, with sides: ["top"]. Gives parts, named as the art's are (a part named fill or fill_... is one shape, which canvas.add lays flat; see path.band), and rules, if asked for.

| argument | what it does | takes |
|---|---|---|
| `center` | The frame's centre. | a vec. |
| `width`, `height` | Its outer size. | numbers above 0. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.breadth` | a tenth of the width or height, whichever is less | How broad the border is: the corners' squares' side and the sides' art's height. | a number above 0, no more than the width or height. |
| `options.corner` | none | The corners' art, fitted to the top left corner's square, its top and left outward. | a path, a glyph or a map of paths, as path.band takes. |
| `options.edge` | none | The sides' art, fitted to the border's breadth, its top outward, running clockwise round the frame. | a path, a glyph or a map of paths. |
| `options.mirror` | true | The other corners are the top left's mirrored; false turns it a quarter round for each, clockwise. | true or false. |
| `options.sides` | all four | Which sides are drawn; a corner is drawn where a side it ends is. | an array of top, right, bottom and left. |
| `options.gap` | 0 | Room left between the sides' repeats. | a number of at least 0. |
| `options.rules` | false | A part rules: the outline of the border drawn, its outer and inner edges (the bar's outline, for some sides). | true or false. |

```rhai render=frame
let o = glyphset("ornaments");
page.add(art::frame(vec2(110, 110), 200, 200, #{ breadth: 30, corner: o.glyph("rosette_tile"), edge: o.glyph("scroll_band"), rules: true }), #{ fill: PEN, lines: PEN, rules: PEN });
page.add(art::frame(vec2(400, 30), 320, 32, #{ breadth: 32, sides: ["top"], corner: o.glyph("scroll_corner"), edge: o.glyph("scroll_band") }), #{ fill: RED_PEN, lines: PEN });
page.add(art::frame(vec2(400, 150), 320, 150, #{ breadth: 26, corner: o.glyph("corner_curl"), edge: o.glyph("leaf_band"), mirror: false }), #{ fill: RED_PEN, lines: PEN });
```

![frame](images/frame.svg)

### `art::interlace(paths, width), art::interlace(paths, width, options)`

Bands woven over and under one another, as knotwork and interlaced formations are: each subpath of the paths is the middle of a band width across, and wherever bands cross (two strands, or one crossing itself), one goes over and the other under, over and under in turn along every band. Where a band goes under, it stops a gap short of the edges of the one over it. A closed subpath, or one that comes back to its start as circles do, is a ring, gone round once; an open one's band is cut square at its ends. Corners are mitred. Gives #{ fill, edges, middle }: the shape the bands make, cut back where they go under (fill, which canvas.add lays flat; path.flood gilds it); their edges, an open band's ends included; and their middles, edges and middles broken where they go under. The same paths weave the same way.

| argument | what it does | takes |
|---|---|---|
| `paths` | The bands' middles. | a path, or an array of paths. |
| `width` | How wide the bands are, edge to edge. | a number above 0. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.gap` | a fifth of the width | How far short of the edges of the band over it one going under stops. | a number of at least 0. |
| `options.start` | over | Whether the first band's first crossing goes over or under: the other way swaps every crossing. | over or under. |

```rhai render=interlace
let c = vec2(100, 100);
let star = art::interlace([new_polygon(c, 86, 4), new_polygon(c, 86, 4, #{ angle: PI() / 4.0 })], 12);
page.add(star, #{ edges: PEN });
let rings = art::interlace([new_circle(vec2(265, 100), 62), new_circle(vec2(350, 100), 62)], 18, #{ gap: 3 });
page.add(rings, #{ fill: RED_PEN, edges: PEN });
let trefoil = [];
for i in 0..72 {
	let t = i.to_float() / 72.0 * 2.0 * PI();
	trefoil.push(vec2(520, 105) + vec2(sin(t) + 2.0 * sin(2.0 * t), cos(t) - 2.0 * cos(2.0 * t)) * 27.0);
}
page.add(art::interlace(new_curve(trefoil, #{ closed: true }), 14), #{ edges: PEN, middle: RED_PEN });
```

![interlace](images/interlace.svg)

### `geo::sri_yantra(center, radius), geo::sri_yantra(center, radius, options)`

The geo:: figures are sacred geometry, what ritual circles are built on, each a map of parts to style apart with canvas.add(parts, styles) (a part given no style is left out). The Sri Yantra's: triangles, its nine triangles in a circle of radius, four pointing up and five down, their sides meeting three at a point; bindu, a small circle in the middle of the innermost; circles, round the triangles and round each ring of petals (radius, 1.25 and 1.5 times it); lotus, eight petals and then sixteen, each closed along its circle, to fill; girdles, three circles just outside them; and gate, the square gate (bhupura), three lines of it with a T-shaped door in each side, reaching 2.36 times the radius from the middle. The triangles' faces (triangles.faces()) are the small triangles their sides cut each other into, to colour.

| argument | what it does | takes |
|---|---|---|
| `center` | Its middle. | a vec. |
| `radius` | The radius of the triangles' circle. | a number above 0. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.angle` | 0 | How far it's turned: 0 with the apex of its biggest upward triangle up the page. | a number, in radians. |

```rhai render=sri_yantra
let yantra = geo::sri_yantra(vec2(110, 110), 44);
page.add(yantra, #{ triangles: RED_PEN, bindu: RED_PEN, circles: PEN, lotus: PEN, girdles: PEN, gate: PEN });
let c = vec2(330, 110);
let triangles = geo::sri_yantra(c, 95).triangles;
for face in triangles.faces() {
	// Every other band of them out from the middle.
	if ((face.bounds().center - c).length() / 14.0).to_int() % 2 == 0 { page.add(face.flood(RED_PEN)); }
}
page.add(triangles, PEN);
```

![sri_yantra](images/sri_yantra.svg)

### `geo::flower_of_life(center, radius), geo::flower_of_life(center, radius, options)`

The flower of life in a circle of radius: circles of one size on a hexagonal lattice, rings of them round the middle one, and the arcs of the next ring that fall inside the border, finishing the petals at its edge. Parts: circles, and border, the circle round them all.

| argument | what it does | takes |
|---|---|---|
| `center` | Its middle. | a vec. |
| `radius` | The border's radius: each circle's is radius / (rings + 1). | a number above 0. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.rings` | 2 | How many rings of circles round the middle one: 2 is the flower of life's nineteen, 1 the seed of life's seven. | a whole number from 1 to 30. |
| `options.angle` | 0 | How far it's turned: 0 with the first circle round the middle straight up from it. | a number, in radians. |

```rhai render=flower_of_life
page.add(geo::flower_of_life(vec2(100, 100), 92), #{ circles: PEN, border: RED_PEN });
page.add(geo::flower_of_life(vec2(300, 100), 92, #{ rings: 1, angle: PI() / 6.0 }), #{ circles: PEN, border: RED_PEN });
```

![flower_of_life](images/flower_of_life.svg)

### `geo::metatron(center, radius), geo::metatron(center, radius, options)`

Metatron's cube reaching radius from center: the thirteen circles of the fruit of life, one in the middle, six touching it and six more beyond those, each a fifth of the radius across; and a line from every circle's middle to every other's, seventy-eight. Parts: circles, lines.

| argument | what it does | takes |
|---|---|---|
| `center` | Its middle. | a vec. |
| `radius` | How far the outer circles reach. | a number above 0. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.angle` | 0 | How far it's turned: 0 with the first six straight up the page. | a number, in radians. |

```rhai render=metatron
page.add(geo::metatron(vec2(100, 100), 95), #{ circles: PEN, lines: RED_PEN });
```

![metatron](images/metatron.svg)

### `geo::vesica(a, b)`

The vesica piscis: two circles of one size through each other's middles, a and b. Parts: circles; and lens, where they overlap, closed, to fill.

| argument | what it does | takes |
|---|---|---|
| `a`, `b` | The circles' middles: each one's radius is how far apart they are. | vecs, apart. |

```rhai render=vesica
let v = geo::vesica(vec2(70, 100), vec2(150, 100));
page.add(v.lens.flood(RED_PEN));
page.add(v, #{ circles: PEN, lens: PEN });
```

![vesica](images/vesica.svg)

### `geo::nested_polygons(center, radius, sides), geo::nested_polygons(center, radius, sides, options)`

Regular polygons nested in circles: the first in the circle of radius, each next in the circle inside the one before (touching its sides), as Kepler nested the planets' spheres. Parts: polygons; and circles, from the outermost to the one inside the last polygon.

| argument | what it does | takes |
|---|---|---|
| `center` | Their middle. | a vec. |
| `radius` | The outermost circle's radius. | a number above 0. |
| `sides` | Each polygon's sides, outermost first. | an array of 1 to 100 whole numbers from 3 to 1000. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.angle` | 0 | How far they're turned: 0 with a corner of each straight up the page. | a number, in radians. |

```rhai render=nested_polygons
page.add(geo::nested_polygons(vec2(100, 100), 95, [3, 4, 5, 6, 7]), #{ polygons: RED_PEN, circles: PEN });
```

![nested_polygons](images/nested_polygons.svg)

### `music::staff(text, at, width), music::staff(text, at, width, options)`

Music written as text, in the commonest parts of ABC notation, engraved on staves width long, the first's top line at `at` and each next spacing under it (lower if what hangs under one needs it): each staff starts with its clef and key, the first with its time, and its bars are justified to its width. Gives its parts, to draw with canvas.add(parts, styles): staff (the staff lines and ledger lines), bars (the thin bar lines), signs (the lines of clefs and key and time signatures), notes (stems, ties and slurs, and the lines of heads, flags, accidentals, rests, marks and tuplets' numbers), fill (what's laid flat of the notes: heads, beams, dots, thick bars, repeat dots) and fill_signs (what's laid flat of the signs: a sharp's bars). The glyphs come from the music glyphset, a staff space a tenth of their scale.

The text: a line that starts with a letter and a colon is a field: `K:` the key (C, G, D, A, E, B, F#, C#, F, Bb, Eb, Ab, Db, Gb, Cb or none, each maybe minor, Am; then bass, or clef=bass, for the bass clef), `M:` the time (3/4, C, C|, none), `L:` the length a bare note has (1/8; 1/16 if the time is under 3/4); a field holds from where it's given, and the time is shown on the first staff and where it changes. Other fields (X:, T: and the rest) are passed over, and `%` starts a comment. Every other line is a staff of music: a note is a letter, `C` to `B` from middle C up and `c` to `b` the octave above, `'` raising it an octave and `,` lowering it, `^` (sharp), `_` (flat), `=` (natural), `^^` or `__` before it; then its length, times L: `2`, `3/2`, `/2` or `/`, `//`. `z` is a rest, `x` an unseen one; `[CEG]` a chord. Notes of an eighth or less written with no space between are beamed. Bars: `|`, `||`, `|]`, `[|`, `|:`, `:|`, `::` (a number after one, as `|1`, is passed over). `-` after a note ties it to the next; `(` and `)` slur what's between them; `(3` makes a triplet of the next three notes (`(2` to `(9` likewise); `{g}` grace notes before a note; `>` and `<` dot one note and halve the next; `H` or `!fermata!` a fermata, `!accent!` an accent, `.` staccato. Text in quotes (chord names) is passed over. An error names the line and the column it can't read.

| argument | what it does | takes |
|---|---|---|
| `text` | The music. | a string. |
| `at` | The first staff's top line's left end. | a vec. |
| `width` | How long each staff is. | a number above 0. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.space` | 8 | A staff space: how far apart its lines are. | a number above 0. |
| `options.spacing` | ten spaces | How far each staff's top line is under the one before's, at the least. | a number of at least 0. |
| `options.justify` | true | Whether each staff's notes are spread to its width; false sets them at their own room, the last bar at the width. A staff given more than fits its width is squeezed, its notes closer than they'd like: give it fewer bars. | true or false. |
| `options.glyphs` | the music glyphset | What to draw clefs, notes and signs with: a glyphset with the music glyphset's glyph names. | a glyphset. |

```rhai render=music_staff
let thin = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 0.9 }), new_handwriting_style());
let pen = new_style(new_brush_style(INK, "Ink Pen", #{ brush_size: 1.4 }), new_handwriting_style());
let tune = "M:3/4\nL:1/8\nK:A\ne2 A2 B2 | c2 e2 {a}e2 | dc B2 cd |\n(3efe d2 c>B | [CEA]4 z2 | A6 :|";
page.add(music::staff(tune, vec2(10, 30), 520, #{ space: 9 }), #{ staff: thin, bars: thin, signs: pen, notes: pen, fill: pen, fill_signs: pen });
```

![music_staff](images/music_staff.svg)

### `art::huffman_stars(symbols, output_base, center, width, height), art::huffman_stars(symbols, output_base, center, width, height, options)`

A star chart whose constellation is a Huffman tree: the code the huffman lock would build from the symbols, rewriting them in output_base (ties go to the lower symbol, so it is the lock's code exactly). Its nodes are stars, bigger the more often their symbols come up (a branch weighs its symbols together, so the root is biggest, the rarest symbols a third its size, on a log scale); its branches are the links, each one digit of the code. The tree is grown out from its root, near the middle, at random angles and lengths, each subtree looking for room, then tidied by forces: each star has a space of its own (stars nearer than their spaces push apart, and off the chart's edge), each link a length of its own (longer links pull together), and links push away stars that aren't theirs. Links never cross, and no link passes nearer a star than its radius and the gap. Gives #{ stars, links, points, edges, nodes }: stars, a circle for every star, and links, a line for every link stopping gap short of its stars, as paths (canvas.add(parts, styles) draws them); points, the stars' centres, and edges, [parent, child] index pairs into them, as new_edges takes; and nodes, a map for every star in the order of points, the root first then breadth first: position, its centre; radius; weight, how often its symbol comes up, smoothing included, or its leaves together; depth, 0 for the root; code, its digits from the root, an array of whole numbers (a leaf's is its symbol's code); symbol, a leaf's symbol, or () for a branch; text, that symbol as text (space for 0 in base 27), or (); and parent, its parent's index, or () for the root. Weightless leaves the lock pads merges with take digits but aren't stars.

| argument | what it does | takes |
|---|---|---|
| `symbols` | What to build the code from. | a lock value of symbols, as symbols(27, TEXT) gives; its base is the input base. |
| `output_base` | The base the code writes in: how many children a branch has, at most. | a whole number from 2 to 27. |
| `center` | The middle of the chart's box. | a vec. |
| `width` | How wide the box is: every star is wholly inside it. | a positive number. |
| `height` | How tall the box is. | a positive number. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.smoothing` | 1 | As the lock's: how many times every symbol of the input base counts besides its uses, so with 1 every symbol is a star; with 0 only those used are. | a whole number of at least 0; with 0, symbols must not be empty. |
| `options.seed` | one from the generator | Which chart it draws: the same seed gives the same drawing, without touching the script's generator; left out, the journal's generator picks one. | a whole number. |
| `options.variation` | 0.6 | How much stars' spaces and pulls, links' lengths and the growth's reaches differ: 0 makes them all alike, 1 as uneven as they get. | a number from 0 to 1. |
| `options.iterations` | 150 | How many steps the forces tidy the grown tree by; 0 leaves it as grown. | a whole number from 0 to 10000. |
| `options.star_size` | a seventh of how far apart the stars spread evenly through the box would be | The biggest star's radius. | a positive number, less than half the box's width and height. |
| `options.gap` | star_size / 4 | How far short of stars links stop. | a number of at least 0. |
| `options.round` | false | Keeps the stars in the ellipse inscribed in the box rather than the box. | true or false. |

### `art::constellations(chart, count, center, width, height), art::constellations(chart, count, center, width, height, options)`

A chart's tree cut into constellations, a page each: pieces that hold together, neighbouring pieces sharing the star they meet at, so laid over each other on their shared stars they make the whole. The tree is cut leaves up into pieces of about the same number of links, as many as count or as near as the tree allows. Each piece is fitted, on its own, to the box, across and down apart (an affine stretch, so links still don't cross, neither way more than 4 times the other), so a cluster gets the room the box has its way, and each of its stars gets a spot for a label, clear of its links, its other stars and the labels placed before it, inside the box where it can be, a little toward the upper right all else equal. Gives an array of #{ stars, points, pairs, labels, scale }: stars, the chart's indices of the piece's stars, in order; points, where each goes in the box; pairs, its links as [parent, child] indices into points, as new_edges takes; labels, the middle of each star's label; and scale, how much the chart was scaled by to fit, a vec2: across and down.

| argument | what it does | takes |
|---|---|---|
| `chart` | The stars and links to cut. | a map with points (vec2s), edges ([parent, child] index pairs making one tree) and nodes (maps with a radius), as art::huffman_stars gives. |
| `count` | How many pieces. | a whole number of at least 1. |
| `center` | The middle of the box each piece is fitted to. | a vec. |
| `width` | How wide the box is. | a positive number. |
| `height` | How tall the box is. | a positive number. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.label_width` | 30 | How wide a label's box is. | a number of at least 0. |
| `options.label_height` | 24 | How tall a label's box is. | a number of at least 0. |
| `options.label_gap` | 6 | How far from its star's edge a label sits, at least. | a number of at least 0. |
| `options.most_stars` | no limit | The most stars a constellation may have: the cut is the one nearest count pieces whose pieces all fit, so there are more pieces than count if that's what it takes (with count 1, as few as fit). | a whole number of at least 2. |
| `options.split_at` | [] | Stars whose constellation is split in two at them, one more piece each, both keeping the star: its branches from the star (the parts of it that meet only there) are taken round the star by the way they go, from the widest gap between them, and cut into two runs with about as many links each, so the pieces lie either side of it, the leftmost first. | an array of star indices, each with a constellation that has two or more branches from it. |

### `art::morse_along(path, marks), art::morse_along(path, marks, options)`

Morse laid along a path, as #{ dots, dashes }, two paths: each mark the piece of the path it covers, or what draw gives for it, the dots and dashes apart to draw each their own way.

| argument | what it does | takes |
|---|---|---|
| `path` | What the marks run along. | a path. |
| `marks` | The marks, as the morse_code lock gives them: 1 a dot, 2 a dash, 0 a gap; one 0 ends a letter, two a word. | an array of 0, 1 and 2. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.dot` | 6 | How long a dot is, along the path. | a number above 0. |
| `options.dash` | 3 dots | How long a dash is. | a number above 0. |
| `options.gaps` | [dot, 3 dots, 7 dots] | How far apart marks are within a letter, between letters and between words. | an array of three numbers of at least 0. |
| `options.align` | start | Where the marks sit on the path: from its start, centred, against its end, or stretched to fit it. | start, center, end or fit. |
| `options.draw` | none | What to draw for each mark, in place of the path's piece. | a function \|m\| giving a path, m being #{ kind (dot or dash), index (in marks), start, end, position (its middle), angle (the way the path runs there), length }. |

```rhai render=morse_along
let line = new_wave(vec2(10, 30), vec2(290, 30));
let sos = [1, 1, 1, 0, 2, 2, 2, 0, 1, 1, 1];
let m = art::morse_along(line, sos, #{ align: "fit" });
page.add(m.dots, RED_PEN).add(m.dashes, PEN);
let beads = art::morse_along(new_line(vec2(10, 80), vec2(290, 80)), sos, #{ dot: 10, draw: |m| if m.kind == "dot" { new_circle(m.position, 4) } else { new_rectangle(m.position, m.length, 8) } });
page.add(beads.dots, RED_PEN).add(beads.dashes, PEN);
```

![morse_along](images/morse_along.svg)

### `art::ribbons(trees, width, settings)`

Trees woven into ribbons that carry text. Each tree's edges are laid as ribbons: its longest path a trunk, and each other way out to a leaf a branch, leaving the ribbon it grows from smoothly, the two joined where they meet. Where ribbons cross, one passes over the other, over and under in turn along each ribbon as far as they all can; where three or more pile up in one place, each passes over or under the pile as a whole, those over on top. The ribbons are edged, with a rule inside each edge, and cut at their free ends; their widths vary a little along them, and their middles can wander off the trees' lines. Each tree's text runs along its ribbons, the trunk first, then each branch out from where it leaves, in the order they leave, only where nothing passes over it and clear of what does, so no text is ever under another ribbon. Glyphs are turned to the ribbon, centred between the rules, and spaced out on bends so they don't crowd on the inside; words are kept whole. Unless the type gives a glyph_scale, glyphs are as large as fits between the rules where the ribbon is narrowest, less the paragraph's clearance. Takes the type's glyphset, glyph_scale and glyph_tracking, the paragraph's layout (default words), angle, clearance, and the style. Gives an array, a map for each tree: lines, the edges and ends that show; rules, the rules that show; outline, the closed outline of each ribbon's band, hidden parts and all, to keep things off (avoid.add_region) or hatch; text, a canvas of the text; and unplaced, how many of its glyphs didn't fit. canvas.add(r, #{ lines, rules }) draws the parts. The same trees and seed weave the same way.

| argument | what it does | takes |
|---|---|---|
| `trees` | The trees to weave, each a map: points, vec2s; edges, [a, b] index pairs into the points, either way round, as spanning_tree gives them (a forest is woven as trees of its own); text, a string or markdown(text); and, each in place of the call's, width, style, type, paragraph and spans. | an array of maps. Fails if a tree's edges close a loop or name a point it hasn't. |
| `width` | How wide the ribbons are, edge to edge. | a positive number. |

| option | default | what it does | takes |
|---|---|---|---|
| `settings.ends` | "swallowtail" | How the free ends are cut: swallowtail, a notch leaving two tails; pointed, narrowing to a point; cut, straight across; claw, trailing on past the end into a point that veers off and hooks round to one side, like a claw or a fang, each its own way (from the seed): turning 70 to 195 degrees by its tip, more and more towards it. | one of those names. |
| `settings.end_depth` | 0.6 of the width for swallowtail, 0.8 for pointed, 3 for claw | How far back from the end the notch or the point reaches, at most a third of the ribbon; for a claw, how far it trails on past the end, each a quarter longer or shorter than this. | a number of at least 0. |
| `settings.width_variation` | 0.1 | How much the ribbons' widths vary, as a share of the width either way: they swell and narrow smoothly over a few widths. A branch sets off as wide as the ribbon it leaves is there. | a number from 0 to 0.5. |
| `settings.wander` | 0 | How far the ribbons' middles may wander off the trees' lines, either way, in bends the longer the further they wander. A branch sets off from where the ribbon it leaves has wandered to. | a number of at least 0. |
| `settings.seed` | one from the generator | How the widths vary, the middles wander and the claws turn: the same seed gives the same ribbons, without touching the script's generator; left out, the journal's generator picks one. | a whole number. |
| `settings.rule_inset` | a ninth of the width | How far inside each edge its rule runs. | a number of at least 0, less than half the width. |
| `settings.repeat` | false | Fills every stretch with the text over and over, rather than setting it once; then nothing is unplaced. | true or false. |
| `settings.upright` | true | Text reads right way up: the trunk's runs whichever way along it that does, a stretch that turns back on itself is set in pieces, and a branch heading leftward from where it leaves has its glyphs turned right round, its words reading right to left. False sets every ribbon's text along it the way it was laid. | true or false. |
| `settings.flip` | false | Swaps over and under at every crossing. | true or false. |
| `settings.avoid` | nothing | What glyphs keep clear of besides the ribbons over them (see Keeping Text Clear). | an avoidance tree, a path, a canvas, a glyph or image paint, or an array of any of these. |

```rhai render=ribbons
let woven = art::ribbons([
	#{ points: [vec2(20, 60), vec2(160, 20), vec2(300, 100), vec2(440, 40), vec2(580, 90), vec2(340, 190), vec2(480, 210)], edges: [[0, 1], [1, 2], [2, 3], [3, 4], [2, 5], [5, 6]], text: "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod", style: TEXT.style },
	#{ points: [vec2(30, 190), vec2(170, 130), vec2(260, 10), vec2(400, 150), vec2(560, 200)], edges: [[0, 1], [1, 2], [2, 3], [3, 4]], text: "tempor incididunt ut labore et dolore magna aliqua", style: RED_PEN },
], 28, #{ type: #{ glyphset: PLAIN }, seed: 3 });
page.add(woven[0], #{ lines: PEN, rules: PEN }).add(woven[0].text);
page.add(woven[1], #{ lines: RED_PEN, rules: RED_PEN }).add(woven[1].text);
```

![ribbons](images/ribbons.svg)

Claws, on ribbons that wander and change width:

```rhai render=ribbons_claws
let woven = art::ribbons([
	#{ points: [vec2(70, 70), vec2(220, 110), vec2(380, 60), vec2(530, 120), vec2(300, 200)], edges: [[0, 1], [1, 2], [2, 3], [2, 4]], text: "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore", style: TEXT.style },
	#{ points: [vec2(110, 200), vec2(250, 20), vec2(450, 200)], edges: [[0, 1], [1, 2]], text: "et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud", style: RED_PEN },
], 24, #{ type: #{ glyphset: PLAIN }, ends: "claw", wander: 10, width_variation: 0.3, seed: 5 });
page.add(woven[0], #{ lines: PEN, rules: PEN }).add(woven[0].text);
page.add(woven[1], #{ lines: RED_PEN, rules: RED_PEN }).add(woven[1].text);
```

![ribbons_claws](images/ribbons_claws.svg)

## Symbol Sets

A symbol set is a glyphset's glyphs as the symbols of a lock, and how each is drawn, so lock values reach the page without being turned into strings and glyphs by hand. A set is a file in symbolsets/ (see Symbol set files): simple, a glyphset's glyphs in a style, or scripted, each drawn by a script. Every text call takes `set.text(symbols)` where it takes a string, applying the same placing, jitter and paragraph options; what write_line, write_at, fit_text and art::spiral_text give for it is a symbolic.

### `symbol_set(name), symbol_set(name, options)`

The symbol set symbolsets/NAME.json or symbolsets/NAME.rhai describes, the journal's or the library's.

| argument | what it does | takes |
|---|---|---|
| `name` | Which file. | a symbol set's name (see Symbol Sets in The Library). |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | the file's defaults | A simple set's are its style's: size, its glyph scale, and color, its ink. A scripted set's are its options() as declared. | a map of option names to values like their defaults. |

### `symbol_set_names()`

The name of every symbol set, sorted, the journal's and the library's.

### `set.name, set.base, set.size`

Read only: its name; how many symbols it has (symbols are 0 to base - 1); the glyph scale it draws at.

### `set.names, set.associations`

Read only: each symbol's name, and what each stands for, in symbol order. A set of `symbols` (see Symbol set files) names its symbols and gives each its association, split at commas into a list (`"fire, the day"` is `["fire", "the day"]`); in any other set a symbol's name is its glyph's, "" for a blank, and its associations are []. What lib/clues calls symbols by.

```rhai
let signs = symbol_set("seven_signs");
signs.names[0];          // "sun"
signs.associations[0];   // ["beginning", "fire", "origin", "the day"]
```

### `set.lexicon`

Read only: what the set's file says of its symbols, as a Lexicon (see Value Kinds): its names, associations, and the relations its symbols state (see Symbol set files), each a fact with the word it's said in. A set without symbols has its glyphs' names and no relations. What a deduction lock steered by the set takes (steer: true), and what lexicon::evidence reads.

```rhai
let signs = symbol_set("seven_signs");   // mountain's relations are [["endures"]]
signs.lexicon.facts;   // [#{ fact: "stays", symbols: [2], word: "endures" }]
```

### `set.glyph(symbol), set.glyph(symbol, options)`

The glyph for a symbol, at the origin with scale set.size: the glyphset's first variant, as glyphset.glyph gives, remembering the symbol it stands for (glyph.symbol). A blank symbol is a blank glyph.

| argument | what it does | takes |
|---|---|---|
| `symbol` | Which symbol. | a whole number from 0 to base - 1. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.position` | the origin | As glyph.position. | as glyph.position. |
| `options.scale` | the set's size | As glyph.scale. | as glyph.scale. |
| `options.rotation` | 0 | As glyph.rotation. | as glyph.rotation. |
| `options.skew` | 0 | As glyph.skew. | as glyph.skew. |

### `set.glyphs(symbols)`

The glyphs for symbols, as set.glyph gives each: for placing by hand, or for canvas.add(glyphs, set).

| argument | what it does | takes |
|---|---|---|
| `symbols` | Which symbols. | a lock value of symbols, or an array of whole numbers, each from 0 to base - 1. |

### `glyph.symbol`

Read only: the symbol a glyph stands for, if a symbol set made it; (), for every glyph a glyphset makes.

### `canvas.add(glyph, set), canvas.add(glyphs, set)`

Adds what the set draws for glyphs made by its glyph and glyphs, each where it was placed: a simple set's in its style, a scripted set's as its script draws them. Returns the canvas.

| argument | what it does | takes |
|---|---|---|
| `glyph` | What to draw. | a glyph from set.glyph, or an array of them. |
| `set` | The set that made it. | a symbol set. |

```rhai render=symbol_set
let moons = symbol_set("moons");
let glyphs = moons.glyphs([0, 1, 2, 3, 4, 5, 6, 7]);
for (g, i) in glyphs { g.scale = 40.0; g.position = vec2(30 + i * 48, 30); }
page.add(glyphs, moons);
```

![symbol_set](images/symbol_set.svg)

### `set.text(symbols)`

Symbols of the set as text: what every text call (write_line, write_at, write_block, write_inside_path, fit_text, fill_with_text, art::spiral_text) takes where it takes a string. The set's own style, glyph scale and paragraph are what the call's settings are laid over; its glyphset is always the set's (one given is ignored), and spans are left out. A blank symbol breaks words where a space would. A scripted set's script draws each placed glyph after the call has placed them, each stroke in its own style unless the call gives one: a whole style is every stroke's instead, and a map of style settings is laid over each stroke's own (#{ color } recolours it all, keeping the script's pens' widths).

| argument | what it does | takes |
|---|---|---|
| `symbols` | Which symbols, in order. | a lock value of symbols, or an array of whole numbers, each from 0 to base - 1. |

What the calls give: write_line, write_at, fit_text and art::spiral_text a symbolic; write_block and write_inside_path their map with a symbolic as canvas (write_inside_path's rest is the symbols that didn't fit, as symbol text); fill_with_text an array of canvases. A layout's flows and scatter_notes can't take symbol text.

```rhai render=symbol_text
let priests = symbol_set("priests");
page.add(write_line(priests.text([0, 1, 2, 3, 4, 5, 6]), vec2(10, 40), #{}));
page.add(write_at(priests.text([8, 9]), vec2(150, 110), #{ turn: 0.4 }));
```

![symbol_text](images/symbol_text.svg)

```rhai render=symbol_text_styled
let moons = symbol_set("moons", #{ ink: INK });
page.add(write_line(moons.text([1, 2, 3]), vec2(10, 40), #{ type: #{ glyph_scale: 50.0, glyph_tracking: 0.5 } }));
page.add(write_line(moons.text([1, 2, 3]), vec2(10, 110), #{ type: #{ glyph_scale: 50.0, glyph_tracking: 0.5 }, style: #{ color: RED } }));
```

![symbol_text_styled](images/symbol_text_styled.svg)

### `symbolic.symbols, symbolic.symbol_set`

A symbolic is what the text calls give for symbol text: a canvas in every respect (add, move, bounds, page.add, avoidance trees, commit_to_editor), which remembers the symbols and set it was drawn from. Both are properties, which can be read and set: setting one draws it again, the same call from the generator as it stood, the moves made since (translate_by, scale_by, rotate_around) made again, and size_to fitting what's drawn again to the box it was sized to; strokes added to it afterwards stay as they are, and the rest of the script draws as it would without. symbol_set can be set to a symbol set or its name; the symbols must be below the set's base. A canvas a symbolic is added to holds it from then on, as its own copy: the visual editor changes the symbols and set of every symbolic a committed canvas holds, through commit_to_editor, which applies edits/ENTRY.json's symbolics key at the call.

| argument | what it does | takes |
|---|---|---|
| `symbols` | The symbols it's drawn as. | an array of whole numbers, each from 0 to base - 1. |
| `symbol_set` | The set they're of. | a symbol set, or its name. |

```rhai render=symbolic
let marks = symbol_set("dread_stars");
let mark = write_at(marks.text([0]), vec2(60, 60), #{ type: #{ glyph_scale: 90.0 } });
mark.symbols = [3];
page.add(mark);
```

![symbolic](images/symbolic.svg)

## Books

A book numbers pages in order and names them for their number and section, so their files sort in order, and keeps a contents of where each section starts. How a page looks, its running head and folio, is the journal's.

### `new_book(), new_book(options)`

An empty book.

| option | default | what it does | takes |
|---|---|---|---|
| `options.first` | 1 | As book.first. | as book.first. |

### `book.first = n`

The number the first page gets: 3, say, after a title page and a contents.

| argument | what it does | takes |
|---|---|---|
| `n` | The number. | a whole number; set before any page is added. |

### `book.add(section, page), book.add(section, pages)`

Adds a page, or pages in order, to a section, each named NN_SECTION: its number, two digits at least, and the section with spaces made underscores. Gives the (first) page's number.

| argument | what it does | takes |
|---|---|---|
| `section` | The section, as the contents lists it. | a string; a new section starts whenever it changes. |
| `page`, `pages` | What to add. | a page, or an array of pages such as typeset or split gives. |

### `book.next`

Read only: the number the next page added gets, for its folio.

### `book.pages`

Read only: the pages, in order, to add to journal_entry.

### `book.contents`

Read only: each section and its first page's number, [[section, number], ...].

### `roman(n)`

n in lowercase roman numerals, for folios: roman(14) is xiv.

| argument | what it does | takes |
|---|---|---|
| `n` | The number. | a whole number from 1 to 3999. |

### `escape_markdown(text)`

The text with markdown's marks escaped, so markdown(escape_markdown(text)) sets it as it is.

| argument | what it does | takes |
|---|---|---|
| `text` | The text. | a string. |

## Page Layouts

A layout describes pages as trees of flexbox boxes, and typeset pours text, art and ornaments into their slots, chaining text through columns and pages until it runs out. Typeset pages are named NAME_N and are exactly the layout's size; they split and go into PDFs like any page.

### `layout(name), layout(name, options)`

Loads a layout file, which defines page(n, info) and optionally options(), page_size(o) and example(); see Lock, Illustration, Layout and Style Files.

| argument | what it does | takes |
|---|---|---|
| `name` | Which file: layouts/NAME.rhai, the journal's or the library's. | a layout file's name without .rhai: no slashes, not starting with a dot. |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | the file's defaults | Its options, which its pages see as info.options and page_size(o) as o. | a map of names its options() gives to values like their defaults: a whole number is fine for a number. |

### `new_layout(name, Fn(page_function))`

A layout from a function in the script.

| argument | what it does | takes |
|---|---|---|
| `name` | The layout's name, which its typeset pages are named after unless typeset says otherwise. | a string of letters, digits, underscores, hyphens and dots, not starting with a dot. |
| `page_function` | Gives each page's tree of boxes, given a page number and info, as a layout file's page(n, info) does. | a function pointer: Fn with the script function's name, as a string. |

### `layout.name`

Read only: the layout's name.

### `layout.typeset(options)`

Typesets pages until every flow and its notes have run out, giving them as an array. Fails, naming the flows, if a page sets none of what's left, or if text is left after max_pages.

| option | default | what it does | takes |
|---|---|---|---|
| `options.flows` | none | The text slots set, by flow name. A blank line starts a paragraph, and a line break breaks a line. | a map of names to strings or markdown(text). |
| `options.roles` | none | How each kind of text and stroke looks, by role name (see Roles). | a map of names to roles. |
| `options.art` | none | What figure and band slots draw, by name. | a map of names to canvases (drawn in their own styles), paths or glyphs (drawn in the slot's role style), or functions given the box, #{ x, y, width, height, center }, and giving a canvas or path, drawn as it comes. |
| `options.name` | the layout's name | What the pages are named after: NAME_0, NAME_1, and on. | a string of letters, digits, underscores, hyphens and dots, not starting with a dot. |
| `options.width` | the layout file's page_size() | The page width. Needed if the layout gives none. | a positive number. |
| `options.height` | the layout file's page_size() | The page height. Needed if the layout gives none. | a positive number. |
| `options.max_pages` | 200 | The most pages to set before failing. | a whole number of at least 1. |

Boxes. Every box takes an options map, which can be left out: its flex style, flex, and for slots (every box but rows and columns) the role it takes and a style, type, paragraph or spans of its own, each whole or a map of settings over its role's.

### `row(children), row(children, options)`

Lays out boxes across.

| argument | what it does | takes |
|---|---|---|
| `children` | The boxes it lays out, left to right. | an array of boxes: rows, columns, flows and the rest. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.flex` | none | How the row is laid out, and where it sits (see Flex styles). | a flex style, or a map of flex settings, container settings among them. |

### `column(children), column(children, options)`

Lays out boxes down.

| argument | what it does | takes |
|---|---|---|
| `children` | The boxes it lays out, top to bottom. | an array of boxes. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.flex` | none | How the column is laid out, and where it sits (see Flex styles). | a flex style, or a map of flex settings. |

### `flow(name), flow(name, options)`

A slot for text from a flow; what doesn't fit goes on in the next slot of the same name, then on the next page. Its role, unless options say one, is the flow's name.

| argument | what it does | takes |
|---|---|---|
| `name` | Which flow it sets. | a name in typeset's flows. |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | none | Its flex style and slot settings (see Flex styles and Slots). | a map. |
| `options.filler` | none | Art to end the slot in where its flow runs out short of the slot's foot: drawn in the room under the last line (or the whole slot, if none of the flow reaches it), fitted whole, or tiled. A name is the art's name; a map gives art, the name, required; gap, the room kept under the text, the glyph size; min, the least height worth filling, twice the glyph size; and tile, how many copies go across, 0 (the default) to fit one whole, the copies in whole rows up from the slot's foot. It's drawn in the role named after the art, as a figure is. | an art's name, or a map of art, gap and min (numbers of at least 0) and tile (a whole number from 0 to 100). |

### `notes(name), notes(name, options)`

A slot for the notes of a flow given as markdown with `[^label]` notes: each a paragraph starting with its marker, as far as the flow has been set, a note only once its marker has been. Notes slots are set after the page's flows, so one under a column has the notes of the markers set above it (footnotes) and one beside it side notes; what doesn't fit goes on in the next notes slot of that flow, on the next page. Its role, unless options say one, is notes. A flow's notes count as text left until they're set, so a layout whose flow has notes needs a notes slot for it; info.notes says how many characters of them are left.

| argument | what it does | takes |
|---|---|---|
| `name` | Whose notes it sets. | a name in typeset's flows. |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | none | Its flex style and slot settings (see Flex styles and Slots). | a map. |

### `label(text), label(text, options)`

Fixed text, such as a page number, in the role label unless options say another.

| argument | what it does | takes |
|---|---|---|
| `text` | The text it sets. | a string. |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | none | Its flex style and slot settings. | a map. |

### `initial(name), initial(name, options)`

A drop cap: the next letter of a flow, filling its box, in the role initial unless options say another; that role needs a glyphset but no glyph scale. Placed absolutely in a column with the flow's slot, the text wraps round it.

| argument | what it does | takes |
|---|---|---|
| `name` | The flow whose next letter it draws. | a name in typeset's flows. |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | none | Its flex style and slot settings. | a map. |
| `options.filigree` | false | A manuscript initial's pen-work, all left of the letter: a fine wavy bar down the margin strung with beads, a rosette at each end, and sprigs curling in to the letter. | true, or #{ length, style }: how far down the bar runs from the box's top (default three times the box's height), and what it's drawn in, a style or a map of style settings over the letter's (default the letter's). |
| `options.boxed` | false | A frame round the box, with a crown of knobbed bars standing on it; text wraps round both. | true, or #{ crown, style }: how many bars (0 to 40, default 0), and what it's drawn in, as filigree's. |

### `figure(name), figure(name, options)`

Art, fitted into the box, keeping its proportions, centred. A path or glyph is drawn in its role's style (the art's name unless options say another), or default_style() without one.

| argument | what it does | takes |
|---|---|---|
| `name` | Which art it draws. | a name in typeset's art. |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | none | Its flex style and slot settings. | a map. |

### `band(name), band(name, options)`

Art repeated along the box as an ornamental strip, each copy scaled to the band's breadth and turned to run along it (or by its flex style's turn).

| argument | what it does | takes |
|---|---|---|
| `name` | Which art it repeats. | a name in typeset's art. |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | none | Its flex style and slot settings. | a map. |

### `rule(), rule(options)`

A line along the middle of the box, the long way, in the role rule's style unless options say another role.

| option | default | what it does | takes |
|---|---|---|---|
| `options` | none | Its flex style and slot settings. | a map. |
| `options.kind` | line | What it draws along the box, scaled to its breadth: a line; two, a third of the breadth either side of the middle; a wave as deep as a third of the breadth, whole waves along; or a line broken at its middle by a lozenge between two dots. | line, double, wave or ornament. |

### `spacer(), spacer(options)`

Nothing: room.

| option | default | what it does | takes |
|---|---|---|---|
| `options.flex` | none | Its flex style. | a flex style, or a map of flex settings. |

A page function gets n (from 0) and info: #{ flows, notes, art, width, height }, flows saying how many characters of each are left, notes how many of each flow's notes (flows with notes only), and art which art was given, so a layout can change as the text runs out.

### `new_flex_style(), new_flex_style(options)`

A flex style: how a box is sized and placed, and lays out its children. Its settings are the options below, each also a property, flex.KEY = value, checked as the option is. Lengths are canvas units, a percentage of the parent as N%, or auto.

| option | default | what it does | takes |
|---|---|---|---|
| `options.width`, `options.height` | auto | The box's size; left out, a flow or label is sized to its text. | a length. |
| `options.min_width`, `options.min_height`, `options.max_width`, `options.max_height` | none | Limits on its size. | a length. |
| `options.grow` | 0 | How much of its parent's spare room it takes, shared out among its siblings by this; a box that grows with no size of its own grows from nothing. | a number of at least 0. |
| `options.shrink` | 1 | How much it gives up when its parent is too small, shared out likewise. | a number of at least 0. |
| `options.basis` | auto | Its size along its parent before growing and shrinking. | a length. |
| `options.margin` | 0 | Room outside it. | one length, [vertical, horizontal], [top, horizontal, bottom], [top, right, bottom, left] or #{ top, right, bottom, left }. |
| `options.padding` | 0 | Room inside it, round its children or what it draws. | as margin. |
| `options.position` | relative | Whether it's in its parent's flow. | relative, or absolute: out of the flow, placed by top, left, right and bottom, with text in its parent wrapping round it. |
| `options.top`, `options.left`, `options.right`, `options.bottom` | none | Where an absolute box sits, from its parent's edges. | a length. |
| `options.aspect` | none | Its width over its height. | a number of at least 0. |
| `options.align_self` | auto | Where it sits across its parent, over the parent's align. | auto, start, end, center or stretch. |
| `options.border` | none | What outlines the box. | a style, a map of style settings over default_style(), or a role's name (for layout files, which can't see the journal's styles): that role's style. |
| `options.gap` | 0 | Rows and columns only: room between children. | a number of at least 0. |
| `options.justify` | start | Rows and columns only: where children sit along it. | start, end, center, space_between, space_around or space_evenly. |
| `options.align` | stretch | Rows and columns only: where children sit across it. | start, end, center or stretch. |
| `options.align_content` | stretch | Rows and columns only: how lines of wrapped children share room across it. | start, end, center, stretch, space_between or space_around. |
| `options.wrap` | false | Rows and columns only: whether children wrap onto more lines. | true or false. |
| `options.text_wrap` | box when absolute, none otherwise | Slots only: what text wrapping round it keeps clear of. | box (its box), hull (the outline of what it draws) or none. |
| `options.turn` | following the band | Bands only: turns each copy this far instead; by default it's turned a quarter when the art runs the other way from the band. | a number, in radians. |

### `flex_style.width, .height, .min_width, .min_height, .max_width, .max_height, .grow, .shrink, .basis, .margin, .padding, .position, .top, .left, .right, .bottom, .aspect, .align_self, .border, .gap, .justify, .align, .align_content, .wrap, .text_wrap, .turn = value`

A flex style's settings as properties: each as new_flex_style takes it.

| argument | what it does | takes |
|---|---|---|
| `value` | The setting's value. | as the option takes it. |

Slots: the keys of a slot's options, besides flex.

| key | default | what it does | takes |
|---|---|---|---|
| `role` | named after the slot | The role it takes: by default its flow's or art's name, or label, initial or rule. | a role's name, in typeset's roles. |
| `style`, `type`, `paragraph` | the role's | Its own, over its role's. | a style, type style or paragraph style, or a map of their settings over the role's. |
| `spans` | the role's | Named spans of its own, over its role's (see Marked-Up Text). | a map of names to spans. |

Roles: the keys of each role in typeset's roles. Flows and labels need a type with a glyphset and glyph scale; initials a glyphset; rules, borders and art draw in the style.

| key | default | what it does | takes |
|---|---|---|---|
| `style` | default_style() | What the role's text and strokes are drawn in, and the hand that sets its glyphs. | a style, or a map of style settings over default_style(). |
| `type` | none | The role's glyphset, glyph scale and shaping (see Text). | a type style, or a map of type settings. |
| `paragraph` | the defaults | How the role's lines are built and set (see Text): line_height, align, valign, indent, paragraph_gap, fit, clearance, line_start_jitter, line_gap_jitter, split_words, split_padding and break_words. | a paragraph style, or a map of paragraph settings. |
| `spans` | em and strong as Marked-Up Text says | The role's named spans. | a map of names to spans. |

## Marked-Up Text

### `markdown(text), markdown(text, options)`

Text styled as it's set, for a layout's flows and every text call, wherever they take a string: write_line, write_block, write_inside_path, path.fill_with_text, path.fit_text, art::spiral_text and canvas.scatter_notes. Spans nest, each changing what it's in; a text call's settings.spans names spans as a role's spans do. Plain text draws as it always has.

| argument | what it does | takes |
|---|---|---|
| `text` | The text, with its marks: `*emphasis*` or `_emphasis_` is the span em; `**strong**` or `__strong__` the span strong; `~~text~~` the span struck; `[text]{settings}` is set with settings of its own: span names, and key: value pairs, separated by commas, a key alone meaning true. A word alone is a setting if it's one, and a span's name otherwise; the spans named are applied first, then the settings. `[^label]` marks a note, written as its number in the span note (see below). A backslash writes a mark as it is. | a string. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.spans` | none | Named spans of the text's own, over its role's. | a map of names to spans. |
| `options.note_number` | # | How a note's number is written, in its marker and before its note, # standing for it. | a string with a #, as "(#)". |

```rhai render=markdown
let warn = #{ warn: #{ style: #{ color: RED, passes: 2, pass_end_jitter: 1.2 } } };
page.add(write_block(markdown("Lorem _ipsum_ **dolor** [sit]{color: #9b2318} [amet]{underline}, ~~consectetur~~ [adipiscing]{warn} elit."), vec2(0, 0), 600, #{
	style: TEXT.style, type: TEXT.type, spans: warn,
}).canvas);
```

![markdown](images/markdown.svg)

A span: a style and a type, each whole or a map of settings over the text it's in. em is by default #{ type: #{ italic: true } }, strong #{ style: #{ passes: 2, pass_end_jitter: 1.3 } }: gone over twice, a little astray, and struck #{ type: #{ strike: true } }: a line through; struck: #{ type: #{ strike: scribble } } scribbles out what `~~` marks.

| key | default | what it does | takes |
|---|---|---|---|
| `style` | the text's | What it's drawn in. | a style, or a map of style settings. |
| `type` | the text's | How it's set: a glyph_scale_factor multiplies the size of the text round it, and underline and strike draw lines under and through it. | a type style, or a map of type settings. |

Settings in a span's braces are a style's and a type's: color, passes, pass_end_jitter and the rest; italic, skew, glyph_scale_factor, glyph_outline_gap, space_width, small_caps, raise, underline and strike. Lines take true, false (none, inside text that has them), a number of lines, or {count, spacing, style}, the style in braces too; a strike also takes kind, or a kind's name alone: `[text]{strike: blot}`.

Notes. A note is a paragraph of its own anywhere in the text, starting `[^label]:` at the start of a line and running to the next blank line, marked up as the text is (but with no notes of its own); it's taken out of the text, and its marker, `[^label]`, is written where it's marked, the notes numbered from 1 in the order their markers first come. A marker of no note, a note with no marker, or a note written twice, is an error. The marker is the span note: by default small and raised, #{ type: #{ glyph_scale_factor: 0.6, raise: 0.45 } }. A page layout sets the notes in a notes(name) slot, each starting with its marker; other text calls write the markers and leave the notes out.

## Locks

Locks encipher text for a journal to draw. A chain is lock types wired together, each from a lock file in locks/; running it locks the text, and unlock recovers it. Locks and their values are named ID.NAME: the id a lock was added under, and the name its lock file gives the value. Wherever a call takes a value's name (connect, set_input, run, unlock, get, text), NAME alone will do when only one lock in the chain has a value of that name, so a chain of one lock can call its values by their own names: `new_lock("key").add("b", "book_cipher").run(#{ plain_text: symbols(27, "LAKE"), book: text }).get("references")`. When two locks have one, NAME alone is an error saying which, and ID.NAME is needed.

### `new_lock(name)`

An empty lock chain. The chain is checked after every change, so a mistake fails at the line that made it.

| argument | what it does | takes |
|---|---|---|
| `name` | The chain's name, for messages. | a string. |

### `chain(name), chain(name, options)`

The chain a chain file, chains/NAME.rhai, describes: its locks added, wired and given their fixed values, and its illustrations attached and wired, as new_lock and its calls would build it, so its values are named ID.NAME and more can be added or attached. The web editor's lock editor makes chain files, and as it edits one, journals using it follow along.

| argument | what it does | takes |
|---|---|---|
| `name` | Which chain file: chains/NAME.rhai, the journal's or the library's. | a chain file's name (see Lock, Illustration, Layout and Style Files). |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | the chain file's defaults | Its options, as its options() declares them. | a map of its option names to values, each required unless it has a default. |

### `lock.add(id, lock_type), lock.add(id, lock_type, options)`

Adds a lock to the chain. Returns the chain.

| argument | what it does | takes |
|---|---|---|
| `id` | The lock's name in the chain, as in ID.NAME. | a string, not empty, with no dot, that no other lock in the chain has. |
| `lock_type` | Which lock file: locks/TYPE.rhai, the journal's or the library's. | a lock type's name (see Lock types). |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | none | The type's options. | a map of the type's option names to values: each required unless the type gives it a default. |

### `lock.connect(from, to)`

Wires one lock's output to another's input, or a value of the chain to an attached illustration's input. Returns the chain.

| argument | what it does | takes |
|---|---|---|
| `from` | The output, or for an illustration any value of the chain. | ID.NAME of a lock's output, or NAME if only one lock has an output of that name; for an illustration, ID.NAME of any lock's input or output. |
| `to` | The input it feeds. | ID.NAME of an input not already wired (or NAME, if only one lock has an input of that name), of the output's type (or Any), making no loop; or ID.NAME of an illustration's input, of the value's type, not already wired. An illustration's wire leaves the chain as it was: the value is still an output, or still needs its input. |

### `lock.set_input(input, value)`

Fixes an input, so running doesn't need it. Returns the chain.

| argument | what it does | takes |
|---|---|---|
| `input` | The input. | ID.NAME of an input not wired to an output, or NAME if only one such input has that name. |
| `value` | Its value. | a lock value of the input's type, as symbols(27, TEXT) gives, a string for a String input, or a value kind's data, as huffman::code gives (checked against the kind's shape). |

### `lock.attach(id, illustration), lock.attach(id, illustration, options)`

Attaches an illustration, an illustrations/TYPE.rhai file drawing the values wired to its inputs with lock.connect as canvases, which result.canvases gives. It runs in the journal's engine, not the lock's: locking and unlocking never see it. Returns the chain.

| argument | what it does | takes |
|---|---|---|
| `id` | The illustration's name in the chain, as in ID.NAME for its inputs. | a string, not empty, with no dot, that no lock or illustration in the chain has. |
| `illustration` | Which illustration file: illustrations/TYPE.rhai, the journal's or the library's. | an illustration type's name (see Illustrations). |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | the illustration's defaults | Its options. | a map of names its options() gives to values like their defaults: a whole number is fine for a number. |

### `lock.source(id, kind, name), lock.source(id, kind, name, options)`

Adds a source: a journal file the chain draws on, its value at port ID.value, which lock.connect wires as a lock's output is. Content is data, so it can feed a lock's input (its value fixed there) or an illustration's, and so is a lexicon, a symbol set file's set.lexicon (a JSON set's only), typed Lexicon, for a steered deduction lock's lexicon input; a style, glyphset, layout or symbol set only an illustration's, at an input typed TextStyle, Glyphset, Layout or SymbolSet, made when the illustration draws (text_style(name, options), glyphset(name), layout(name, options), symbol_set(name, options)). Returns the chain.

| argument | what it does | takes |
|---|---|---|
| `id` | Its name in the chain. | a string, not empty, with no dot, that no lock, illustration or source in the chain has. |
| `kind` | What it draws on. | content, style, glyphset, layout, symbolset or lexicon. |
| `name` | Which file. | a content, text style, glyphset, layout or symbol set name (a lexicon's is its symbol set's). |

| option | default | what it does | takes |
|---|---|---|---|
| `options.options` | the file's defaults | A style's, layout's or symbol set's options. | a map. |
| `options.base` | none | Content only: text content (.txt, .md) as symbols in this base, what doesn't fit dropped; without it, text is a String. A .json content file's symbols are in its own base; a .graph file is a Graph, and takes none. | a whole number from 2 to 27. |

### `lock.illustrations()`

Every illustration attached, a chain file's included: #{ ID: illustration type }.

### `lock.inputs()`

The inputs still needing a value when it's run: #{ NAME: type }.

### `lock.outputs()`

The chain's final outputs: #{ NAME: type }.

### `lock.run(), lock.run(inputs)`

Runs the chain: a lock result of its outputs.

| option | default | what it does | takes |
|---|---|---|---|
| `inputs` | none, for a chain whose inputs are all set | A value for every open input. | a map of the names lock.inputs() gives (or NAME alone, if only one open input has that name) to lock values of their types, strings for String inputs, or value kinds' data. |

### `lock.unlock(result)`

Recovers the inputs from a run's result: a lock result.

| argument | what it does | takes |
|---|---|---|
| `result` | What running the chain gave. | a lock result, from run. |

### `lock.unlock(outputs)`

Recovers the inputs from outputs given by hand: a lock result.

| argument | what it does | takes |
|---|---|---|
| `outputs` | The chain's outputs. | a map of the names lock.outputs() gives (or NAME alone, if only one output has that name) to lock values, strings or value kinds' data. |

### `result.get(name)`

One value, as a lock value.

| argument | what it does | takes |
|---|---|---|
| `name` | Which value. | one of the result's names, as values() lists them, or NAME alone if only one of them ends in it. |

### `result.text(name)`

One value as text.

| argument | what it does | takes |
|---|---|---|
| `name` | Which value. | one of the result's names, or NAME alone if only one of them ends in it: symbols or a string. |

### `result.values()`

Every value: #{ NAME: lock value }.

### `result.trace()`

Every value computed along the way, intermediate ones included.

### `result.canvases(id)`

What an attached illustration draws of this result's values: an array of canvases, one or more, to add to pages.

| argument | what it does | takes |
|---|---|---|
| `id` | Which illustration. | an id lock.illustrations() gives, every input of it connected. |

### `result.solution(id)`

How a reader works out the deduction lock `id` (one whose file defines solution, as affine_law does) from what this result shows: what its solution(o, inputs, outputs) gives for that part's values, from a run's result or an unlock's. #{ steps, hints, effort }: steps an array of #{ rule, text }, in order; hints, strings from the vaguest to the answer itself; effort a map of whole numbers, at least candidates (the answers a reader weighs), facts (the evidence used), largest_number (the largest worked by hand) and tables (to draw up). journalbuild --answers writes these out. An error for an id that isn't one of the chain's locks, or a lock that isn't a deduction lock.

| argument | what it does | takes |
|---|---|---|
| `id` | Which lock of the chain. | a lock's id, as lock.add gave it. |

```rhai
let result = new_lock("lamps").add("law", "affine_law", #{ base: 27, key: [5, 8] }).run(#{ plain_text: symbols(27, "HELLO") });
let s = result.solution("law");
s.hints[4];                 // "The law takes x to 5x + 8, mod 27."
s.effort.largest_number;
```

### `illustration(name), illustration(name, options)`

An illustration file, illustrations/TYPE.rhai, on its own, with no chain: illustration.run draws it. It runs in the journal's engine, so entries and layout, style and illustration files can call this, and lock and chain files can't.

| argument | what it does | takes |
|---|---|---|
| `name` | Which illustration file: illustrations/TYPE.rhai, the journal's or the library's. | an illustration type's name (see Illustrations). |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | the illustration's defaults | Its options. | a map of names its options() gives to values like their defaults: a whole number is fine for a number. |

```rhai render=illustration
page.add(illustration("symbol_ring", #{ base: 7, step: 3, size: 300.0 }).run()[0]);
```

![illustration](images/illustration.svg)

### `illustration.inputs()`

The values it draws, with the options illustration(name, options) gave it: #{ NAME: type }.

### `illustration.run(), illustration.run(inputs), illustration.run(inputs, options)`

Draws it: an array of canvases, one or more, to add to pages, as result.canvases gives.

| option | default | what it does | takes |
|---|---|---|---|
| `inputs` | none, for an illustration whose inputs all have fallbacks | The values it draws. An input left out takes its fallbacks(o); one with no fallback must be given. | a map of its input names to values of their types: lock values, as symbols(27, TEXT) or result.get(name) gives; values as lock files write them, symbols as arrays of whole numbers and value kinds' data as maps; strings for String inputs; and text_style(name), glyphset(name) or layout(name) for TextStyle, Glyphset or Layout inputs. |
| `options` | none | Options for this run alone, over what illustration(name, options) gave. The inputs it takes follow them. | a map of names its options() gives to values like their defaults: a whole number is fine for a number. |

### `symbols(base, text), symbols(base, text, options)`

Text as a lock value of symbols in a base.

| argument | what it does | takes |
|---|---|---|
| `base` | Which symbols: 10 is digits; 27 is space (0) and A to Z (1 to 26); other bases the first base letters, A being 0. | a whole number from 2 to 27. |
| `text` | The text. | a string of the base's symbols, letters in any case. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.lenient` | false | Makes any text fit: in capitals, characters the base hasn't dropped, and runs of spaces and dashes one space where the base has one (not at either end). | true or false. |

### `value.symbols()`

The value's symbols, as an array of whole numbers. Fails for values that aren't symbols.

### `value.text()`

The value as text, for symbols and strings.

### `value.base`

Read only: the base of a value of symbols.

### `value.value()`

The value as lock files see it: symbols as an array of whole numbers, a value kind's (a maze, a code, a star chart) as its map of plain data.

### `value.type_name`

Read only: the value's type, such as Base27Symbol, Maze or StarChart.

### `value.maze()`

A maze output's data, a Maze map, for maze.cells() and maze.path(). Fails for values that aren't mazes.

### `value.sketch()`

A value kind's default drawing, as art::sketch draws its data. Fails for values that aren't a value kind's, or whose kind has no sketch.

### `value.to_string(), value.to_debug()`

The value as text, for print and debug.

### `new_maze(width, height), new_maze(width, height, options)`

A maze of width by height nodes, in a grid of 2w - 1 by 2h - 1 cells, as a Maze value (see Value Kinds). Its corridors depend only on the seed and size; its cells hold random symbols from 0 to 26, from the seed.

| argument | what it does | takes |
|---|---|---|
| `width` | How many nodes across. | a whole number of at least 1. |
| `height` | How many nodes down. | a whole number of at least 1. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Which maze. | a whole number. |
| `options.strategy` | LeftHanded | The order its cells are walked in. | LeftHanded or RightHanded. |

```rhai render=maze
page.add(new_maze(8, 3, #{ seed: 4 }).path().scale_by(vec2(30, 30)), PEN);
```

![maze](images/maze.svg)

### `maze.width, maze.height`

Its grid size in cells, passages included: fields of its data.

### `maze.cells()`

Every cell in walking order, the order a lock writes its text: #{ x, y, step, symbol }. Nodes are at even coordinates, passages between them.

### `maze.fill(symbols)`

Writes symbols into the cells in walking order, and 0 into any left over: its symbols field, rewritten.

| argument | what it does | takes |
|---|---|---|
| `symbols` | What to write. | an array of whole numbers of at least 0, no more of them than the maze has cells. |

### `maze.path()`

A path along its corridors, in grid units, walked in the same order.

Lock types: the files in locks/, with the options lock.add gives them and the values they take and give.

| key | what it does | takes |
|---|---|---|
| `doublering` | The 26 letters in two rings of 13, each swapping with the one across; locking and unlocking are the same. Takes plain_text, gives cipher_text, both base 26. | options: canonical_order (required), the rings: a string of the 26 letters, each once. |
| `huffman_encode` | Text rewritten from input_base to output_base by the Huffman code its own symbols build, as huffman::code(plain_text, input_base, output_base) builds it. Takes plain_text (in input_base); gives cipher_text (in output_base) and code, a HuffmanCode: the key, which unlocking reads the cipher text back with and an art node such as star_chart can show. | options: input_base and output_base (required), whole numbers from 2 to 27; smoothing (optional, default 1), a whole number of at least 0, how many times every symbol counts besides its uses, as huffman::code takes it. |
| `huffman_apply` | Text rewritten from input_base to output_base by a Huffman code given as its tree, a HuffmanCode: one huffman_encode gives, or huffman::code builds from a corpus, so a message can be locked with another text's code. Takes plain_text (in input_base) and code; gives cipher_text (in output_base) and code, passed through: the key, which unlocking reads the cipher text back with. | options: input_base and output_base (required), whole numbers from 2 to 27, the code's own. |
| `huffman` | A Huffman code built from a corpus: symbols common in it get short codes, rare ones long, rewriting text from input_base to output_base. Ties go to the lower symbol, so a corpus always gives the same code. Takes corpus and plain_text, both in input_base; gives cipher_text, in output_base, and corpus, which unlocking rebuilds the code from. | options: input_base and output_base (required), whole numbers from 2 to 27; smoothing (optional, default 1), a whole number of at least 0, how many times every symbol counts besides its uses in the corpus. With smoothing 0, a symbol the corpus lacks has no code, and locking text with one fails. |
| `keyed_doublering` | A doublering whose order is an input. Takes plain_text and base_ordering, gives cipher_text and base_ordering, in the base. | options: base (required), an even whole number. |
| `maze_lock` | The text written into a square maze's cells, one symbol each, in walking order, the maze laid out by the seed. Takes maze_text (in input_base) and random_seed (base 10); gives generated_maze, random_seed and text_length. | options: input_base (required), a whole number from 2 to 27; strategy (optional, default LeftHanded), LeftHanded or RightHanded. |
| `rail_fence` | The text written in a zigzag, down and up across rails rails, then read off rail by rail; offset starts the zigzag that many places along. Takes plain_text, gives cipher_text, in the base. | options: base (required), a whole number from 2 to 27; rails (default 3), a whole number of at least 2; offset (default 0), a whole number of at least 0. |
| `columnar_transposition` | The text written in rows under the key, a column to each of the key's symbols, then read off column by column, the columns in the order of their key symbols (alike, leftmost first). Takes plain_text and key, gives cipher_text and key. | options: base (required), a whole number from 2 to 27; key_base (default 27), a whole number from 2 to 27. |
| `book_cipher` | Each letter written as where to find it in a book the reader holds: WORD.LETTER, the word counted from the book's first and the letter from the word's first, or with mode initial a word's number alone, standing for its first letter; a space is /. A letter the book holds more than once takes any of its places, picked by the seed; one it doesn't hold is an error naming it. Takes plain_text (base 26 or 27) and book, a String; gives references, a String, and book. | options: base (default 27), 26 or 27; mode (default letter), letter or initial; seed (default 0), a whole number. |
| `circular_maze_lock` | The text hidden along the one way through a circular maze, a symbol to a cell from the entrance in to the heart, every other cell given a symbol picked from the text's, to mislead; as many rings as the way needs, at least rings. Takes text; gives circular maze, a CircularMaze (plain data: base, sectors, entrance, heart, inward, clockwise, symbols; the circular maze illustration draws it), and text_length. | options: base (required), a whole number from 2 to 27; seed (default 0), a whole number; rings (default 4), a whole number from 2 to 16. |
| `steiner_triples` | Each letter written as points of the Steiner triple system S(2, 3, 13), whose 26 triples are the 26 letters: with points 2 two of its triple's three points, all three with 3, which two and in what order picked by the seed; a space is one point over again. Takes plain_text (base 26 or 27), gives points, in base 13. | options: base (default 27), 26 or 27; points (default 2), 2 or 3; seed (default 0), a whole number. |
| `steiner_cipher` | A cipher of thirteen symbols by the Steiner triple system: each symbol and the key's symbol under it, the key repeating, are two points of a triple, and the cipher's symbol is the third; a symbol under itself stays as it is. Locking the cipher text with the same key gives the plain text back. Takes plain_text and key, gives cipher_text and key, all base 13. | none. |
| `star_alignment` | The month some wandering stars next stand in one line, hidden in sightings of where each stood on earlier nights, in a 13-month calendar: each star circles an orbit of its own, a house a month, and the alignment is where every orbit has its first house (the Chinese remainder theorem). A date is a number in base 13: its year's digits, then its month, 0 to 12. Takes alignment, in base 13; gives sightings, #{ periods, sightings: [#{ date, houses }] }, each sighting a year (apart) after the last, the house each star stood in, 0 its first. Unlocking reckons the alignment from the last sighting and checks the others agree. Periods of 13 or a multiple are refused. | options: periods (default [5, 7, 8]), 3 to 5 whole numbers from 2 to 24; sightings (default 2), a whole number from 1 to 12; apart (default 13), months between sightings; seed (default 0), which night before the alignment the last sighting is. |
| `affine_law` | A deduction lock: a text rewritten by one law over its symbols, x to a·x + b counting round the base, and what the page shows is evidence of the law's workings, never the law (evidence::choose picks the fewest facts that leave it the only law of its family that fits, plus spare). Takes plain_text; gives cipher_text and evidence, an Evidence. Unlocking finds the law from the evidence alone and undoes it, failing unless exactly one law fits; its candidates and solution say how (result.solution). With steer, it also takes lexicon, a Lexicon (a lexicon source), and passes it through: only laws keeping every maps, stays and swaps relation it states are picked, those facts count as known (evidence::choose's known), and the page needn't show them; an error when no law of the family keeps them. | options: base (required), a whole number from 2 to 27; law (default affine): shift (x + b), multiply (a·x) or affine; key (default [], one picked by seed): [a, b], a sharing no factor with the base, not [1, 0]; seed (default 0), which law and which facts; kinds (default ["maps"]), the facts the page may show: maps, stays, swaps, returns; spare (default 0), facts beyond the fewest; steer (default false). Multiply in base 2 is refused. |
| `operation_table` | A deduction lock: a text written as pairs of symbols, each pair (x, y) standing for x·y, by a table of how the symbols combine that the page shows with cells blank (an OperationTable, a group's, disguised: which symbol is which shuffled by seed). Cells go blank while the rows and columns alone still fill them (each blank the one symbol its row and column lack), then deeper more, each needing associativity, while the table can be filled one way only; a pair's cell is a blank where one can be. Takes plain_text; gives pairs (x then y for each symbol), table, and, with identity, evidence, an Evidence saying which symbol changes nothing. Unlocking fills the table from what the page shows alone (tables::completions) and reads each pair's cell, failing unless one filling fits. | options: base (required), a whole number from 2 to 12; group (default any): cyclic (counting round), units (multiplying round a modulus with base units; none for an odd base over 1), dihedral (a polygon's turnings and flips, an even base of 4 or more) or any of them; seed (default 0), the group, its disguise, the blanks and the pairs; identity (default false); deeper (default 0), blanks past those the rows and columns fill. |
| `seal_turnings` | A deduction lock: a text written as ways of handling a seal with the base's symbols round its rim, 0 at the top and on clockwise. Each symbol is a word of turns (r: the rim a place clockwise, so the top takes the symbol from the last place) and flips (f: the seal turned over across its top, the top keeping its symbol), done from the seal as it was made; the symbol at the top after it is the one meant. Words are picked by seed, as long as asked. A reader cuts each word short (f·f and r^base are nothing; f·r·f is r backwards) to some turns and at most one flip. Takes plain_text; gives turnings, a String of the words, spaces between. | options: base (required), a whole number from 3 to 13; seed (default 0), the words; shortest (default 4) and longest (default 8), each word's length in letters, shortest at least 1, longest at most 40 and no less than shortest. An error when no word that long brings a symbol to the top. |
| `cycle_law` | A deduction lock: a text rearranged by one rearrangement of its symbols done k times over, k never said. The page shows the rearrangement once and evidence of the whole turning; a reader splits it into cycles, finds k round each cycle's length from the facts, joins the remainders (the Chinese remainder theorem) and steps each symbol back. The seed picks the rearrangement (past 4 symbols, one whose cycles come round together later than its longest has symbols) and, with k 0, the count. Takes plain_text; gives rearrangement (what each symbol becomes, symbol 0's first), evidence and cipher_text. With steer, takes and passes through lexicon as affine_law does, the whole turning keeping its relations. | options: base (required), a whole number from 2 to 27; seed (default 0); k (default 0, picked by seed), a whole number of at least 0; kinds (default ["maps"]): maps, stays, swaps; spare (default 0); steer (default false). |
| `counting_out` | A deduction lock: a text laid round a ring so that it reads in the order the places fall as every k-th is counted out from the first, clockwise, the ring closing behind (Josephus's count). The page shows the ring and the first places to fall, the fewest that leave one k of 1 to twice the ring's size; a reader finds k, counts the ring out and reads the symbols as they fell. Takes plain_text; gives ring (the symbols clockwise from the first place) and falls, a String of places from 1, spaces between. | options: base (required), a whole number from 2 to 27; seed (default 0); k (default 0, picked by seed), from 2 to twice the ring's size. |
| `change_ringing` | A deduction lock: a text rung on bells, a bell to a symbol, from rounds (0 first), each change swapping neighbours except the places the method keeps. The page gives the method in place notation (changes parted by dots, each the places from 1 that stay, x for none: "x.14") and a row number for each symbol; the bell leading that row is the symbol. Row numbers run long: a reader rings until rounds come back and counts round that many. Takes plain_text; gives method and rows, Strings. | options: base (required), the bells, 3 to 8; seed (default 0), the method (one in which every bell leads some row) and the rows; most (default 100), the largest row number. |
| `sequence_key` | A deduction lock: a text with a sequence's terms added to it, one to a symbol, counting round the base: a running key. The page gives the opening terms, the fewest that leave one rule of its kind (plus spare), and says the kind; a reader finds the rule, carries it on and takes each term off. Takes plain_text; gives opening and cipher_text. | options: base (required), a whole number from 2 to 27; rule (default progression): progression (a, a + d, a + 2d, d sharing no factor with the base), powers (c, cg, cg², a prime base) or recurrence (each p times the last plus q times the one before); seed (default 0); spare (default 0). |
| `two_classes` | A deduction lock: a text hidden in a cover text whose symbols fall into two classes, a bit apiece (1 blessed, 0 cursed), the text's symbols written in the fewest bits that hold message_base, first bit first. The page labels a few symbols with their class (class facts, the fewest that leave one rule, plus spare) and gives the cover; a reader finds the rule, sorts the cover and reads the bits. Takes plain_text (in message_base); gives evidence and cover_text (in base). | options: base (required), the cover's symbols, 5 to 27, a base where the rule sorts them otherwise than the other three; rule (default residues): residues (the squares counting round the base, blessed), non_residues, units (sharing no factor with the base) or non_units; message_base (default 27); seed (default 0); spare (default 0). |
| `calendar_reckoning` | A deduction lock: a text as the weekdays of dates in an odd calendar, a week of base days, months of the lengths given, every leap-th year's last month a day longer. The page gives the calendar, one date's weekday (the anchor) and a date for each symbol; a reader counts the days from the anchor and round the week. The weekday the calendar began on is never given. Takes plain_text; gives months (lengths, spaces between), anchor (day/month/year from 1), anchor_day (its weekday) and dates (spaces between). | options: base (required), 3 to 27; months (default [], 4 to 8 of 20 to 36 days picked by seed), lengths 1 to 99; leap (default 0, none); years (default 3), how many years the dates fall in; seed (default 0). |
| `index_table` | A deduction lock: a text written as powers of a primitive root g counting round a prime p, each symbol in digits base p - 1 (the fewest that hold message_base, the first worth most), each digit k written as g to the power k. The page shows a few entries of g's table of powers (maps facts, power -> number), the fewest that leave one root, plus spare, never g; a reader finds g, fills the table and reads each number's power. Takes plain_text (in message_base); gives powers, an Evidence, and cipher_text (numbers 1 to p - 1, in base p). | options: base (required), the prime p, 3 to 23; message_base (default 27); seed (default 0); spare (default 0). |
| `residue_loom` | A deduction lock: a text woven into a loom of p rows and q columns, sharing no factor, the numbers 0 to p·q - 1 woven along its wrapping diagonal (each one row down and one column right of the last) from a start never given, so each symbol is a cell, its row and column (the Chinese remainder theorem as cloth). The page shows a few cells' numbers (maps facts, number -> cell, the fewest that leave one start, plus spare); a reader fills the loom in and reads each symbol's cell. Takes plain_text; gives loom, an Evidence, and rows and cols, each symbol's row (base p) and column (base q). | options: base (required), 2 to 27; rows and columns (default 0 both, picked by seed), p and q sharing no factor, p·q at least base; seed (default 0); spare (default 0). |
| `magic_square` | A deduction lock: a name traced as a sigil over a planetary square (a kamea of order n: 3 Saturn to 9 the Moon), every row, column and long diagonal adding to n(n² + 1)/2. The page shows the square with numbers gone, only while it can still be filled a line at a time (a line missing one number gives it), and the sigil over it; each corner is a number, a symbol (1 is symbol 0). Takes plain_text (at most n² symbols); gives square (rows parted by "/", numbers by spaces, "." for a gone one) and trace (the corners' cells from 0 along the rows, spaces between); kamea_sigil draws them. | options: base (required), 2 to 81; order (default 0, the smallest that holds base), 3 to 9; seed (default 0), the square (built the odd way, the doubly even way or Strachey's, then turned, flipped or complemented) and which numbers go; spare (default 0), numbers kept beyond the fewest. |
| `weavers_rule` | A deduction lock: a text knotted against cloth woven by an elementary cellular automaton, each knot tied (1) or plain (0) by the three above it. The page shows the first rows, enough to hold all eight cases so one rule of 256 fits, and the text as rows of knots, its symbols in the fewest bits that hold base; a reader finds the rule, weaves on a row for each row of the text, and reads 1 where they differ. Takes plain_text; gives weave and knots, rows of 0 and 1, spaces between. | options: base (required), 2 to 27; width (default 11), 5 to 40; rule (default 0, one picked by seed that weaves a mixed cloth), Wolfram's number; edges (default wrap): wrap or dead; seed (default 0); spare (default 0), rows beyond the fewest. |
| `vigil_candles` | A deduction lock: a text kept in candles (lights out over two): each symbol a vigil, its bits (the fewest that hold base) which of the first candles were touched, each touch flipping a candle and its neighbours. The page shows the candles left lit; a reader works out which were touched (sums counting round two) and reads the bits. Only boards whose every pattern comes from one set of touches: the 3 by 3 grid and rings of a number of candles three doesn't divide; 4 by 4 and 5 by 5 are refused. Takes plain_text; gives vigils, the candles left lit after each vigil in reading order, 1 lit, spaces between. | options: base (required), 2 to 27; board (default grid): grid (rows and columns, 2 to 6 each, default 3; neighbours beside, above and below) or ring (candles, default 7, 3 to 27; neighbours either side). |
| `concordance` | A deduction lock: a logic grid. The base's symbols stand in a row of places, symbol s named s and with association s, and the page gives only clues (a Concordance, concordance::make's for order, picked by seed) tying signs, names, associations and places; a reader rules a grid, marks the clues and fills it by elimination, which gives the order and with it which sign is which name: the legend a page in those signs withholds. Takes order, each of the base's symbols once, the first place's first; gives concordance, a Concordance with facets place, sign, name and association; concordance_clues draws it. Unlocking solves it, failing unless one order fits. | options: base (required), 3 to 9; seed (default 0); associations (default true; false leaves that facet out); kinds (default all): same, differ, before, next_to, right_after, either; spare (default 0), clues beyond the fewest. |
| `shift_cipher` | Every symbol moved shift places along the base, wrapping round (a Caesar cipher). Takes plain_text, gives cipher_text. | options: base (required), a whole number from 2 to 27; shift (required), a whole number, negative moving the other way. |
| `shift_vigenere` | The key shifted along the alphabet, then used as a Vigenere key; a composite of shift_cipher and vigenere_cipher, base 27. Takes key and plain_text, gives cipher_text and shifted_key. | options: shift (optional, default 3), a whole number. |
| `star_chart` | An art node: a HuffmanCode drawn as a StarChart, every node a named star, every link carrying its digit, the sky cut into constellations of at most most_stars stars, a page each, every one fitted to its page; neighbouring pages share a star under the same name. The root is Shiathri, a letter's star is named for its letter (the space's, in base 27, Vacii). Unlocking reads only what the pages show: it joins them on their shared names, takes the root as the star no link points to, a leaf's symbol from its name's first letter and each digit from its link. Takes code, gives chart. | options: input_base and output_base (required), the code's (input_base 27 or a base of letters, 2 to 26 but not 10); most_stars (default 9), at least 2; seed (7), the sky's shape; name_seed (11), the names; size_seed (29), the stars' sizes; star_size (22), the biggest star's radius as it's laid out; width and height (1000 and 860), each page's sky; label_size (24), the size each star's number is written at (star_pages' digit_style's), its label given room 1.1 of that across and 1.4 down; label_gap (14), the label's distance from the star, as art::constellations takes it. |
| `substitution_cipher` | Each symbol replaced by the ordering's symbol at its position. Takes plain_text and ordering (every symbol of the base once), gives cipher_text and ordering. | options: base_n (required), a whole number from 2 to 27. |
| `vigenere_cipher` | Each plain symbol plus the key symbol under it, the key repeating, mod cipher_base. Takes plain_text and key, gives cipher_text and key. | options: plain_base, key_base and cipher_base (all required), whole numbers from 2 to 27. |
| `knights_tour` | The text written along a knight's tour of a square board, a symbol to a square, then read off row by row. The tour is found by the seed: a start square, then always the square with the fewest ways on (Warnsdorff's rule), the seed breaking ties. A text shorter than the board fills the tour's first squares; the empty ones are skipped in reading, so nothing is added. Takes plain_text; gives cipher_text and tour, a KnightsTour (plain data: size, and squares, the squares in the order the knight takes them, each numbered row by row from 0 at the top left), the key. | options: base (required), a whole number from 2 to 27; size (default 0), the board's squares across: 0 for the smallest from 5 that holds the text, or from 5 to 16; seed (default 0), a whole number. |
| `turning_grille` | A Fleissner grille: a square plate pierced with a quarter of its cells so that, turned a quarter clockwise three times, its holes fall on every cell once. The text is written through the holes row by row, the plate turned and the writing going on, and the square read off row by row. A text shorter than the square fills the cells the holes reach first; the empty ones are skipped in reading. Takes plain_text; gives cipher_text and grille, a TurningGrille (plain data: size, and holes, the cells pierced as it first lies, numbered row by row from 0 at the top left), the key. | options: base (required), a whole number from 2 to 27; size (default 0), the plate's cells across: 0 for the smallest from 4 that holds the text, or even, from 2 to 16; seed (default 0), which of each four cells a turn takes round to each other is pierced. |
| `scytale` | A strip wound round a rod of faces sides, the text written along the rod a face at a time, then the strip unwound: it reads every face's first symbol, then every face's second, and on. With 3 faces SWORDS becomes SODWRS. Nothing is added; unlocking needs only the faces. Takes plain_text, gives cipher_text. | options: base (required), a whole number from 2 to 27; faces (default 4), a whole number of at least 2. |
| `morse_code` | Each symbol as its Morse code, ended by a gap, as marks in base 3: 0 a gap, 1 a dot, 2 a dash. A space (base 27) is its gap alone, so a word ends in two gaps together: SOS is 1110 2220 1110. Takes plain_text, gives marks. | options: base (default 27), 10 (digits), 26 (A to Z) or 27 (space, A to Z). |
| `baconian` | Each symbol as a group of marks of kinds kinds, its number written in base kinds, the groups as wide as it takes to number every symbol: 5 marks for 26 or 27 symbols in 2 kinds, A 00000 and B 00001, or 3 in 3 kinds. The marks are meant to be hidden, as Bacon hid letters in a text written in two founts. Takes plain_text, gives marks, in base kinds. | options: base (default 27), a whole number from 2 to 27; kinds (default 2), a whole number from 2 to the base. |
| `autokey` | Vigenère's own cipher: each symbol shifted by the key's, the key a primer followed by the text itself. Under the primer QUEENLY, ATTACKATDAWN becomes QNXEPVYTWTWP. Takes plain_text and key, the primer; gives cipher_text and key, passed through: unlocking needs it. | options: base (required), a whole number from 2 to 27. |
| `homophonic` | Each symbol given several numbers, digits wide, as many as it's common, so no number comes oftener than another; each time a symbol is written one of its numbers is picked. In base 27 or 26 the numbers are shared by how often each symbol comes in English (a space about one symbol in six); other bases share them evenly. The seed decides which numbers go to which symbol and which is picked each time. Takes plain_text; gives cipher_text, the numbers' digits in base 10, and table, a Homophones (plain data: base, digits, and homophones, each symbol's numbers, smallest first, in symbol order), the key. | options: base (default 27), a whole number from 2 to 27; digits (default 2), 1 to 3, with 10 to the digits at least the base; seed (default 0), a whole number. |
| `straddling_checkerboard` | Symbols as digits from a board of ten columns: a top row of eight symbols, two columns left blank, and two rows of ten under it named by the blank columns' digits. A symbol in the top row is its column's digit alone; one below, its row's digit then its column's. The board is filled in key order: the key's symbols, each the first time it comes, then the rest of the base's. With key ESTONIAR (base 26), ATTACK is 8 3 3 8 21 27. Takes plain_text and key; gives cipher_text, in base 10, and key, passed through. | options: base (default 27), a whole number from 2 to 27; first_blank and second_blank (default 2 and 6), the blank columns, two different digits. |
| `trifid` | Delastelle's cipher of the cube: the 27 symbols fill three squares of three by three in key order (the key's symbols, each the first time it comes, then the rest), so each is a square, a row and a column. The text is taken period symbols at a time; a group's squares are written in a line, its rows under them and its columns under those, and the lines read across in threes, each three a symbol of the cipher text. Takes plain_text and key, both base 27; gives cipher_text and key, passed through. | options: period (default 5), a whole number: 0 for the whole text as one group. |
| `chaocipher` | Byrne's two wheels, each a ring of all the base's symbols: a symbol of the text is found on the right wheel and the left wheel's symbol beside it is written; then both are stirred, the left turned to bring that symbol to the top and its next taken out and put back halfway round, the right turned one further and its third taken out and put back halfway round. Unlocking finds the cipher text on the left wheel and reads the right, stirring alike. Takes plain_text, left and right (the wheels as they start, each holding every symbol once); gives cipher_text, left and right, passed through: the key. | options: base (default 26), a whole number from 4 to 27. |

Helper types: the files in helpers/, lock files that transform data between locks rather than lock it. They're written, added with lock.add and wired as lock types are; a name is looked up in locks/ first.

| key | what it does | takes |
|---|---|---|
| `merge_alpha` | Texts joined end to end. Takes input_0 to input_N, gives merged_output and location_info, which unlocking splits them by. | options: base_n (required), a whole number from 2 to 27; input_count (required), a whole number of at least 1. |
| `split_symbols` | A text cut into pieces each as long as the first, the last ones shorter or empty. Takes plain_text, gives output_0 to output_N. | options: base_n (required), a whole number from 2 to 27; output_count (required), a whole number of at least 1. |
| `string_to_symbols` | A string read as symbols in the base, made to fit it first as symbols' lenient option makes it: in capitals, what the base can't write dropped. Takes text, a String; gives symbols, in the base. Unlocking writes the symbols back out as text, the text as it was fitted. | options: base (required), a whole number from 2 to 27; strict (optional, default false), true or false: the text must be written in the base already, as symbols(base, text) reads it, and text the base can't write is an error. |
| `symbols_to_string` | Symbols written out as a string, a letter each: in bases up to 26 the base's first letters, A for 0 (base 10 too, A to J, not digits as symbol_text writes it); in base 27 a space for 0, then A to Z. Takes symbols, in the base; gives text, a String. Unlocking reads the string back, its letters in either case; a character the base hasn't is an error. | options: base (required), a whole number from 2 to 27. |
| `symbols_to_digits` | Each symbol written as digits in another base, the biggest first, width digits to a symbol (as few as hold every symbol, with width 0): what the symbol_rows illustration draws a text's letters as, in moons or eyes. Takes symbols, in input_base; gives digits, in output_base. Unlocking reads the digits back, width at a time. | options: input_base and output_base (required), whole numbers from 2 to 27; width (default 0), a whole number: 0, or as many digits as it takes at least. |

## Isometric Worlds

Worlds of blocks seen from above at a corner and engraved: halls, stairs and wells in stone, under `iso::`. A world is whole cells: a block stands from (x, y, z), w cells along x, d along y and h up z. A view draws the point (x, y, z) at `at + ((x - y)·cos 30°, (x + y)·sin 30° - z)·cell`, so the faces that show are the tops, the faces toward +x (the right-hand ones) and toward +y (the left-hand ones), and a step along all three at once lands where it started. The page is cut into a lattice of triangles, each showing one face of one block, the nearest of all drawn there (a block's `lift` draws it nearer, for joins that can't be built). `world.engrave` hatches every face in the tone its light leaves it, rules its edges and the masonry's joints in ink where the stone's lit and cuts them bare where it's dark, as a wood engraver does. The library's `lib/halls` builds stairs, doors and blocks set along any way up from these.

### `iso::view(at, cell)`

A view: how a world is drawn on the page.

| argument | what it does | takes |
|---|---|---|
| `at` | Where (0, 0, 0) is drawn. | a vec2. |
| `cell` | How long a cell's edge is on the page. | a positive number. |

| property | what it is |
|---|---|
| `view.at` | Where (0, 0, 0) is drawn: a vec2. |
| `view.cell` | A cell's edge on the page. |

### `view.point(p)`

Where the point `p` (a vec3, in cells) is drawn: a vec2.

### `view.shape(points)`, `view.curve(points)`

The points (an array of vec3s) drawn as a closed shape, or as an open line through them: a path.

### `view.lay_on(canvas, origin, along, up)`

A flat canvas (writing, mostly) laid on a plane of the world: its x taken along `along` and its y down `up` from `origin` (vec3s), a cell to every `view.cell` units of it, so what's written along x from (0, 0) is written on the plane from `origin`. In place; gives the canvas.

| argument | what it does | takes |
|---|---|---|
| `canvas` | What to lay on the plane. | a canvas. |
| `origin` | Where the canvas's (0, 0) goes. | a vec3. |
| `along` | The way its x runs, a cell to `cell` units. | a vec3. |
| `up` | The way its -y runs (its lines go down the other way). | a vec3. |

### `iso::block(x, y, z, w, d, h)`, `iso::block(x, y, z, w, d, h, options)`

A block of whole cells, from (x, y, z), w along x, d along y and h up z (a size of 0 is nothing, drawn as nothing). Its options are also its properties (below).

| argument | what it does | takes |
|---|---|---|
| `x`, `y`, `z` | Its least corner. | whole numbers (ints, or floats that are whole). |
| `w`, `d`, `h` | How many cells it runs along x, along y and up. | whole numbers of at least 0. |

| option | what it does | default | takes |
|---|---|---|---|
| `mat` | What it's of: stone, engraved with its joints; sand, hatched warmer and grained; or void, a dark with nothing in it (a door's depth, a pit). | `"stone"` | `"stone"`, `"sand"`, `"void"`. |
| `lift` | How much nearer it's drawn than it stands: where two blocks would meet in a way they can't be built, the lifted one is drawn over. | `0` | a whole number. |
| `top`, `xface`, `yface` | Whether its top, its face toward +x and its face toward +y are drawn. | `true` | true or false. |
| `dark` | Added to its faces' tones. | `0.0` | a number. |
| `shadow` | Whether it shades what's under it from a shaft of light falling down z. | `true` | true or false. |
| `joints` | Whether its masonry's joints are ruled. | `true` | true or false. |
| `course` | How high a course of its stone is, in cells. | `2` | a whole number of at least 1. |
| `stretch` | How long a stone in a course is; each course is staggered half a stone. | `4` | a whole number of at least 1. |
| `paving` | How wide the paving is on the face it stands on, in rows staggered half a stone; 0 for none. | `3` | a whole number of at least 0. |
| `up` | Its way up, which its courses and paving follow: 0 (x), 1 (y) or 2 (z), so a hall built turned onto its side is laid as it stands. | `2` | 0, 1 or 2. |

### `block.x`, `block.y`, `block.z`, `block.w`, `block.d`, `block.h`, `block.mat`, `block.lift`, `block.top`, `block.xface`, `block.yface`, `block.dark`, `block.shadow`, `block.joints`, `block.course`, `block.stretch`, `block.paving`, `block.up`, `block.changed(options)`

A block's place, size and options, each read and set as a property (`b.mat = "void"`), checked as `iso::block` checks them. `block.changed(options)` gives a copy with the options given set on it: `b.changed(#{ x: b.x + 4, mat: "sand" })`.

### `iso::carve(blocks, holes)`

The blocks with the holes cut out of them: each block a hole cuts into split into the pieces of it left standing, each keeping the block's settings. Gives an array of blocks.

| argument | what it does | takes |
|---|---|---|
| `blocks` | What to carve. | a block, or an array of blocks (arrays in it are flattened). |
| `holes` | What to cut out. | a block, or an array of them. |

### `iso::shaft(top, r)`, `iso::shaft(top, r, options)`

A shaft of light falling through a hole: from `top` (a vec3, the hole's middle) down, `r` cells round. It lights the faces it falls on and glows on what's near where it lands, and the beam between a face and the eye brightens it.

| option | what it does | default | takes |
|---|---|---|---|
| `down` | The way it falls: down z, or back along x or y (for a world built turned). | `"z"` | `"z"`, `"x"`, `"y"`. |
| `power` | How strongly it lights. | `1.0` | a number. |
| `haze` | How bright its beam is in the air. | `1.0` | a number. |
| `floor` | Where it stops, along the way it falls. | `0.0` | a number. |
| `glow` | How much it lights what's near where it lands. | `0.45` | a number. |
| `through` | Whether it lights faces under something else (as through a grating), not only those open to the sky. | `false` | true or false. |

### `iso::lamp(at, r)`, `iso::lamp(at, r, options)`

A lamp at `at` (a vec3), lighting the faces turned toward it, fading out `r` cells away.

| option | what it does | default | takes |
|---|---|---|---|
| `power` | How strongly it lights. | `1.0` | a number. |

### `light.kind`, `light.at`, `light.r`, `light.down`, `light.floor`, `light.power`, `light.haze`, `light.glow`, `light.through`

What a shaft or a lamp was made with, read-only: its kind (`"shaft"` or `"lamp"`), where it was given (a shaft's hole, a lamp's place: a vec3), its radius, the way it falls (`""` for a lamp), and its options (a lamp's floor, haze and glow are 0, and it isn't through).

### `new_iso_world()`

An empty world, to add blocks to.

### `world.add(blocks)`, `world.carve(holes)`

Adds blocks to the world, or cuts holes out of the blocks it has (as `iso::carve` does); each takes a block or an array of them and gives the world. `world.blocks` is an array of its blocks.

### `world.engrave(view)`, `world.engrave(view, options)`

The world engraved in the view: every face hatched in the tone its light leaves it (on the page's lattice, so faces side by side are hatched as one), lines along the face first and crossed as it darkens; the edges and the masonry's joints ruled in ink, and, where it's darker than `cut`, cut bare instead. Gives a map: `canvas`, the engraving; and for colouring it, `lit` and `beam` (for each light, in order, the faces it lights and the stretch of its beam the eye sees, each [strong, faint] as closed paths), `dark` (where it's darkest) and `sand` (the sand's faces).

| option | what it does | default | takes |
|---|---|---|---|
| `lights` | What lights it. | `[]`: all in the dark | an array of shafts and lamps. |
| `ambient` | The light everywhere. | `0.0` | a number. |
| `lit` | How dark [tops, right-hand faces, left-hand faces] are in full light. | `[0.03, 0.2, 0.4]` | an array of three numbers. |
| `unlit` | How dark they are unlit. | `[0.58, 0.72, 0.86]` | an array of three numbers. |
| `haze` | How much a beam brightens what's behind it. | `0.85` | a number. |
| `gap` | How far apart the hatching's lines are. | `3.2` | a positive number. |
| `levels` | How many tones the faces are hatched in. | `16` | a whole number of at least 2. |
| `ink` | The ink it's engraved in. | `"#17120d"` | a colour or a gradient. |
| `sand_ink` | The sand's hatching's ink, where it's lighter than 0.78. | `"#3b2c1c"` | a colour or a gradient. |
| `edges`, `joints` | Whether the edges, and the masonry's joints, are drawn. | `true` | true or false. |
| `cut` | How dark either side of an edge or joint is before it's cut bare rather than ruled. | `0.6` | a number. |
| `black`, `joint_black` | How dark both sides of an edge, or a joint, are before it's lost in the dark and not drawn at all. | `2.0` | a number. |
| `gloom` | The dark closing in on the page: k of the way to black past r1 from (x, y), none within r0. | none | `[x, y, r0, r1, k]`. |
| `clip` | Only what's drawn in this box of the page. | everything | `[x0, y0, x1, y1]`. |
| `section` | The faces of kind f (0 tops, 1 right-hand, 2 left-hand) at p along their axis: where the world's cut through, drawn in `section_tone`. | `[]` | an array of `[f, p]`. |
| `section_tone` | The cut faces' tone. | `0.12` | a number. |

```rhai render=iso_world
let v = iso::view(vec2(160, 40), 9.0);
let hall = new_iso_world();
hall.add([iso::block(0, 0, 0, 16, 16, 1), iso::block(0, 0, 1, 16, 2, 9), iso::block(0, 2, 1, 2, 14, 9)]);
hall.add(iso::block(7, 7, 1, 3, 3, 2));
hall.carve(iso::block(9, 0, 1, 3, 2, 5));
hall.add(iso::block(9, 1, 1, 3, 1, 5, #{ mat: "void" }));
let st = hall.engrave(v, #{ lights: [iso::shaft(vec3(10, 10, 30), 3.0)] });
page.add(st.canvas);
```

![iso_world](images/iso_world.svg)

### `world.visible(view, strokes)`, `world.visible(view, strokes, options)`

What of the strokes shows: each an array of vec3s close together, drawn where nothing of the world stands in front of it, as a path of the runs left. A thread laid through the halls, sand falling down a well.

| option | what it does | default | takes |
|---|---|---|---|
| `eps` | How far in front of a face a point has to be to show: a little more than 0 for what lies on one. | `0.05` | a number. |

### `world.visible_points(view, points)`, `world.visible_points(view, points, options)`

The points (vec3s) that show, drawn: an array of vec2s. Options as `world.visible`.

### `world.hiding(view, points)`, `world.hiding(view, points, options)`

Where something stands in front of the points (vec3s): the lattice triangles over those that don't show, merged into a closed path. Options as `world.visible`.

### `world.showing(view, plane, u0, v0, u1, v1)`

The part of a plane that shows from (u0, v0) to (u1, v1) on it: where its own faces are the nearest, merged into a closed path, for a mark on a face to be cut to. The plane is `#{ f, p }`: faces of kind f (0 tops, 1 right-hand, 2 left-hand) at p along their axis; u and v are the other two axes in order (halls::on(plane, u, v) gives the point).

```rhai render=iso_showing
let v = iso::view(vec2(140, 30), 9.0);
let w = new_iso_world().add([iso::block(0, 0, 0, 14, 14, 1), iso::block(0, 0, 1, 14, 1, 10), iso::block(4, 4, 1, 3, 3, 6)]);
page.add(w.engrave(v, #{ ambient: 0.6 }).canvas);
let wall = w.showing(v, #{ f: 2, p: 1 }, 0, 1, 14, 11);
let words = write_line("HERE", vec2(0, 0), TEXT);
v.lay_on(words, vec3(1.5, 1, 8), vec3(1, 0, 0), vec3(0, 0, 1));
page.add(words.keep_bare(new_rectangle(vec2(150, 150), 400, 400).subtract(wall)));
```

![iso_showing](images/iso_showing.svg)

## Mazes

Mazes of cells, on a grid, hexes or rings: maze:: makes the cells, carve opens their sides into a tree, so one way goes between any two, and a hand kept on the wall walks every blind way of it. The walls the hand goes along, set out as runs, are paths to write along. A maze is a plain value: carve, gate and warp give a new one. (new_maze, above, is a lock's maze on a square grid, a value kind of its own.)

A cell is a polygon whose sides go clockwise round it; a side is a wall or opens into the next cell. Cells are numbered from 0, a side by its place in its cell's sides, and a side between two cells is one wall seen from both.

### `maze::grid(cols, rows, cell, options)`

Square cells cell across, numbered row by row from the top left, each's sides top, right, bottom, left. Gives a CellMaze, uncarved: every side a wall.

| argument | what it does | takes |
|---|---|---|
| `cols`, `rows` | How many cells across and down. | whole numbers, 1 or more. |
| `cell` | A cell's side. | a positive number. |

| option | default | what it does | takes |
|---|---|---|---|
| `at` | vec2(0, 0) | The top left corner. | a vec. |
| `keep` | every cell | Which cells are in the maze; the rest are left out, and the cells beside them walled. | a function \|col, row\| giving true or false. |

### `maze::hex(cols, rows, cell, options)`

Hexes, pointed at the top, cell across their flats, odd rows set half a cell right, numbered row by row; each's sides from the top right round clockwise. Otherwise as maze::grid, with the same options.

### `maze::rings(counts, options)`

Rings of cells about a centre, ring k (0 the innermost) cut into counts[k] sectors, the first starting at the top and going clockwise, numbered ring by ring. A cell's sides go round it clockwise: its outer arc, cut in as many as the cells outside it, its clockwise edge, its inner arc, its other edge.

| argument | what it does | takes |
|---|---|---|
| `counts` | Each ring's cells, from the inside; each a whole multiple of the one inside it. | an array of whole numbers, 1 or more. |

| option | default | what it does | takes |
|---|---|---|---|
| `at` | vec2(0, 0) | The centre. | a vec. |
| `wide` | 40 | How wide each ring is. | a positive number. |
| `inner` | wide | The innermost ring's inner radius. | a number, 0 or more. |
| `start` | -PI() / 2 | Where the first sector starts, an angle. | a number. |
| `keep` | every cell | Which cells are in the maze. | a function \|ring, sector\| giving true or false. |

```rhai render=maze_kinds
let walls = |m| m.carve(5).walls(#{ thick: 3 });
page.add(walls.call(maze::grid(8, 8, 18, #{ at: vec2(10, 20) })), PEN);
page.add(walls.call(maze::hex(6, 8, 20, #{ at: vec2(175, 20) })), PEN);
page.add(walls.call(maze::rings([6, 12, 12, 24], #{ at: vec2(410, 92), inner: 14, wide: 18 })), PEN);
```

![maze_kinds](images/maze_kinds.svg)

### `maze.cells`, `maze.first`

The maze's cells, as an array of maps, made each time it's read (take it once for a loop): out (left out of the maze), centre, open (for each side, whether it's open), a grid's or hexes' col and row, or a ring's ring, sector and split (how many cells outside each of it), and sides. Each side is a map: a and b, its ends; to, the cell it opens into (-1 at the edge), and back, which of that cell's sides it is; middle and inward, its middle and the way into the cell from there; arc, and for an arc, c, r, t0 and t1, its centre, radius and angles from and to. first: the first cell of each ring, for rings (empty otherwise).

### `maze.carve(seed, options)`

The maze carved into a tree from a cell: the same every time for a seed. Gives the carved maze.

| argument | what it does | takes |
|---|---|---|
| `seed` | Picks the maze. | a number. |

| option | default | what it does | takes |
|---|---|---|---|
| `kind` | "backtrack" | How it's carved: "backtrack" (long winding ways, as the options below steer them), "prim" (many short branches) or "wilson" (every tree as likely as any other). | one of those. |
| `from` | the first cell in the maze | Where carving starts. | a cell. |
| `branch` | 0.1 | Backtrack's: how often it grows from somewhere it's been instead of where it's carving, so blind ways come off as side passages. | a number from 0 to 1. |
| `straight` | 0.3 | Backtrack's: how often a way runs straight on rather than turning. | a number from 0 to 1. |
| `hug` | 0 | Backtrack's: how often it goes where there's least room left, filling its ground before it moves on, which leaves few blind ways. | a number from 0 to 1. |
| `gates` | none | Sides opened to the outside after carving. | an array of [cell, side]. |

### `maze.gate(cell, side)`

The maze with side side of cell opened: a way out, when it's on the edge. Gives the new maze.

### `maze.warp(f)`

The maze with its cells' corners and centres moved where f takes them: turned, slanted, seen from above at an angle. f must keep each cell's sides going clockwise. Rings' arcs can't be warped.

| argument | what it does | takes |
|---|---|---|
| `f` | Where each point goes. | a function \|p\| giving a vec. |

### `maze.walk(cell, side, stop_cell, stop_side, options)`

The walk with a hand on the wall, in by side side of cell, until the hand comes to side stop_side of stop_cell (the far gate). Gives #{ touched, dead }: the walls the hand goes along, in order, each [cell, side]; and the blind ways' ends, in the order the walk comes to them, each #{ cell, at }, at the end wall's place in touched (the wall furthest from the way in). Fails if it walks out of the maze first.

| option | default | what it does | takes |
|---|---|---|---|
| `hand` | "left" | Which hand is on the wall. | "left" or "right". |

### `maze.solve(a, b)`

The cells from cell a to cell b through open sides, a and b among them, as an array; empty if no way goes between them.

### `maze.runs(touched, offset, height, options)`

The walls a walk touched as runs to write along: each stretch of wall the hand goes along without turning, set offset off the wall into the way and cut at its ends so that glyphs height high don't meet at the corners. Gives #{ path, runs }: the runs as one path, a subpath each in walking order, the glyphs' tops to the wall when written along; and each run's #{ path, start, end, length, first, last }, first and last its places in touched.

| argument | what it does | takes |
|---|---|---|
| `touched` | The walls, in order. | an array of [cell, side], as walk gives. |
| `offset` | How far off the wall a run is. | a number. |
| `height` | How high the glyphs written along it are. | a number. |

| option | default | what it does | takes |
|---|---|---|---|
| `gap` | 3 | How far apart runs' ends stay at the corners. | a number. |
| `least` | 1.3 height | Runs shorter than this are left out. | a number. |
| `bare` | none | Walls to leave bare (a blind way's end), as places in touched; the runs beside them stop room further off. | an array of whole numbers. |
| `room` | height | How far runs beside a bare wall stop from it. | a number. |

```rhai render=maze_walk
let m = maze::grid(9, 5, 46, #{ at: vec2(20, 10) }).carve(4, #{ branch: 0.0, hug: 0.6 }).gate(0, 3).gate(44, 1);
let w = m.walk(0, 3, 44, 1);
let ends = [];
for d in w.dead { ends.push(d.at); }
let r = m.runs(w.touched, 9, 10, #{ bare: ends });
page.add(m.walls(#{ thick: 4 }), PEN);
page.add(r.path.write_along("keep your left hand on the wall and keep it there, and every way in here goes by under it, blind ways and all, and brings you out at the far gate in the end", #{ style: TEXT.style, type: new_type_style(PLAIN, 10) }).canvas);
for d in w.dead { page.add(new_circle(m.cells[d.cell].centre, 3), RED_PEN); }
```

![maze_walk](images/maze_walk.svg)

### `maze.walls(options)`

The closed sides, each once, gates left open: as lines, or with thick as bands that wide, run on past their ends so they meet at the corners, joined into one shape. Gives a path.

| option | default | what it does | takes |
|---|---|---|---|
| `thick` | none, lines | How thick the walls are. | a positive number. |

## Modular Arithmetic

Counting round a base: the arithmetic of a lock's symbols, 0 to n - 1, as a reader does it by hand. The functions are in journals and lock files alike, under `modular::`. They take and give whole numbers, working in larger numbers inside so nothing overflows unnoticed (a result too large is an error); a modulus n is at least 2 unless said, and a number is counted round it first. Unlike rhai's `%`, which keeps the left side's sign (-3 % 7 is -3), they give numbers from 0 to n - 1. Lists stop at a million, and factoring at 10¹².

### `modular::gcd(a, b)`

The greatest common divisor of a and b, at least 0: gcd(0, 0) is 0.

| argument | what it does | takes |
|---|---|---|
| `a` | A number. | a whole number. |
| `b` | Another. | a whole number. |

### `modular::lcm(a, b)`

The least common multiple of a and b, at least 0: 0 if either is.

| argument | what it does | takes |
|---|---|---|
| `a` | A number. | a whole number. |
| `b` | Another. | a whole number. |

### `modular::bezout(a, b)`

[g, x, y], where g is gcd(a, b) and a·x + b·y = g: what undoing a multiplication needs.

| argument | what it does | takes |
|---|---|---|
| `a` | A number. | a whole number. |
| `b` | Another. | a whole number. |

```rhai
modular::bezout(5, 7);   // [1, 3, -2]: 5·3 + 7·(-2) = 1
```

### `modular::reduce(a, n)`

a counted round n: from 0 to n - 1, whatever a's sign.

| argument | what it does | takes |
|---|---|---|
| `a` | The number. | a whole number. |
| `n` | The modulus. | a whole number of at least 1. |

```rhai
modular::reduce(-3, 7);   // 4
```

### `modular::inverse(a, n)`

The number that undoes multiplying by a, counting round n: a·inverse ≡ 1. An error when a shares a factor with n ("6 has no inverse mod 27: both divide by 3").

| argument | what it does | takes |
|---|---|---|
| `a` | The number. | a whole number. |
| `n` | The modulus. | a whole number of at least 2. |

```rhai
modular::inverse(5, 7);   // 3: 5 × 3 = 15 ≡ 1
```

### `modular::power(a, k, n)`

a to the k, counting round n; a negative k is the inverse's power.

| argument | what it does | takes |
|---|---|---|
| `a` | The number. | a whole number. |
| `k` | The power. | a whole number. |
| `n` | The modulus. | a whole number of at least 2. |

### `modular::units(n)`

The numbers 1 to n - 1 that share no factor with n, ascending: the multipliers that can be undone.

| argument | what it does | takes |
|---|---|---|
| `n` | The modulus. | a whole number of at least 2. |

```rhai
modular::units(12);   // [1, 5, 7, 11]
```

### `modular::totient(n)`

How many units n has (Euler's φ); totient(1) is 1.

| argument | what it does | takes |
|---|---|---|
| `n` | The modulus. | a whole number of at least 1. |

### `modular::factors(n)`

n's prime factors, ascending, each as often as it divides n; factors(1) is [].

| argument | what it does | takes |
|---|---|---|
| `n` | The number. | a whole number from 1 to 10¹². |

```rhai
modular::factors(360);   // [2, 2, 2, 3, 3, 5]
```

### `modular::is_prime(n)`

Whether n is prime: true or false, for any n.

| argument | what it does | takes |
|---|---|---|
| `n` | The number. | a whole number. |

### `modular::order(a, n)`

The fewest times a is multiplied by itself, counting round n, to make 1. An error unless a is a unit ("3 isn't a unit mod 12 (both divide by 3), so it has no order").

| argument | what it does | takes |
|---|---|---|
| `a` | The number. | a whole number. |
| `n` | The modulus. | a whole number of at least 2. |

### `modular::primitive_roots(n)`

The units whose powers make every unit, ascending: [] when n has none (it has them only when it's 2, 4, a prime's power or twice an odd prime's).

| argument | what it does | takes |
|---|---|---|
| `n` | The modulus. | a whole number of at least 2. |

```rhai
modular::primitive_roots(7);   // [3, 5]
```

### `modular::residues(n)`

Every x² counting round n, ascending, 0 included.

| argument | what it does | takes |
|---|---|---|
| `n` | The modulus. | a whole number of at least 2. |

```rhai
modular::residues(7);   // [0, 1, 2, 4]
```

### `modular::crt(remainders, moduli)`

The number that leaves each remainder by its modulus (the Chinese remainder theorem): #{ value, modulus }, value the least at least 0 and modulus the lcm of the moduli, every number that fits being value plus a multiple of it. The moduli needn't share no factors; an error when no number fits.

| argument | what it does | takes |
|---|---|---|
| `remainders` | What each modulus leaves. | an array of whole numbers, as long as moduli and not empty. |
| `moduli` | The moduli. | an array of whole numbers of at least 1. |

```rhai
modular::crt([2, 3], [5, 7]);   // #{ value: 17, modulus: 35 }
```

## Operation Tables

How a base's symbols combine, as tables: build a group's, disguise it, blank cells, and read what a reader would. Every function takes and gives OperationTables (see Value Kinds), and is the same in journals and lock files. A table is a group's when it has an identity, every symbol has an inverse, it's associative, and it's full; functions that need one say "a group's" and fail on any other, naming the fault.

### `tables::cyclic(n)`

The symbols 0 to n - 1 added counting round n: a·b is (a + b) mod n.

| argument | what it does | takes |
|---|---|---|
| `n` | How many symbols. | a whole number from 2 to 27. |

### `tables::units(m)`

The numbers below m that share no factor with it, multiplied counting round m, each numbered by its place among them, ascending (mod 5: 1, 2, 3, 4 are symbols 0 to 3). Its base is modular::totient(m), even past 2.

| argument | what it does | takes |
|---|---|---|
| `m` | The modulus. | a whole number of at least 3, with at most 27 units. |

### `tables::dihedral(k)`

The turnings and flips of a k-sided polygon, 2k symbols: r^i is symbol i, r^i then f is k + i, a·b being a then b, and f then r is r backwards then f.

| argument | what it does | takes |
|---|---|---|
| `k` | The polygon's sides. | a whole number from 2 to 13. |

### `tables::relabel(table, relabelling)`

The table with each symbol x written relabelling[x], its headers in order again: the same group, disguised.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | an OperationTable, blanks and all. |
| `relabelling` | Each symbol's new one. | an array using each of 0 to base - 1 once. |

### `tables::blank(table, cells)`

The table with cells blanked.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | an OperationTable. |
| `cells` | The cells, by where they're drawn. | an array of [row, column], each 0 to base - 1. |

```rhai
tables::blank(tables::cyclic(5), [[1, 2], [3, 3]]);   // 1·2 and 3·3 blank
```

### `tables::identity(table)`

The symbol that changes nothing, of a group's table.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | a group's OperationTable. |

### `tables::inverse(table, a)`

The symbol that undoes a: a·b is the identity.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | a group's OperationTable. |
| `a` | The symbol. | a whole number from 0 to base - 1. |

### `tables::order(table, a)`

How many times over a is the identity, the fewest: 1 for the identity.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | a group's OperationTable. |
| `a` | The symbol. | a whole number from 0 to base - 1. |

### `tables::is_group(table)`

Whether the table is a group's: full, with an identity and inverses, and associative. true or false.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | an OperationTable. |

### `tables::is_commutative(table)`

Whether a·b is b·a wherever both are shown. true or false.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | an OperationTable. |

### `tables::is_latin(table)`

Whether no symbol comes twice in a row or a column, blanks aside. true or false.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | an OperationTable. |

### `tables::generators(table)`

The symbols whose powers make every symbol, ascending: [] when the group isn't cyclic.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | a group's OperationTable. |

### `tables::subgroups(table)`

Every subgroup, each its symbols ascending, smallest first, then by their symbols: the identity alone first, the whole group last.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | a group's OperationTable of at most 16 symbols. |

### `tables::completions(table), tables::completions(table, options)`

Every way to fill the blanks that makes a group's table, up to limit: what a reader could make of the page. [] when none does. A search too long (past two million tries) is an error rather than a slow answer.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | an OperationTable of at most 12 symbols. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.limit` | 2 | The most to find: 2 says whether there's exactly one. | a whole number of at least 0. |

### `tables::forced(table)`

The blanks a reader fills by rows and columns alone, again and again: a blank whose row and column lack one symbol only is that symbol. Gives #{ table, filled }, the table so filled and how many blanks it took; associativity isn't used.

| argument | what it does | takes |
|---|---|---|
| `table` | The table. | an OperationTable. |

## Permutations

Rearrangements of a base's symbols, written as tables (table[x] is what x becomes), and what cycle puzzles reckon with: their cycles, composing them, powers and orders. The same in journals and lock files. (lib/permutations is the older library of the same in rhai; scripts import it as perm, so this module is permutation.) A table moves 1 to 1024 symbols, each of 0 to its length - 1 once; an error names what isn't.

### `permutation::cycles(table)`

Its cycles, each from its least symbol, in order of their least symbols; a symbol left where it is is a cycle of one.

| argument | what it does | takes |
|---|---|---|
| `table` | The rearrangement. | a table. |

```rhai
permutation::cycles([2, 0, 1, 3]);   // [[0, 2, 1], [3]]
```

### `permutation::from_cycles(n, cycles)`

The rearrangement of n symbols with these cycles, each symbol going to the next in its cycle and the last to the first; symbols in none stay. An error when two cycles share a symbol.

| argument | what it does | takes |
|---|---|---|
| `n` | How many symbols. | a whole number from 1 to 1024. |
| `cycles` | The cycles. | an array of arrays of symbols 0 to n - 1. |

### `permutation::compose(a, b)`

a, then b: x goes to b[a[x]].

| argument | what it does | takes |
|---|---|---|
| `a` | The first. | a table. |
| `b` | The second. | a table of a's length. |

### `permutation::power(table, k)`

The rearrangement done k times over; a negative k undoes it that many times, 0 is none.

| argument | what it does | takes |
|---|---|---|
| `table` | The rearrangement. | a table. |
| `k` | How many times. | a whole number. |

### `permutation::order(table)`

How many times over brings every symbol back: its cycles' lengths' least common multiple. An error past the largest whole number.

| argument | what it does | takes |
|---|---|---|
| `table` | The rearrangement. | a table. |

### `permutation::inverse(table)`

What undoes it.

| argument | what it does | takes |
|---|---|---|
| `table` | The rearrangement. | a table. |

## Value Kinds

A value kind is a lock value type whose values are plain data, maps of arrays, numbers and strings tagged with kind, so they cross between journals, lock files and the web editor as they are. Each is checked against its shape wherever it goes into or comes out of a lock, with errors naming the field; a kind's value holds only what its drawing shows. Its functions are the same in journals and lock files, and its sketch, if it has one, is how value.sketch, art::sketch and the editor draw it.

The kinds and their data.

| key | what it does | takes |
|---|---|---|
| `HuffmanCode` | An M-ary Huffman code as its tree: #{ kind, input_base, output_base, nodes }, nodes an array of #{ parent, digit, symbol }, the root first (its parent and digit ()), then breadth first, each node's children in digit order; a leaf's symbol is the input symbol its digits from the root encode, a branch's (). | sketch: the tree, top down, each leaf's symbol under it. |
| `Maze` | A maze: #{ kind, width, height, seed, strategy, symbols }: its grid in cells (odd), the seed its corridors come from, the order (LeftHanded or RightHanded) its cells are walked in, and each cell's symbol in that order. | sketch: the corridors, and each cell's symbol as a letter. |
| `Graph` | Places and the ways between them: #{ kind, nodes, edges }, each node #{ name, glyphs, glyphset } (its name, marked-up text, unique and not empty; the names of glyphs that go with it; and the glyphset they're from, or () for the drawing's own, as graph_map's glyph_style gives it) and each edge #{ from, to, directed, text } (the two different nodes it joins, by index, one way or both, and its text, marked up, "" for none). A .graph content file is one. | sketch: each place a ring for each of its glyphs, or a dot, its name boxed beside it, the ways' lines, arrowheads on the one-way ones, and their texts. |
| `StarChart` | A sky of named stars over pages, as it's drawn: #{ kind, input_base, output_base, pages }, each page #{ name, stars, links }: its stars #{ name, point, size, label } (where it is, how far its mark reaches, where its label goes, points as [x, y]), and its links [parent, child, digit], indices into its stars. A star on more than one page has the same name on each. | sketch: the pages in a grid, each star a ring, its links, its number at its label and the page's name over it. |
| `Evidence` | What a page shows of a law over a base's symbols, never the law: #{ kind, base, facts }, each fact #{ fact, symbols, times }. Of a law that rearranges the symbols: `maps` [x, y] (x becomes y), `stays` [x] (x isn't moved), `swaps` [x, y] (each becomes the other, x ≠ y), `returns` [x], times (x is itself again after times turns, the fewest, at least 2), `cycle` [a, b, c] (a becomes b, b c, and c a), or `class` [x], times (x is in class times, 0 or 1: of a law sorting the symbols into two classes, written as a table of 0s and 1s). Of a table of how they combine: `product` [a, b, c] (a·b is c), `identity` [e] (e·x and x·e are x for every x), `undoes` [a, b] (a·b is the identity), or `order` [a], times (a, times over, is the identity, and no fewer, at least 1). times is given only on returns, order and class. A deduction lock (affine_law, operation_table, cycle_law, two_classes, index_table, residue_loom) outputs one; evidence_notes draws it. | sketch: a line of each fact: 2 -> 5, 6 stays, 1 <-> 4, 3 returns after 4, 1.2 = 4, 3 is the identity, 5 undoes 6, 2 has order 7, 1 -> 3 -> 5 -> 1, 4 is in class 1. |
| `OperationTable` | How a base's symbols combine, as a page draws it: #{ kind, base, order, cells }. order is the headers, rows' and columns' alike, in the order drawn, each symbol 0 to base - 1 once; cells is base rows of base, the cell in row i and column j being order[i]·order[j], a symbol or () for a blank. base is 2 to 27. The operation_table lock outputs one. | sketch: the grid, the headers along the top and down the side, each shown cell's symbol. |
| `Lexicon` | What a symbol set's file says of its symbols, as a lock can take it: #{ kind, base, names, associations, facts }: each symbol's name and its associations (a list of strings), and the relations the file states, each an Evidence fact with the word it's said in, #{ fact, symbols, word }, of kind maps, stays, swaps, undoes or identity. set.lexicon gives one, as does a lexicon source; a steered deduction lock takes one. | sketch: a line per symbol (its number and name), then a line per relation: red becomes gold. |
| `Concordance` | A logic grid: #{ kind, size, facets, clues }: size places (2 to 12); facets their names (2 to 5, the places' first: place, sign, name, association); clues, each #{ clue, items }, an item [facet, value] (facet 0's value a place, from 0). same [a, b] (a is b) and differ [a, b] tie items of two facets; before [a, b] (a stands somewhere before b), next_to [a, b] and right_after [a, b] (b just after a) items other than places; either [a, b, c] says a is b or c, b and c of one other facet. The concordance lock outputs one; concordance_clues draws it. | sketch: a line per clue: sign 0 = name 2, name 2 < sign 1. |

### `huffman::code(symbols, output_base), huffman::code(symbols, output_base, options), huffman::code(symbols, input_base, output_base), huffman::code(symbols, input_base, output_base, options)`

The HuffmanCode of a corpus, as the huffman lock builds its code: symbols common in it get short codes. In journals symbols is a symbols(...) value, its base the input base (given too, as lock files write it, it must match); in lock files it's an array and its base is given. The lock editor takes this as a test value.

| argument | what it does | takes |
|---|---|---|
| `symbols` | The corpus. | a symbols(base, text) value, or an array of whole numbers from 0 to input_base - 1. |
| `input_base` | With an array: its base. | a whole number from 2 to 27. |
| `output_base` | The base the code writes in: how many children a branch has, at most. | a whole number from 2 to 27. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.smoothing` | 1 | How many times every symbol of the input base counts besides its uses: with 1 every symbol has a code. | a whole number of at least 0. |

### `stars::layout(code), stars::layout(code, options)`

A HuffmanCode's tree laid out as art::huffman_stars lays out its stars: grown from the root at random angles and lengths, then tidied by forces, links never crossing. Its stars are sized by depth, the root biggest, the deepest a third its size. Gives #{ points, sizes }, a [x, y] point and a radius for each node, in the code's order.

| argument | what it does | takes |
|---|---|---|
| `code` | The tree. | a HuffmanCode. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.seed` | 0 | Which layout. | a whole number. |
| `options.variation` | 0.6 | As art::huffman_stars's. | a number from 0 to 1. |
| `options.iterations` | 150 | As art::huffman_stars's. | a whole number from 0 to 10000. |
| `options.star_size` | a seventh of how far apart the stars spread evenly would be | The root's radius. | a positive number. |
| `options.width`, `options.height` | 1000 and 800 | The box it's laid out in, from (0, 0); only its proportions matter once stars::split fits each piece. | positive numbers. |

### `stars::split(points, edges, sizes), stars::split(points, edges, sizes, options)`

A laid-out tree cut into constellations, as art::constellations cuts a chart: pieces sharing the stars they meet at, each fitted to the box from (0, 0) to (width, height), each star given a spot for its label. Gives an array of #{ stars, points, labels, pairs }, as art::constellations's pieces, points as [x, y].

| argument | what it does | takes |
|---|---|---|
| `points` | Where each star is. | an array of [x, y] points. |
| `edges` | The links, [parent, child] indices into points, making one tree. | an array of pairs. |
| `sizes` | How far each star's mark reaches, which links and labels keep clear of. | an array of numbers. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.count` | 1 | As art::constellations's count. | a whole number of at least 1. |
| `options.most_stars`, `options.split_at` | no limit, [] | As art::constellations's. | as there. |
| `options.width`, `options.height` | 1000 and 860 | The box. | positive numbers. |
| `options.label_width`, `options.label_height`, `options.label_gap` | 30, 24 and 6 | As art::constellations's. | numbers of at least 0. |

Illustrations: the files in illustrations/, with the options lock.attach or illustration(name, options) gives them and the values they draw.

| key | what it does | takes |
|---|---|---|
| `eye` | An eye stood on end, its corners top and bottom: one text's symbols round its iris as balanced-ternary glyphs, clockwise from the top, and another's filling its pupil, as large as they fit; each symbol shifted to sit round 0. One canvas, width across and length down. Draws outer, symbols in outer_base, round the iris, and inner, symbols in inner_base, in the pupil; Welcome Home's eye holds a substitution cipher's ordering and cipher text. Drawn in lid_style, ring_style, iris_style and pupil_style, TextStyles, each whole: the iris's and pupil's glyphs are their types' glyphsets' (whose A to M and N to Z are 1 to 13 and -13 to -1), the iris's at iris_style's size or smaller if the ring hasn't room, the pupil's as large as all of it fits up to pupil_style's size, each glyph set off true by its hand's glyph jitter. Unwired, rough ink pens inked as its options say and balanced ternary. | options: outer_base and inner_base (27 and 27), whole numbers from 2 to 27; length and width (1640 and 717.2), the eye's size; top_ink and bottom_ink (#09603d and #0b2a1c), its lines' gradient, top to bottom; inner_ink (#000000), the pupil's glyphs; pupil_size (40), the pupil's glyphs' size unwired; pupil (lines), how the pupil's text goes: lines, across it line under line, justified and centred, or spiral, round and round out from its middle as art::spiral_text writes it; pupil_minimum_scale (0.33), with pupil spiral, the smallest its last turn's glyphs shrink to, as a fraction of the rest. |
| `maze_glyphs` | A Maze on a grid, cell by cell: its corridors in one style and each cell's symbol (0 to 26) in another. One canvas. Draws maze, a Maze, in corridor_style and glyph_style, TextStyles, each whole: the glyphs are glyph_style's glyphset's at its size, or smaller if a cell hasn't room (0.8 of one), leant as it leans them; in balanced-ternary digits, a symbol is its digit shifted to sit round 0, in any other glyphset its letter (0 a space, 1 to 26 A to Z). Unwired, ink pens in the corridors and glyphs inks and balanced ternary as big as the cells hold. The symbol_set input, a SymbolSet, draws the cells' symbols instead when it's wired: each the set's own at its size, or smaller if a cell hasn't room, upright, in the set's own styles, or with restyle_set in glyph_style's pen. | options: cell (70), a cell's size; corridors and glyphs (#9b2318 and #2b1d12), the inks of the styles' fallbacks.; editor (empty), which commits each cell's symbol to the visual editor as EDITOR_N (with symbol_set wired); restyle_set (false), with symbol_set, draws its marks in glyph_style's pen rather than the set's own styles (a whole style in place of each of the set's, as set.text takes a style). |
| `symbol_rows` | Symbols written as the marks of a symbol set, row after row, each in a square its size across: a cipher text set out plainly, or a moon, an eye or a star a symbol. One canvas. Draws symbols (a lock value) in symbol_set, a SymbolSet; unwired, the priests'. With restyle_set, the set's marks are drawn in glyph_style's pen (a TextStyle; unwired, an ink pen in glyph_ink) rather than the set's own styles. | options: per_row (12); group (0), the marks of a row in groups of that many; size (0, the set's own); gap (14), group_gap (30) and row_gap (22); editor (empty), which commits each mark to the visual editor as EDITOR_N; restyle_set (false); glyph_ink (#2b1d12), the ink of glyph_style's fallback. |
| `star_sightings` | Sightings (star_alignment's) drawn as plates of the sky, one to each sighting: the star the others circle in the middle, round it each wandering star's orbit between broad dark bands, a tick at every house, a star in its house that month, one line up through every orbit's first house; round the orbits a band of the year's 364 days with the month filled in, thirteen month glyphs, and the year and month again under the sky; a star at each corner, a glory of rays and a ruled frame. One canvas each, size across and down. Every family of marks is a symbol set and symbols (design slots, each checked against its set): markers_set with wanderers (default 0, 1, 2 of the set) and centre (default 4), corners_set with corners (default 1 4 1 4), months_set (the priests'), month_marks_set with month_marks (13, default 0). Unwired, the dread_stars, the priests and small_marks. With restyle_set, every set's marks are drawn in glyph_style's pen (a TextStyle; unwired, an ink pen), the highlights still in blood, rather than the sets' own styles. | options: size (900); seed (0) and splatter (14), how much ink was spilt on each plate; editor (empty), which commits each mark as EDITOR.PLATE.SLOT_N; ink and blood, the inks; restyle_set (false). |
| `circular_maze` | A CircularMaze drawn round: rings of cells about its heart, walls with a gap wherever one opens on the next, the outer wall open at the entrance, and each cell's symbol in its middle: what circular_maze_lock hides a text along the one way through. One canvas, size across and down. Draws circular maze in wall_style and heart_style (TextStyles), and symbol_set, a SymbolSet, its symbols at glyph_size or smaller. Unwired, near-black pens and the fine letters in red. With restyle_set, the set's marks are drawn in glyph_style's pen (a TextStyle; unwired, an ink pen in glyph_ink) rather than the set's own styles. | options: size (900); heart (basic_eye), a glyph of the symbols glyphset in the heart, or an empty string; turned (false), each symbol turned to its ring; glyph_size (60), 0 for the set's own; editor (empty), EDITOR_RING_CELL; wall_ink and glyph_ink; restyle_set (false). |
| `spider_web` | Symbols caught in an old orb web, one in each gap, read along its spiral thread clockwise from the top spoke: the hub off the middle, spokes at odd angles, turns unevenly apart, threads sagging their own way and torn or hanging past the symbols. Nothing waits at the hub. Draws message in thread_style (a TextStyle) and symbol_set, a SymbolSet. One canvas, size across and down. With restyle_set, the set's marks are drawn in glyph_style's pen (a TextStyle; unwired, an ink pen in glyph_ink) rather than the set's own styles. | options: base (27); spokes (9), 5 to 32; size (900); sag (0.25); ragged (1), from 0 (a web spun true) to 1; seed (0); turned (true); glyph_size (40); editor (empty), EDITOR_N along the thread; thread_ink and glyph_ink (#2b1d12 and #9b2318), the inks of the thread's pen, the fine letters and glyph_style's fallback; restyle_set (false). |
| `serpent` | Symbols written along a snake's back (art::snake), from behind its head to where its tail thins, each turned to the way its body runs; with per_snake a snake for each run of symbols, one under another. Draws message in snake_style and symbol_set. One canvas, width across at most. With restyle_set, the set's marks are drawn in glyph_style's pen (a TextStyle; unwired, an ink pen in glyph_ink) rather than the set's own styles. | options: base (27); width (1000); per_snake (0); winding (1.3), 1.1 to 2; seed (0); row_gap (30); glyph_size (30); editor (empty), EDITOR_ROW_N; snake_ink and glyph_ink (#2b1d12 and #9b2318), the inks of the snake's pen, the fine letters and glyph_style's fallback; restyle_set (false). |
| `sigil` | A word drawn as one line, as sigils are: the base's symbols in a ring, clockwise from the top, and the line traced from the word's first symbol to its next and on to its last, starting in a small circle and ending in a bar across it, each return to a symbol stopping farther in. Draws word and ordering (the ring, default the symbols in order) in line_style and symbol_set. One canvas, size across and down. With restyle_set, the set's marks are drawn in glyph_style's pen (a TextStyle; unwired, an ink pen in glyph_ink) rather than the set's own styles. | options: base (27); size (700); show_ring (true), false for the line alone; bordered (false); editor (empty), EDITOR_N round the ring; line_ink and glyph_ink; restyle_set (false). |
| `orrery` | Symbols as worlds circling twin suns, a world to a symbol, each on an orbit of its own, the first symbol's innermost: a moon in its phase, a black star or a ringed world by the seed, on the line from the suns to its symbol round the rim, with dust between. Draws worlds and ordering in orbit_style and world_style (TextStyles) and symbol_set, for the rim. One canvas, size across and down. With restyle_set, the set's marks are drawn in glyph_style's pen (a TextStyle; unwired, an ink pen in glyph_ink) rather than the set's own styles. | options: base (27); size (900); show_ring (true); seed (0); stars (40), specks of dust; editor (empty), EDITOR_N round the rim; orbit_ink, world_ink and glyph_ink; restyle_set (false). |
| `steiner_wheels` | Groups of points drawn as little wheels, a wheel to every points of them, row after row: a ring with a tick at each of the base's places, the points dots at their places joined up (two by a line, three by a triangle); what steiner_triples writes a letter as. With labels, a character under each wheel. One canvas. Draws points, labels (a String) in ring_style, line_style and label_style (TextStyles). With the symbol_set input, a SymbolSet, wired, each wheel bears the set's own marks, its symbol p inside the ring at place p, so the points it joins are read off it as symbols: the whole set, of which it needs at least base. With restyle_set, the set's marks are drawn in glyph_style's pen (a TextStyle; unwired, an ink pen in ring_ink) rather than the set's own styles. | options: base (13); points (3); per_row (9); size (100); gap (24) and row_gap (24); label_size (28); ring_ink and line_ink; mark_size (0), the marks' size with symbol_set, 0 for a tenth of size; restyle_set (false). |
| `star_pages` | A StarChart page by page, a canvas each, page-sized: its constellation's name over it, each star's mark, each link's digit in balanced-ternary marks, each star numbered on its page at its label, and an index of the numbers to the names in the bottom right corner; leaves in red. Draws chart, a StarChart, in heading_style (the name, the index's heading at 0.64 of its size, the rule), line_style (links and stars, the marks reaching its glyph scale), leaf_style, digit_style (the numbers, in the index at 0.9 of its size: in balanced-ternary digits a glyph to three trits, in any other glyphset decimal), name_style and leaf_name_style, TextStyles, each whole; the index is spaced by the numbers' and names' sizes. Unwired, near-black and red ink pens, the heading in loche_upper, the numbers in balanced_ternary and the names in plain, at the sizes its options say. The star_chart's label_size should be digit_style's size. | options: width and height (1200 and 1600), the canvas; sky_x and sky_y (100 and 180), where the chart's sky starts; large_star (33), the size from which a star takes large_shape rather than small_shape; large_shape and small_shape (corona and rayed), each one of celestial, corona, orrery, rayed, sparkle or star (anything else a disc); heading_size, digit_size and name_size (44, 24 and 22), the unwired heading's, numbers' and names' sizes; index_x and index_y (600 and 1110), where the name index starts. |
| `symbol_ring` | A base's symbols in a ring, clockwise from the top, each joined by a dashed line to the symbol step on from it, round and round (base 5, step 2 is a five-pointed star; where base and step share a factor, a figure for each cycle), and in the middle the step's symbol. With bordered, each symbol round the ring is ringed and the dashes run from border to border; with center_bordered, the middle's is; the dashes stop short of the middle's symbol. One canvas, size across and down. Draws no lock value, in glyph_style (the symbols and their borders) and line_style (the dashes), TextStyles, each whole: the glyphs are glyph_style's glyphset's own, never its fallback's, at its size, or smaller if the ring hasn't room, leant as it leans them, the middle's center_scale times that; in balanced-ternary digits, a symbol is its digit shifted to sit round 0 (14 to 26 as -13 to -1), in a glyphset with a whole alphabet its letter, in capitals or else lowercase (0 a space, a gap in the ring, 1 to 26 A to Z), and in any other the glyph that far along its characters, of which it needs at least base. Unwired, ink pens in glyph_ink and line_ink and loche_upper as big as the ring holds. The symbol_set input, a SymbolSet, puts the set's own marks in place of the glyphs when it's wired: the whole set, for puzzles made from its base, its symbols in order, each at glyph_size (0, the set's own) and upright, in the set's own styles, or with restyle_set in glyph_style's pen; with base 0 the ring holds every symbol of the set, and a base bigger than the set is an error. | options: base (0), the symbols, a whole number from 2 to 27, or 0 for 27 (with symbol_set, the set's own); step (5), a whole number from 0 (no lines, and in the middle symbol 0, blank in letters) to base - 1; steps (0), 0 for every line, or how many lines of the walk from the top (0, step, 2 step...) to draw, then half the next, ending in an arrow (stopping short of the middle symbol), a walk back at the top before then drawn closed without one; bordered (true), whether the ring's symbols are ringed; center_bordered (true), whether the middle's is; size (900), the canvas's width and height; center_scale (3), the middle symbol's size over the ring's, at most half the ring's radius; dash and gap (14 and 10), a dash's and a gap's length, stretched so each line ends on a dash; glyph_ink and line_ink (#2b1d12 and #9b2318), the inks of the styles' fallbacks; glyph_size (0), with symbol_set the marks' size, 0 for the set's own; restyle_set (false), with symbol_set, draws its marks in glyph_style's pen rather than the set's own styles (a whole style in place of each of the set's, as set.text takes a style). |
| `rearranged_symbol_ring` | A base's symbols in a ring as taking step's path rearranges them: clockwise from the top, in the order symbol_ring's walk by step reaches them (0, step, 2 step...), so place k holds symbol k times step round the base (base 5, step 2 is 0 2 4 1 3; where base and step share a factor, the walk is back at the top early and the ring repeats; step 0 takes no path, and leaves every place empty), and in the middle the step's symbol. With bordered, each symbol round the ring is ringed; with center_bordered, the middle's is. It is symbol_ring's ring, with the same options laid out alike. One canvas, size across and down. Draws no lock value, in glyph_style (the symbols and their borders), a TextStyle, whole, its glyphs chosen, sized and leant as symbol_ring's. Unwired, an ink pen in glyph_ink and loche_upper as big as the ring holds. The symbol_set input, a SymbolSet, puts the set's own marks in place of the glyphs when it's wired: the whole set, for puzzles made from its base, its symbols in order, each at glyph_size (0, the set's own) and upright, in the set's own styles, or with restyle_set in glyph_style's pen; with base 0 the ring holds every symbol of the set, and a base bigger than the set is an error. | options: base (0), the symbols, a whole number from 2 to 27, or 0 for 27 (with symbol_set, the set's own); step (5), a whole number from 0 (no path: every place empty, and in the middle symbol 0) to base - 1; bordered (true), whether the ring's symbols are ringed; center_bordered (true), whether the middle's is; size (900), the canvas's width and height; center_scale (3), the middle symbol's size over the ring's, at most half the ring's radius; glyph_ink (#2b1d12), the ink of the style's fallback; glyph_size (0), with symbol_set the marks' size, 0 for the set's own; restyle_set (false), with symbol_set, draws its marks in glyph_style's pen rather than the set's own styles (a whole style in place of each of the set's, as set.text takes a style). |
| `joined_symbol_ring` | Two paths joined into one: taking first's path and then second's is taking their product's, first times second round the base (base 13, first 3 and second 5 join to 2). Two canvases, each size across and down. The first is symbol_ring's ring with two walks from the top, first's (each line to the symbol first on) in first_style and second's in second_style, and their symbols next to each other in the middle in those styles, first on the left, center_scale times the ring's, at most as big as fit in symbol_ring's middle; where both walks draw the same line (first and second the same, or adding to the base), each is moved a little to its own side. The second is the product's symbol_ring, its walk and middle symbol in joined_style. A step of 0, first, second or their product, takes no path: no lines. With bordered, each symbol round the ring is ringed and the dashes run from border to border; with center_bordered, one circle rings the middle's, both of them on the first canvas; the dashes stop short of the middle's symbols. Draws no lock value, in glyph_style (the ring's symbols and every border) and first_style, second_style and joined_style (each walk's dashes and its middle symbol), TextStyles, each whole; every glyph is glyph_style's, chosen, sized and leant as symbol_ring's. Unwired, ink pens in glyph_ink, first_ink, second_ink and joined_ink, and loche_upper as big as the ring holds. The symbol_set input, a SymbolSet, puts the set's own marks in place of the glyphs when it's wired: the whole set, for puzzles made from its base, its symbols in order, each at glyph_size (0, the set's own) and upright, in the set's own styles, or with restyle_set in the styles the glyphs would be in (the ring's in glyph_style's pen, each middle symbol in its walk's); with base 0 the ring holds every symbol of the set, and a base bigger than the set is an error. | options: base (0), the symbols, a whole number from 2 to 27, or 0 for 27 (with symbol_set, the set's own); first and second (2 and 5), whole numbers from 0 (no lines, and symbol 0, blank in letters) to base - 1; steps (0), 0 for every line, or how many lines of each walk from the top to draw, then half the next, ending in an arrow, as symbol_ring's; bordered (true), whether the ring's symbols are ringed; center_bordered (true), whether the middle's are; size (900), each canvas's width and height; center_scale (3), the middle symbols' size over the ring's; dash and gap (14 and 10), a dash's and a gap's length, stretched so each line ends on a dash; glyph_ink, first_ink, second_ink and joined_ink (#2b1d12, #9b2318, #23409b and #5f2a6e: near-black, red, blue and their purple), the inks of the styles' fallbacks; glyph_size (0), with symbol_set the marks' size, 0 for the set's own; restyle_set (false), with symbol_set, draws its marks in the illustration's styles rather than the set's own (a whole style in place of each of the set's, as set.text takes a style). |
| `graph_map` | A Graph as a map of places and the ways between them, laid out by forces (graph::layout): each place its glyphs in a row (a dot, if it has none), from the glyphset it names or glyph_style's, its name boxed beside them on whichever side is clearest, and each way a line between the places' glyphs, an arrowhead where it goes one way, its text set on the line along, beside or upright. One canvas, width by height, the map scaled down to fit if the graph needed more room. Draws graph, a Graph, in name_style (the names, wrapped at name_width), edge_style (the ways' texts, wrapped at text_width), glyph_style (the glyphs, from its glyphset unless a place names one, at its size, and the dots), box_style (the names' boxes) and line_style (the lines and arrowheads), TextStyles, each whole; names and texts are marked up. Unwired, near-black and red ink pens, the names and texts in plain, centred and at a steady pressure, the glyphs from symbols. | options: width and height (1200 and 900); label_place (along); seed (0), iterations (300) and generations (200), as graph::layout's; name_width and text_width (260 and 320); padding (10), the room in a name's box round the name; gap (14), the room kept between glyphs, names, texts and lines (half of it between a place's glyphs and its name); arrow (18), how long an arrowhead's barbs are; dot (10), how wide a place with no glyphs' dot is; name_size, edge_size and glyph_size (30, 20 and 36), the unwired styles' sizes. |
| `modular_maze` | A ring in disguise, as a map of places and the ways between them, each way so many steps long: the places are a ring's, 0 to base - 1 round it, the first the start, and each way goes its steps clockwise round the ring, but the map is laid out as graph_map lays out its map, so the ring doesn't show. The ways that pass over the start or end on it are red. A walk of any number of steps from the start, by any ways that add up to it, ends at the number's remainder over the base, having taken as many red ways as the base goes into it, and every number can be walked: every place but the start has a way in from a place before it round the ring, never passing the start, and one red way leads back into the start; the rest join pairs of places not yet joined, one way or the other, never both ways (a round trip would be the base, giving it away), all chosen by seed. Each way's text is step_text with {n} its steps and {word} them in words. One canvas, width by height, as graph_map's. Draws places (an array of place lines as graph::parse reads them, "Name" or "Name: glyph glyph", in ring order; how many there are is the base) and walks (whole numbers the ways must allow, the walks the reader will be told to take; an error if they don't), in name_style, glyph_style, box_style, edge_style and line_style as graph_map's, and the red ways in wrap_edge_style and wrap_line_style, TextStyles, each whole. Unwired, the first base of 27 placeholder names, and near-black ink pens, red for the red ways, the names and steps in plain, centred and at a steady pressure, the glyphs from symbols. | options: base (13), the places unwired, 3 to 27; edges (0), how many ways, from base to base * (base - 1) / 2, 0 for a quarter more than base, rounded; seed (0), the ways and the layout; chosen (empty), the ways instead, [from, steps] pairs, from a place 0 to base - 1 and 1 to base - 1 steps, none twice; step_text ({n}); mark_start (true), the start's name boxed twice; generations (400); width, height, label_place, iterations, name_width, text_width, padding, arrow, dot, name_size and glyph_size as graph_map's; gap (24); edge_size (24). |
| `styled_text` | Text written in a text style, wrapped into a block: a chain's content in the hand a style source gives it, drawn whole (its pen and hand, its glyphs at its size, its paragraph), the first line a glyph scale down. One canvas. Draws text, a String, in style, a TextStyle. | options: width (900), the block's width. |
| `trit_message` | Symbols in balanced-ternary marks, row after row under a heading, each shifted to sit round 0 and written in as many trits as its base needs. One canvas. Draws message, symbols in base, in heading_style (the title, in its glyphs at its size, and the rule under it), mark_style (the marks, reaching its glyph scale from their lines, the rows three of them apart) and line_style, TextStyles, each whole. Unwired, red and near-black ink pens, the heading in loche_upper. | options: base (3), the symbols' base, a whole number from 2 to 27; title (MESSAGE), the heading; per_row (36), marks a row; width (1200), the canvas's width; heading_size and mark_size (44 and 30), the unwired heading's and marks' sizes. |
| `hidden_message` | A secret picked out of a plain text: the secret's letters found in order wherever they come ("secret" in "SECts RETurn"), in either case, its blanks skipped, and the plain text written as a block, the secret's letters in a style of their own; each run of them is one span, blanks between them included, so lines under or through them run on across it. One canvas, width across, the first line a glyph scale down. Draws plain_text and secret, Strings, in plain_style (the text, its pen, glyphs, size and paragraph; its spans too) and secret_style (the secret's letters), TextStyles: plain_style whole, secret_style's pen whole and what its type sets over the plain text's, so the secret keeps the text's glyphs and size unless it gives its own; the text's own marks are written as they are. A secret the text doesn't hold is an error naming the letter it ran out at; a blank secret marks nothing. Unwired, near-black and red ink pens in plain, the secret underlined. | options: width (900), the block's width; placement (first): first, each letter the first that fits after the last, or spread, each the first at or past its share of the text that leaves room for the rest; plain_size (30), the unwired plain text's size; plain_ink and secret_ink (#2b1d12 and #9b2318), the inks of the styles' fallbacks. |
| `evidence_notes` | An Evidence written out as a reader's notes: each maps fact a row of its two marks, an arrow between, as it was to as it became; every other fact (or all of them, without table) a sentence in a voice (lib/clues, a content file), calling the symbols by their names or what they stand for. Facts keep the evidence's order, rows first. One canvas. Draws evidence in symbol_set (unwired, seven_signs), the marks in the set's own styles or with restyle_set in glyph_style's pen, the notes and arrows in note_style (unwired, an ink pen in plain). An error when the evidence's base isn't the set's. | options: voice (voice_scholar), a content file's name; refer (name): name or association; seed (0), which phrasing; table (true); width (1000), the notes'; size (0, the set's own); note_size (28); row_gap (22); arrow (18), the barbs' length; editor (empty), committing each mark as EDITOR_ROW_0 and EDITOR_ROW_1; restyle_set (false); glyph_ink and note_ink (#2b1d12). |
| `symbol_legend` | A key to a symbol set: each mark with its name beneath it, and if asked what it stands for and its number (0 first): what a reader needs to number the signs. One canvas, its corner at the first cell's. Draws symbols (which, in order; unwired or [], all of the set's) in symbol_set (unwired, seven_signs), the marks in the set's styles or with restyle_set in glyph_style's pen, the names in name_style (unwired, an ink pen in plain, centred). | options: per_row (7); group (0) and group_gap (30), as symbol_rows's; size (0, the set's own); cell (0: twice the size), each mark's cell across; gap (14) and row_gap (30); names (true); associations (false); numbers (false); name_size (22); editor (empty); restyle_set (false); glyph_ink and name_ink (#2b1d12). |
| `operation_table` | An OperationTable as a table ruled by hand: the headers along the top and down the side after a double rule, each shown cell's mark, a corner mark (a dot in a ring) for the operation. Blanks are left empty, smudged (a hatched blot) or torn (a ragged hole), each picked by seed. One canvas. Draws table in symbol_set (unwired, seven_signs; an error when the table's base is more than the set's), the marks in the set's own styles or with restyle_set in glyph_style's pen, the rules in line_style's (unwired, ink pens in glyph_ink and line_ink). | options: size (0, the set's own), the marks'; cell (0, 1.5 times size), a cell's side; blanks (empty): empty, smudged or torn; seed (0), the smudges and tears; editor (empty), committing each mark as EDITOR_ROW_COL (the headers' row or column -1); restyle_set (false); glyph_ink and line_ink (#2b1d12). |
| `seal_turnings` | A seal with its symbols round its rim and a pointer over the top, and under it a word of marks for each of turnings's words: a clockwise arrow for each r, a mirror line with an arrow either side for each f, the words per_row to a row. The seal is centred over the words. One canvas. Draws turnings (a String of r's and f's, words parted by spaces; an error for any other letter) with symbol_set's first signs symbols (unwired, seven_signs), in the set's own styles or with restyle_set in glyph_style's pen, the seal and marks in line_style's. | options: signs (0, the set's base), how many round the rim, from 3 to the set's base; radius (0, from the size and signs); size (0, the set's own), the marks'; mark (30), a turn or flip mark's size; mark_gap (8), between marks; gap (40), between words; row_gap (24); per_row (4), words to a row, at least 1; restyle_set (false); glyph_ink and line_ink (#2b1d12). |
| `cycle_ring` | A rearrangement drawn as its symbols round a ring, an arrow from each to what it becomes, bowed so two that trade places get an arrow each, a small ring beside one that stays; the cycles' arrows alternate between two inks, so each reads as one. What cycle_law shows. One canvas, the ring's top-left corner at its origin. Draws rearrangement (a lock value of symbols or an array, symbol 0's first) with symbol_set's marks (unwired, seven_signs; an error when it has more than the set), in the set's own styles or with restyle_set in glyph_style's pen, the arrows in line_style and alt_style (unwired, ink pens in line_ink and alt_ink). | options: radius (0, from the size and symbols); size (0, the set's); bend (0.2); editor (empty); restyle_set (false); glyph_ink and line_ink (#2b1d12); alt_ink (#8b1a1a). |
| `counting_out` | A ring of stones, each with a symbol, as the counting_out lock lays a text out: places numbered from 1 clockwise, a pointer at the first, an arrow inside showing which way the count goes. One canvas, the ring's top-left corner at its origin. Draws ring (a lock value of symbols or an array) with symbol_set's marks (unwired, the letters, base 27), in the set's own styles or with restyle_set in glyph_style's pen; stones, pointer and arrow in line_style, numbers in number_style (unwired, an ink pen in line_ink, plain). | options: radius (0, from the size and stones); size (0, the set's); numbers (true); number_size (20); editor (empty); restyle_set (false); glyph_ink and line_ink (#2b1d12). |
| `change_ringing` | A method rung out as a ringing table: a row of the bells' marks for each change from rounds, row numbers down the side, and one bell's path drawn through the rows as its blue line. The rows run until rounds come back (shown once more), or rows of them, in columns of per_column. One canvas, its corner at the first row's number. Draws method (place notation, a String) for bells bells (0: symbol_set's base) with symbol_set's marks (unwired, seven_signs), in its own styles or with restyle_set in glyph_style's pen; numbers in number_style (plain), the line in line_style (unwired, an ink pen in line_ink). | options: bells (0); rows (0, until rounds); per_column (0, one column); size, gap and row_gap (0, from the set's size); column_gap (60); line_bell (0), whose path; numbers (true); number_size (18); restyle_set (false); glyph_ink (#2b1d12); line_ink (#8b1a1a). |
| `calendar_leaf` | A leaf torn from an odd calendar, as calendar_reckoning gives one: the anchor's month ruled out in weeks, the week's marks across the top, the days numbered in their places and the anchor ringed, the month and year above and the months' lengths below (lengths: false leaves them off). One canvas, its corner at the heading. Draws months, anchor ("day/month/year") and anchor_day (a lock value of one symbol, an array or a number), the week the base of symbol_set's marks (unwired, seven_signs), in its own styles or with restyle_set in glyph_style's pen; rules in line_style, the ring in ring_style, numbers and words in number_style (unwired, ink pens in line_ink and ring_ink, plain). | options: leap (0), the lock's; size (0, the set's); cell (0, from the size); lengths (true); number_size (18); editor (empty); restyle_set (false); glyph_ink and line_ink (#2b1d12); ring_ink (#8b1a1a). |
| `power_table` | A table of a number's powers counting round a prime, as index_table shows one: the powers 0 to p - 2 along the top row, under each what it gives where the evidence says, the rest blank, in rows of per_row columns ruled by hand, each row's two lines labelled power_word and value_word (labels: false leaves them off). One canvas, its corner at the first row's labels. Draws powers (an Evidence of maps facts, power -> number) in number_style, rules in line_style (unwired, ink pens in ink, plain). | options: per_row (0, all in one row); cell (0, from number_size); number_size (20); labels (true); power_word (power); value_word (gives); ink (#2b1d12). |
| `residue_loom` | A loom's cloth as residue_loom shows it: weft rows crossing warp columns, over and under by turns, a cell at each crossing, the cells shown left open with their numbers in them and the rest woven shut, rows and columns numbered from 0 (labels: false leaves them off). One canvas, its corner at the labels' corner. Draws loom (an Evidence of maps facts, number -> cell, round rows × columns) with the threads in thread_style and the numbers in number_style (unwired, ink pens in thread_ink and ink, plain). | options: rows and columns (0: the squarest split of the evidence's base sharing no factor); cell (0, from number_size); number_size (18); labels (true); thread_ink (#6b4a2b); ink (#2b1d12). |
| `kamea_sigil` | A sigil over a planetary square, as magic_square gives one: the square ruled out with the numbers it shows, each in its cell's upper left (show_square: false leaves the square off), and one line from cell centre to cell centre, from a small circle to a bar across it, a dot at each corner and a small loop where a cell comes twice running. One canvas, the square's top-left corner at its origin. Draws square and trace (as magic_square writes them), the square in line_style and number_style (unwired, an ink pen in ink, plain), the sigil in sigil_style (unwired, an ink pen in sigil_ink). | options: cell (0, from number_size); number_size (22); show_square (true); dot (0, from the cell); ink (#2b1d12); sigil_ink (#8b1a1a). |
| `knot_rows` | Rows of knots on threads, as weavers_rule writes them: each row a thread across, each knot tied (1, a heavy knot) or plain (0, a small ring), the warp threads down through them, rows numbered from first down the left (numbers: false leaves them off). One canvas, its corner at the first row's number. Draws rows (rows of 0 and 1, spaces between, a String) in thread_style and knot_style (unwired, ink pens in thread_ink and ink), the numbers in number_style (plain). | options: gap (34); row_gap (40); knot (0, from the gap); numbers (true); first (1); number_size (18); thread_ink (#8a6a4a); ink (#2b1d12). |
| `vigil_candles` | Candles at a vigil, as vigil_candles leaves them: each a taper with its wick, a flame over the lit ones, in a grid (rows by columns) or round a ring (board ring, the first at the top, clockwise), each numbered from 1 beneath (numbers: false leaves them off). One canvas, its corner at the board's. Draws vigil (one vigil's candles, 1 lit and 0 dark, in reading order, a String) in candle_style, the flames in flame_style and the numbers in number_style (unwired, ink pens in ink and flame_ink, plain). An error when a grid's rows by columns aren't the vigil's candles. | options: board (grid): grid or ring; rows and columns (3); gap (70); radius (0, from the gap and candles); height (46); numbers (true); number_size (16); ink (#2b1d12); flame_ink (#8b1a1a). |
| `concordance_clues` | A Concordance's clues written out, a numbered clue to a line (wrapped at width), each in a voice (lib/clues: same, at, differ, not_at, before, next_to, right_after, either and either_at), signs drawn as their marks within the line, names the set's names, associations each symbol's first, places words ("third"); other facets "facet 3". One canvas, its corner at the first line's left. Draws concordance with symbol_set's marks (unwired, seven_signs; an error when it has fewer than the concordance's places), in its own styles or with restyle_set in glyph_style's pen; words in note_style (unwired, an ink pen in note_ink, plain). | options: voice (voice_scholar), a content file's name; seed (0), which phrasing; numbered (true); width (1000); size (0: note_size and a half); note_size (28); line_gap (14); row_gap (14), more between clues; restyle_set (false); glyph_ink and note_ink (#2b1d12). |
| `banded_disc` | A disc of rings within rings, as old diagrams of the heavens draw them, banded as its bands option lists from the outside in: each a map whose kind's key gives where it's drawn as a share of the disc's radius (1 the edge). rule: r, a ruled circle (double: true rules a finer one gap, 0.026, inside); ticks: [inner, outer], count (364) ticks, every every-th (28, 0 for none) reaching to long; solid: [inner, outer], a ring of solid ink; text: r, the inscription, as many whole words of it over and over as go round at size (0.08), in text_style (a TextStyle) at that size; marks: r, a ring of medallions size (0.2) across, the symbols of symbol_set (a SymbolSet) in them, or with none count (the whole set) of its own in order, clockwise from the top; star: r, a star polygon of points (13) joining every step-th (5); eye: r, an eye at the heart r across, looking toward look (a quarter turn, down). Any band takes red (false), to be drawn in blood (but text, in text_style's ink), weight (1), its pen heavier or lighter, and turn (0), to start that share of a turn round; a band naming no kind, or two, or a setting bands don't take, is an error. One canvas, size across and down. Draws inscription (a string; unwired, empty, and the text band is left out), symbols (unwired, none) and symbol_set (unwired, the priests'). With restyle_set, the set's marks are drawn in glyph_style's pen (a TextStyle; unwired, text_style's pen) rather than the set's own styles. | options: size (600); bands (a table of the thirteen: a double rule, the days ticked, a solid ring, the inscription, a double rule, thirteen medallions, a rule, the thirteen-pointed star three ways, a double rule and an eye); seed (0), the eye's; editor (empty), each mark committed to the visual editor as EDITOR_BAND_K; ink and blood; restyle_set (false). |
| `lineage_tree` | A Graph drawn as a lineage, a family tree or a line of teachers, laid out by graph::tree: each way from a parent to a child, generations in rows down the canvas (or across it, by direction), each place its name, wrapped at name_width and centred, each parent joined to its children by a line down, across and down. A way written both ways (A -- B) is dashed, a doubtful descent; a second parent's way, or one back up the tree, goes round the rows between. A way's text is set beside the line down to its child. Each root, a place with no parent, has an asterisk over its name when root_mark. One canvas, width across, the tree centred across it and scaled down to fit width by height if it needs more room. Draws graph, a Graph, in name_style (the names), text_style (the ways' texts), line_style (the lines) and mark_style (the roots' asterisks, laid flat and outlined), TextStyles, each whole; names and texts are marked up. Unwired, near-black and red ink pens at a steady pressure, the names and texts in plain, centred. | options: width and height (1000 and 1200); direction (down); gap (16), between neighbours; level_gap (34), between generations; name_width (110); name_size and text_size (15 and 12), the unwired styles' sizes; padding (5), round a name; dash (5), a dashed way's dashes; root_mark (true); mark_size (22), the asterisks across. |
| `timeline` | Lives, reigns or ages drawn as bars against a scale of years: each entry a bar from its from year to its to year, its name and its first year in brackets at its start and its last year in brackets at its end, a moment (no to) a dot; entries side by side in as few lanes as they fit without touching, the earliest first. The years go down the page with the lanes across it, or across with the lanes down it (direction), a year written every step along the scale's side, a rule across the lanes at each and a dashed one halfway to the next when ruled. One canvas, scaled down to fit width by height. Draws entries (an array of #{ name, from, to }, to left out for a moment; or text, an entry a line, "Name: 612-698", "Name: 980" or "Name: 1020 to 1093", lines starting # left out) in name_style (the names, wrapped at the lane when years go down), year_style (the scale's years and the entries'), bar_style (the bars and dots) and rule_style (the rules), TextStyles, each whole. Unwired, red and near-black ink pens, the text in plain. | options: width and height (1000 and 1400); direction (down or across); from and to (0 and 0: the entries' own, rounded out to step), the scale's ends; step (100); suffix (""), written after every year, an era's letter; length (1250), the scale's length on the page; lane (84), how far apart lanes are; gap (8), kept between entries in a lane; bar (2.5), how thick a bar is; ruled (true); name_size and year_size (14 and 14). |

```rhai render=graph_map
let g = graph::parse("Paper Mazes: basic_eye\nSaint's Rest: ploughdiem\nPaper Mazes -> Saint's Rest: follow the _red thread_\nSaint's Rest -- The Cloister: down the bell stair");
page.add(illustration("graph_map", #{ width: 700.0, height: 420.0, seed: 2 }).run(#{ graph: g })[0]);
```

![graph_map](images/graph_map.svg)

```rhai render=modular_maze
let maze = illustration("modular_maze", #{ base: 7, edges: 9, seed: 2, width: 700.0, height: 460.0, name_size: 24.0 });
page.add(maze.run(#{ walks: [16] })[0]);
```

![modular_maze](images/modular_maze.svg)

```rhai render=hidden_message
let hm = illustration("hidden_message", #{ width: 600.0, plain_size: 24.0 });
page.add(hm.run(#{ plain_text: "Sects return to the stones each winter.", secret: "secret" })[0]);
page.add(hm.run(#{ plain_text: "Lorem ipsum dolor sit amet, consectetur adipiscing elit.", secret: "dolor sit", secret_style: #{ type: #{ strike: "scribble" } } })[0].translate_by(vec2(0, 60)));
```

![hidden_message](images/hidden_message.svg)

```rhai render=evidence_notes
let shown = #{ kind: "Evidence", base: 7, facts: [#{ fact: "maps", symbols: [2, 5] }, #{ fact: "maps", symbols: [0, 3] }, #{ fact: "stays", symbols: [6] }, #{ fact: "swaps", symbols: [1, 4] }] };
page.add(illustration("evidence_notes", #{ width: 640.0, size: 40.0, note_size: 22.0 }).run(#{ evidence: shown })[0]);
```

![evidence_notes](images/evidence_notes.svg)

```rhai render=symbol_legend
page.add(illustration("symbol_legend", #{ size: 40.0, cell: 96.0, name_size: 16.0, numbers: true }).run()[0]);
```

![symbol_legend](images/symbol_legend.svg)

```rhai render=operation_table
let shown = tables::blank(tables::dihedral(3), [[1, 2], [2, 4], [3, 3], [4, 0], [5, 5], [0, 5]]);
page.add(illustration("operation_table", #{ size: 30.0, cell: 46.0, blanks: "smudged" }).run(#{ table: shown })[0]);
```

![operation_table](images/operation_table.svg)

```rhai render=seal_turnings
page.add(illustration("seal_turnings", #{ size: 30.0, mark: 22.0, gap: 26.0 }).run(#{ turnings: "frrrfrfr rrfrr rrfr rfrffrr" })[0]);
```

![seal_turnings](images/seal_turnings.svg)

```rhai render=cycle_ring
page.add(illustration("cycle_ring", #{ size: 34.0 }).run(#{ rearrangement: [2, 6, 1, 5, 4, 3, 0] })[0]);
```

![cycle_ring](images/cycle_ring.svg)

```rhai render=counting_out
page.add(illustration("counting_out", #{ size: 30.0, number_size: 16.0 }).run(#{ ring: symbols(27, "HUNT THE WREN") })[0]);
```

![counting_out](images/counting_out.svg)

```rhai render=change_ringing
page.add(illustration("change_ringing", #{ bells: 5, size: 22.0, number_size: 14.0, per_column: 11, line_bell: 2 }).run(#{ method: "5.1" })[0]);
```

![change_ringing](images/change_ringing.svg)

```rhai render=calendar_leaf
page.add(illustration("calendar_leaf", #{ size: 26.0, number_size: 16.0 }).run(#{ months: "31 28 31 30", anchor: "17/2/1", anchor_day: 4 })[0]);
```

![calendar_leaf](images/calendar_leaf.svg)

```rhai render=power_table
let shown = #{ kind: "Evidence", base: 11, facts: [#{ fact: "maps", symbols: [1, 2] }, #{ fact: "maps", symbols: [7, 7] }] };
page.add(illustration("power_table", #{ number_size: 18.0 }).run(#{ powers: shown })[0]);
```

![power_table](images/power_table.svg)

```rhai render=residue_loom
let shown = #{ kind: "Evidence", base: 28, facts: [#{ fact: "maps", symbols: [0, 27] }, #{ fact: "maps", symbols: [9, 5] }] };
page.add(illustration("residue_loom", #{ rows: 4, columns: 7, cell: 40.0, number_size: 16.0 }).run(#{ loom: shown })[0]);
```

![residue_loom](images/residue_loom.svg)

```rhai render=kamea_sigil
page.add(illustration("kamea_sigil", #{ cell: 70.0, number_size: 18.0 }).run(#{ square: "8 . ./. 5 ./4 . 2", trace: "0 4 8 6 2" })[0]);
```

![kamea_sigil](images/kamea_sigil.svg)

```rhai render=knot_rows
page.add(illustration("knot_rows", #{ gap: 30.0, row_gap: 34.0, number_size: 16.0 }).run(#{ rows: "01110100111 10111000011 11011011001" })[0]);
```

![knot_rows](images/knot_rows.svg)

```rhai render=vigil_candles
let candles = illustration("vigil_candles", #{ gap: 56.0, height: 36.0 });
page.add(candles.run(#{ vigil: "101110010" })[0]);
page.add(illustration("vigil_candles", #{ board: "ring", gap: 56.0, height: 36.0 }).run(#{ vigil: "1011001" })[0].translate_by(vec2(260, 0)));
```

![vigil_candles](images/vigil_candles.svg)

```rhai render=concordance_clues
let grid = concordance::make([[0, 1, 2, 3], [2, 0, 3, 1], [2, 0, 3, 1]], #{ facets: ["place", "sign", "name"], seed: 3 });
page.add(illustration("concordance_clues", #{ width: 640.0, note_size: 20.0 }).run(#{ concordance: grid })[0]);
```

![concordance_clues](images/concordance_clues.svg)

```rhai render=lineage_tree
let g = graph::parse("Catherine of Dalbrook -> Marcus the Bloody\nCatherine of Dalbrook -> Everard the Kind\nMarcus the Bloody -> Lennart of the Fens\nMarcus the Bloody -> Alys\nEverard the Kind -> Ronan the Pale\nThe Solemn Strider -> Veloria of Ewell\nVeloria of Ewell -> Ronan the Pale\nVeloria of Ewell -- Dennira the Pyre");
page.add(illustration("lineage_tree", #{ width: 700.0, height: 400.0, name_size: 17.0 }).run(#{ graph: g })[0]);
```

![lineage_tree](images/lineage_tree.svg)

```rhai render=timeline
let lives = "Catherine of Dalbrook: 612-698\nMarcus the Bloody: 655-731\nEverard: 690-770\nAlys: 720-760\nThe Burning: 790\nRonan the Pale: 760-840";
page.add(illustration("timeline", #{ width: 700.0, height: 420.0, length: 340.0, step: 50, suffix: "V", lane: 110.0, name_size: 16.0, year_size: 14.0 }).run(#{ entries: lives })[0]);
```

![timeline](images/timeline.svg)

### `graph::parse(text)`

The Graph a .graph file's text writes, as content(name) reads a content/NAME.graph file. A line is a place, `Name`, `Name: glyph glyph` (its glyphs by name, from the drawing's glyphset) or `Name: glyphset "text"` (each of the text's characters a glyph of that glyphset, blanks left out: `Saint's Rest: thirteen_black_priests "4A0Ef"`), or a way, `A -> B` (one way) or `A -- B` (both ways), the arrow with a space either side, then `: text` if it has any; an indented line carries on the line above, # lines are comments, and blank lines are nothing. A way can name a place no line gives; places come in the order they're first named. Names can't hold a colon. Errors name the line: a place given two lines, a way from a place to itself, a line that's neither.

| argument | what it does | takes |
|---|---|---|
| `text` | The graph, a line at a time. | a string. |

### `graph::layout(graph, sizes), graph::layout(graph, sizes, options)`

A Graph laid out by forces, as graph_map lays out its map: the places' boxes pushed apart and the ways pulled to length, each way long enough for its text, each place's name, if it's given one, beside its box, then the best of four seeded starts kept and tidied, so nothing overlaps, and fitted to the box, which grows in proportion if the graph needs more room. With generations, the starts are evolved before they're fitted: a population of layouts, its places moved, swapped and drawn toward their neighbours, the ones with the fewest crossings, the shortest lines and the most room between things kept and bred from, generation after generation; the best of them, tidied, is kept if it's better than the best start, then spread out to fill the box. Gives #{ points, size, edges, names }: each box's centre ([x, y]), the size used ([width, height]), each edge's #{ start, end, label, angle, pieces }: where its line leaves its first box and meets its second (gap short of each), the middle of its text, how far to turn the text (0 upright; otherwise the line's angle, folded so text reads left to right), and the line's pieces, [[x, y], [x, y]] each, broken round any text or name set over it; and each name's centre ([x, y], or () for a place without one). A name goes half a gap from its place's box, on whichever of eight sides (right, left, under, over, then the corners) is clearest of the lines, texts, boxes and other names. Ways joining the same two places are drawn side by side.

| argument | what it does | takes |
|---|---|---|
| `graph` | What to lay out. | a Graph. |
| `sizes` | Each place's box. | an array of [width, height], one for each node. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.labels` | none | Each way's text's size; () for a way with none. | an array of [width, height] or (), one for each edge. |
| `options.names` | none | Each place's name's size, to set beside its box; () for a place without one. | an array of [width, height] or (), one for each node. |
| `options.label_place` | along | Where a way's text goes: along, turned to its line, which breaks for it; beside, above the line; upright, level across the line, which breaks round it. | along, beside or upright. |
| `options.gap` | 12 | The room kept between boxes, texts, names and lines; half of it between a box and its name. | a number of at least 0. |
| `options.width`, `options.height` | 1000 and 800 | The box to lay it out in, from (0, 0). | positive numbers. |
| `options.seed` | 0 | Which layout. | a whole number. |
| `options.iterations` | 300 | How many steps the forces take. | a whole number up to 5000. |
| `options.generations` | 0 | How many generations the layout is evolved for after the forces, for fewer crossings, shorter lines and more room; 0 doesn't evolve it. Each hundred takes about a tenth of a second for a dozen places. | a whole number up to 2000. |

```rhai render=graph_layout
let g = graph::parse("A -> B: north\nB -> C: east\nC -- A: home");
let sizes = [[16, 16], [16, 16], [16, 16]];
let names = [[40, 30], [40, 30], [40, 30]];
let laid = graph::layout(g, sizes, #{ labels: [[50, 16], [40, 16], [50, 16]], names: names, width: 400, height: 240 });
for (p, k) in laid.points {
	page.add(new_circle(vec2(p[0], p[1]), 8), PEN);
	let at = vec2(laid.names[k][0], laid.names[k][1]);
	page.add(new_rectangle(at, names[k][0], names[k][1]), PEN);
	let name = write_line(g.nodes[k].name, vec2(0, 0), TEXT);
	page.add(name.translate_by(at - name.bounds().center));
}
for edge in laid.edges {
	for piece in edge.pieces {
		page.add(new_line(vec2(piece[0][0], piece[0][1]), vec2(piece[1][0], piece[1][1])), RED_PEN);
	}
	page.add(new_circle(vec2(edge.label[0], edge.label[1]), 4), RED_PEN);
}
```

![graph_layout](images/graph_layout.svg)

### `graph::tree(graph, sizes), graph::tree(graph, sizes, options)`

A Graph's ways from parent to child laid out as a tidy tree, a lineage: generations in rows, each place over its children, every subtree packed as close beside its neighbours as their widths let it, a parent centred over its first and last child, separate trees side by side. A child's first way in (that doesn't make a loop) is its tree's; any other way, a second parent or one back up the tree, is laid out too, its line going round the rows between. Gives #{ points, size, depths, edges }: each place's box's middle ([x, y]), the size used from (0, 0) ([width, height]), each place's generation (0 for a root), and each way's #{ index, from, to, tree, points }: which of the graph's edges it is, its two places, whether it's the tree's, and its line as [x, y] points, down from the parent's box to halfway to the next row, across, and down to the child's box (an extra way leaves and meets the boxes a little off their middles, toward each other, and runs a quarter of the gap further, so it stays clear of the tree's lines).

| argument | what it does | takes |
|---|---|---|
| `graph` | What to lay out; each edge from a parent to a child. | a Graph. |
| `sizes` | Each place's box. | an array of [width, height], one for each node. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.gap` | 12 | The room between neighbours in a generation; twice it between trees. | a number of at least 0. |
| `options.level_gap` | 36 | The room between one generation's row and the next. | a number of at least 0. |
| `options.direction` | down | Which way the generations run: down, up, right or left. | down, up, right or left. |

```rhai render=graph_tree
let g = graph::parse("Ada -> Bel\nAda -> Cy\nBel -> Dee\nBel -> Eli\nCy -> Fen\nGus -> Fen");
let sizes = [];
for n in g.nodes { sizes.push([60, 24]); }
let laid = graph::tree(g, sizes, #{ gap: 16, level_gap: 30 });
for (p, k) in laid.points {
	let at = vec2(p[0], p[1]) + vec2(10, 10);
	page.add(new_rectangle(at, 60, 24), PEN);
	let name = write_line(g.nodes[k].name, vec2(0, 0), TEXT);
	page.add(name.translate_by(at - name.bounds().center));
}
for e in laid.edges {
	let points = [];
	for p in e.points { points.push(vec2(p[0], p[1]) + vec2(10, 10)); }
	page.add(new_polyline(points), if e.tree { PEN } else { RED_PEN });
}
```

![graph_tree](images/graph_tree.svg)

### `evidence::holds(fact, law)`

Whether a fact is true of a law: true or false. A law is a rearrangement, an array where law[x] is what x becomes, or a table of how symbols combine, an array of rows where law[a][b] is a·b (an OperationTable's cells, full, in symbol order). A fact about the other sort of law is false of it.

| argument | what it does | takes |
|---|---|---|
| `fact` | The fact. | a fact of an Evidence. |
| `law` | The law. | an array of whole numbers, each from 0 to its length - 1; or an array of as many such arrays. |

### `evidence::fits(evidence, law)`

Whether every fact of the evidence holds of the law. An error when the law's length isn't the evidence's base.

| argument | what it does | takes |
|---|---|---|
| `evidence` | What's shown. | an Evidence. |
| `law` | The law. | a table, as evidence::holds takes. |

### `evidence::fitting(evidence, laws)`

The indices of the laws that fit the evidence, ascending: what a deduction lock's candidates count.

| argument | what it does | takes |
|---|---|---|
| `evidence` | What's shown. | an Evidence. |
| `laws` | The laws a reader would weigh. | an array of tables. |

### `evidence::choose(law, laws), evidence::choose(law, laws, options)`

The evidence a page shows of `law`: true facts, chosen by seed, each ruling out at least one of `laws` still standing, until only `law` fits; then spare more. A table's facts are product, identity, undoes and order; a rearrangement's the others; an error names a kind given about the wrong sort. The facts keep the order they were chosen in, a reader's best order. An error when the facts of the kinds allowed run out with other laws still fitting ("3 laws still fit every maps fact; allow other kinds"), when law isn't one of laws, or when two laws are the same.

| argument | what it does | takes |
|---|---|---|
| `law` | The law the evidence is of. | a table, as evidence::holds takes. |
| `laws` | Every law a reader would weigh, law among them. | an array of laws of law's sort, all one length, from 2 to 1024. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.kinds` | ["maps"] | The kinds of fact it may use, all about law's sort. | an array of maps, stays, swaps and returns; or of product, identity, undoes and order. |
| `options.seed` | 0 | Which facts. | a whole number. |
| `options.spare` | 0 | How many more true facts to add, past the fewest that single law out. | a whole number of at least 0. |
| `options.known` | none | What the reader knows already (a steered lock's lexicon::evidence): laws it rules out stand from the start, and its facts are never shown. An error when law doesn't keep them. | an Evidence of law's base. |

```rhai
let laws = [[0, 1, 2], [1, 2, 0], [2, 0, 1]];
evidence::choose(laws[1], laws);   // #{ kind: "Evidence", base: 3, facts: [#{ fact: "maps", symbols: [..] }] }
```

### `lexicon::evidence(lexicon), lexicon::evidence(lexicon, options)`

A Lexicon's relations as an Evidence of its base, those of the kinds given: what a law steered by it must keep, for evidence::fits and evidence::choose's known. An error for a lexicon of one symbol.

| argument | what it does | takes |
|---|---|---|
| `lexicon` | The lexicon. | a Lexicon. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.kinds` | all | The kinds of relation to take. | an array of maps, stays, swaps, undoes and identity. |

### `lexicon::named(lexicon, name)`

The number of the symbol of that name; an error naming every symbol when there's none.

| argument | what it does | takes |
|---|---|---|
| `lexicon` | The lexicon. | a Lexicon. |
| `name` | The name. | a string. |

```rhai
let lex = symbol_set("seven_signs").lexicon;
lexicon::named(lex, "gate");   // 3
```

### `concordance::solve(concordance), concordance::solve(concordance, options)`

The ways a Concordance's clues can be met, at most limit: each a list per facet of what stands at each place, place 0's first (facet 0's is 0, 1, 2, ...). One, for a puzzle with one answer; a native search, quick to 9 places and 4 facets.

| argument | what it does | takes |
|---|---|---|
| `concordance` | The grid. | a Concordance. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.limit` | 2 | The most to find: 2 says whether there's exactly one. | a whole number of at least 1. |

### `concordance::make(solution), concordance::make(solution, options)`

A Concordance whose clues leave one solution, this: true clues of the kinds given, added in an order the seed shuffles until one solution is left, then each that can go taken away; then spare more. An error when every true clue of the kinds together leaves more than one.

| argument | what it does | takes |
|---|---|---|
| `solution` | What stands at each place, a list per facet, the places' first. | 2 to 5 arrays of 2 to 12 whole numbers, each holding 0 to its length - 1 once, the first in order. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.facets` | place, sign, name, association, colour, as many as there are | The facets' names. | an array of strings, one per facet. |
| `options.kinds` | all | The kinds of clue it may use. | an array of same, differ, before, next_to, right_after and either. |
| `options.seed` | 0 | Which clues. | a whole number. |
| `options.spare` | 0 | How many more true clues to add. | a whole number of at least 0. |

```rhai
let grid = concordance::make([[0, 1, 2], [2, 0, 1], [1, 2, 0]], #{ facets: ["place", "sign", "name"] });
concordance::solve(grid);   // [[[0, 1, 2], [2, 0, 1], [1, 2, 0]]]
```

### `art::sketch(value)`

A value kind's default drawing as a parts map for canvas.add(parts, styles): each part a path (a StarChart's links and stars, a HuffmanCode's links and nodes, a Maze's corridors, a Graph's name boxes, glyphs, lines and arrows), plus labels, an array of #{ at, text } to write, and label_size, how big to write them, in the drawing's units.

| argument | what it does | takes |
|---|---|---|
| `value` | What to draw. | a value kind's data whose kind has a sketch. |

## Journals and Their Files

A journal is a directory: its manifest, journal.json; its entries, entries/NAME.rhai, each a script building a journal_entry of pages; and files of its own, each kind in a directory of its own: locks/, helpers/, layouts/, illustrations/, chains/ and lib/ (rhai files), styles/ and glyphsets/ (NAME.json), brushes/ (NAME.yaml, Darkly brushes: see Brush files), symbolsets/ (NAME.json or NAME.rhai: see Symbol set files), content/ (NAME.txt, a String; NAME.md, Markdown; NAME.json, Symbols: { base, text }, with strict: true or not, or { base, symbols }; or NAME.graph, a Graph), images/ (NAME.png or NAME.jpg, pictures for image(name)), and checks/ (NAME.rhai, scripts that test the journal's puzzles: see journalbuild --check-locks). They stand in front of the built-in library's, webapp/library/, which has the same directories: a journal's file stands in for the library's of the same name. Beside them, edits/ENTRY.json holds the visual editor's edits to the canvases entry ENTRY commits to it (canvas.commit_to_editor); the library has none. Each entry runs on its own, sharing the journal's files but not code with the other entries.

Content can also be linked: kept outside the journal, in files and folders journal.json's linked_content names, and read when content(name) asks for it, so each build (or, in the web editor, each run) sees it as it is then. A linked folder gives the content files directly inside it (NAME.txt, NAME.md, NAME.json and NAME.graph, as content/ does); a linked file gives itself, named for its name without its extension. Linked content stands in front of the journal's own content, earlier links in front of later ones, so content the journal keeps of the same name is used where a link isn't there. A link that isn't there gives nothing, and journalbuild warns of it. The web editor reads links through the file or folder the user picks for each (in browsers that can read the user's files: Chrome and Edge), again whenever they change; it never saves or exports their files. It can also import a content file, copying it into the journal.

journal.json: the journal's manifest, a JSON object.

| key | default | what it does | takes |
|---|---|---|---|
| `version` | required | Which manifest format. | 1. |
| `title` | required | The journal's title. | a string. |
| `description` | none | What it is. | a string. |
| `entries` | required | Its entries, in order: entries/NAME.rhai each. | a non-empty array of names: letters, digits and underscores. |
| `bundled` | none | Library files an export copied in beside the journal's own, as paths from the journal (locks/huffman.rhai), so an import can drop them. | an array of strings. |
| `palette` | none | The journal's colours, by name, for palette(name): one place to change a colour every entry uses. | an object of colours (CSS colours, as everywhere), each named with letters, digits and underscores: { "teal": "#2f6f6a" }. |
| `paper` | parchment | What its pages are drawn on when they're rendered on paper, those that don't say (page.paper). | parchment, cream or photocopy. |
| `linked_content` | none | Content outside the journal, in front of its own (see above): folders of content files, and content files, which a path ending .txt, .md, .json or .graph names. | an array of paths, none twice: each from the journal's directory (../notes), or absolute, ~/ starting from the home directory. |

### `palette(name)`

The colour of that name in the journal's palette (journal.json's palette), as a string; fails, naming the palette's colours, if it has none of that name.

| argument | what it does | takes |
|---|---|---|
| `name` | Which colour. | a string. |

checks/NAME.rhai: a script that tests the journal's puzzles, run by journalbuild --check-locks NAME as an entry is run, with the journal's files: it passes if it runs without an error, so it asserts what should hold (that a chain's secrets spell what the pages say, that a ladder's words change a letter at a time). The pages it adds aren't drawn. The web editor keeps a journal's checks and doesn't list them.

edits/ENTRY.json: the visual editor's edits to entry ENTRY's committed canvases, a JSON object, written by the web editor. An edit is applied when its canvas is committed: its corners pinned, then moved, turned, scaled and skewed about the centre C of the box its strokes cover, to C + move + R(turn)·K(skew)·S(scale)·(p − C), then re-inked. An edit for a name the entry doesn't commit is warned of; the web editor drops it.

| key | default | what it does | takes |
|---|---|---|---|
| `version` | required | Which edits format. | 1. |
| `canvases` | none | Each committed canvas's edit, by its name. | an object of edits, each an object of the keys below. |
| `canvases.NAME.move` | [0, 0] | How far it's moved, across and down. | [x, y], finite numbers. |
| `canvases.NAME.turn` | 0 | How far it's turned, clockwise. | a number of degrees. |
| `canvases.NAME.scale` | [1, 1] | How many times bigger, across and down; negative flips. Brush sizes stay as they are. | [x, y], numbers not 0. |
| `canvases.NAME.skew` | 0 | How far it's skewed: further down goes further right. | a number of degrees, between -89 and 89. |
| `canvases.NAME.warp` | none | Its box's corners pinned: how far each is moved (top left, top right, bottom right, bottom left), the points between moved in between. | four [x, y] pairs. |
| `canvases.NAME.hidden` | false | Leaves its strokes undrawn, though in its bounds. | true or false. |
| `canvases.NAME.locked` | false | Keeps the editor from picking it on the page. Changes nothing drawn. | true or false. |
| `canvases.NAME.symbolics` | none | The symbolics the canvas holds that are drawn as other than the script made them, each under its id (see canvas.commit_to_editor), as the web editor writes it. Older files have them under their place among them, from "0", which is still read; the web editor writes those by id. | an object of ids to objects of the two keys below. |
| `canvases.NAME.symbolics.ID.symbols` | none | The symbols symbolic ID is drawn as, in place of the script's. | an array of whole numbers, each below the symbol set's base. |
| `canvases.NAME.symbolics.ID.symbol_set` | none | The symbol set its symbols are of, in place of the script's. | a symbol set's name. |
| `canvases.NAME.symbols`, `canvases.NAME.symbol_set` | none | As older files have a symbolic canvas's own: read as its first symbolic's; the web editor writes them under symbolics. | as above. |
| `canvases.NAME.ink` | none | Its strokes re-inked: color, one colour for all of them in place of their own; opacity, their alpha times this; weight, their brush sizes times this. | an object of color (a colour), opacity (0 to 1) and weight (a positive number), each optional. |

glyphsets/NAME.json: a glyphset, a JSON object. Glyph units span about -1 to 1, y down; a glyph scale is 2 of them.

| key | default | what it does | takes |
|---|---|---|---|
| `glyphs` | required | Each character's glyph (or each symbol's, by name): SVG path data, or its parts, or an array of variants, one picked at random each time it's set; or a linked glyph, drawn from another glyph of the glyphset (see below). A glyph in parts, { "outline": "M ...", "eye": "M ..." }, is drawn whole by text and canvas.add(glyph, style), and part by part in styles of their own by canvas.add(glyph, styles) (glyph.parts gives them); a variant is picked whole, so its parts always match. A part named fill, or starting fill_, is laid flat rather than drawn, as path.flood lays a shape (its closed shapes, those inside others cutting holes in them; fill parts that overlap each other add up, so a letter can be filled in pieces): under the glyph's strokes, in the text's colour wherever the glyph is drawn, or in its own style by canvas.add(glyph, styles). It counts in the room the glyph takes. A glyph of path data is one part, "glyph". A cursive glyph's first stroke runs from where it's entered to where it's left; dots and crossbars come after. | an object of strings, objects of part names to strings, arrays of either, or linked glyphs. A part can't be named from, move, turn, scale, skew or add. |
| `character_padding` | 0 | Room between glyphs' outlines, in glyph scales. | a number of at least 0. |
| `space_width` | 0.5 | A space's width, in glyph scales. | a positive number. |
| `fallback` | none | The glyphset to look in for characters this one hasn't. | a glyphset's name. |
| `glyph_padding` | none | Room some glyphs keep on top of character_padding, in glyph scales. | an object of glyphs to numbers of at least 0. |
| `joins` | none | Joins words up, as glyphset.joined says: enter and leave, the glyphs that join the glyph before and the glyph after; leave_high, those left high, after which a variant entered high is drawn; x_height and baseline, the heights a variant's entry is told high or low by, and between them the x-height how far apart glyphs join is measured in. | an object: enter, leave and leave_high (default none), strings of glyphs; x_height and baseline, glyph units, x_height less than baseline. |
| `references` | none | The glyph editor's pictures behind glyphs, to draw over: each a picture of the journal's (images/), fitted in -1 to 1, placed as a linked glyph's parent is, and faded. The drawing ignores them. | an object of glyphs to { image, move, turn, scale, skew, opacity }: image, a picture's name; opacity (1), 0 to 1; the rest as a linked glyph's. |

A linked glyph is the glyph it's linked to as that is now, so it changes when that does: each of its variants with every point p moved to move + R(turn) K(skew) S(scale) p, about the glyph's origin (as the visual editor's edits are, but about 0, 0), then the linked glyph's own strokes over each, part by part. It may be linked to a linked glyph, but links mustn't loop. `"b": { "from": "d", "scale": [-1, 1] }` is d mirrored; `"É": { "from": "E", "add": "M 0 -1.3 L 0.2 -1.5" }` is E with an accent.

| key | default | what it does | takes |
|---|---|---|---|
| `from` | required | The glyph it's drawn from. | a glyph of the glyphset. |
| `move` | [0, 0] | How far it's moved, right and down. | [x, y], glyph units. |
| `turn` | 0 | How far it's turned, clockwise. | degrees. |
| `scale` | [1, 1] | How much it's stretched each way; negative mirrors it. | [x, y], neither 0. |
| `skew` | 0 | How far it leans: points further down go further right. | degrees, under 89 either way. |
| `add` | none | Strokes of its own, drawn over each variant where they are (not moved): path data goes in the part "glyph"; parts go in the parts of those names, or are added as new ones. | SVG path data, or an object of part names to it. |

### `text_style(name), text_style(name, options)`

A text style file's bundle, styles/NAME.json, the journal's or the library's: #{ style, type, paragraph, spans }, the style, type and paragraph whole (a map's settings over default_style(), no type and the default paragraph), and spans if it gives any. It's a role for typeset, and the settings map of any text call, which ignores spans unless it sets marked-up text.

| argument | what it does | takes |
|---|---|---|
| `name` | Which style file. | a style file's name without .json. |

| option | default | what it does | takes |
|---|---|---|---|
| `options` | the file's own | Its options: size, the glyph scale, which its glyph_position_jitter and baseline_wander follow, and in a file of version 2 its other lengths (see Style files), and color, its ink. | a map of size, a positive number, and color, a colour or a gradient, whole or as data (see Gradients), or image paint (see Images). |

### `content(name)`

A content file, content/NAME.txt, NAME.md, NAME.json or NAME.graph, linked (see Journals and Their Files), the journal's or the library's: a .graph file's Graph, as graph::parse reads it; a .txt or .md file's text, without the newline ending the file (markdown(content(name)) sets marked-up text), or a .json file's symbols: its text made to fit its base, as symbols(base, text, #{ lenient: true }) gives them, or with strict: true in the file, read as symbols(base, text) reads it, text the base can't write being an error; or the symbols the file holds, { base, symbols }.

| argument | what it does | takes |
|---|---|---|
| `name` | Which content file; there mustn't be more than one of that name. | a content file's name without its extension: no slashes, not starting with a dot. |

Any script, an entry or a lock, layout, illustration or chain file, imports shared functions from lib/: import "lib/NAME" as NAME; then NAME::f(x) calls lib/NAME.rhai's function f. A lib function runs in the engine of the script importing it: a lock file's lib functions can't draw. The library's lib functions that draw give a canvas of what they draw, for the caller to add (page.add(engraving::mass(rock, new_path(), ink, 1.2))), rather than drawing into a canvas passed in; a journal's own libs should do the same.

## Lock, Illustration, Layout and Style Files

### Lock files

A lock file, locks/TYPE.rhai, defines functions that lock and unlock run, and can call rhai's standard library, the functions below, new_maze, modular:: and permutation::, and value kinds' functions (huffman::code, stars::layout, stars::split, evidence::, tables::, lexicon::, concordance::), but nothing unseeded and nothing to draw with; see the library's locks/README.md. o, in each, is the lock's options, checked against their types first.

#### `fn options()`

Gives each option's type: #{ NAME: type }, a type being one of the option types below.

#### `fn check(o)`

Optional: throws to reject options, for what their types can't say, such as a base that must be even. Runs at lock.add.

| argument | what it does | takes |
|---|---|---|
| `o` | The options. | a map of option names to values. |

#### `fn inputs(o), fn outputs(o)`

Give the lock's values and their types: #{ NAME: type }. A value that is both an input and an output, such as a key, is passed through.

| argument | what it does | takes |
|---|---|---|
| `o` | The options. | a map. |

#### `fn lock(o, inputs)`

Gives every output: #{ NAME: value }, each checked against its type.

| argument | what it does | takes |
|---|---|---|
| `o` | The options. | a map. |
| `inputs` | The input values. | a map of input names to values: symbols as arrays of whole numbers, value kinds' data as maps. |

#### `fn unlock(o, outputs)`

Gives the inputs it recovers: #{ NAME: value }; passed-through ones needn't be.

| argument | what it does | takes |
|---|---|---|
| `o` | The options. | a map. |
| `outputs` | The output values. | a map of output names to values. |
#### `fn candidates(o, outputs)`

Optional, and only in a deduction lock: one whose page shows evidence and never the key, the reader working the key out (affine_law). Every answer that fits what the outputs show, as an array (each answer as the file likes it: affine_law's are [a, b]). Called whenever the lock locks, examples included: unless it gives exactly one, locking fails ("2 answers fit what its page shows: [3, 2], [5, 6]; change its seed or allow more evidence"), so a page can't be printed with two answers. It should read only what a reader knows (the options the fiction states, such as the base and the law's family) and never the secret ones (seed, key). A composite lock file can't define it.

| argument | what it does | takes |
|---|---|---|
| `o` | The options. | a map. |
| `outputs` | What locking gave. | a map of output names to values. |

#### `fn solution(o, inputs, outputs)`

Optional, beside candidates: how a reader works the lock out, for result.solution and journalbuild --answers, and checked in its examples. Gives #{ steps, hints, effort }: steps an array of #{ rule, text } (rule a few words, text a sentence); hints an array of strings, the vaguest first and the answer last; effort a map of whole numbers with at least candidates, facts, largest_number and tables. A composite lock file can't define it.

| argument | what it does | takes |
|---|---|---|
| `o` | The options. | a map. |
| `inputs`, `outputs` | The lock's values, as lock and unlock take them. | maps of names to values. |


#### `fn examples()`

Optional: test cases, run by --check-locks and cargo test, each locked and unlocked and needing its inputs back. Gives an array of #{ options, inputs, outputs, error }.

| option | default | what it does | takes |
|---|---|---|---|
| `options` | required | The options. | a map. |
| `inputs` | required | The inputs. | a map of names to symbols(base, text) and the like. |
| `outputs` | not checked | What locking must give. | a map of names to values. |
| `error` | none | Text the example must fail with, instead of locking. | a string. |

#### `fn chain(o)`

In place of inputs, outputs, lock and unlock: a composite lock's chain, #{ locks, connect, fixed, inputs, outputs }; composite lock files are written by hand.

| argument | what it does | takes |
|---|---|---|
| `o` | The options. | a map. |

| option | default | what it does | takes |
|---|---|---|---|
| `locks` | required | Each part. | a map of ids to #{ type, options }, options able to use o. |
| `connect` | required | The wiring. | an array of [output, input] pairs, as lock.connect takes them. |
| `fixed` | required | Values for inputs, as lock.set_input sets them. | a map of ID.NAME to values. |
| `inputs`, `outputs` | required | The composite's own names for the chain's open ports. | a map of names to ID.NAME. |

### Chain files

A chain file, chains/NAME.rhai, is a chain of lock types and the illustrations drawing its values, which chain(name) builds; the web editor's lock editor writes them. It runs in the lock files' engine, so it writes values as they do (symbols(27, TEXT) as an array); see the library's chains/README.md.

#### `fn options() in a chain file`

Optional: the chain's options, as a lock file's options() declares them, which chain(name, options) gives.

#### `fn chain(o) in a chain file`

The chain: #{ sources, locks, connect, fixed, illustrations }.

| argument | what it does | takes |
|---|---|---|
| `o` | The options. | a map. |

| option | default | what it does | takes |
|---|---|---|---|
| `sources` | none | Journal files it draws on, as lock.source adds them; connect and illustrations' inputs take ID.value. | a map of ids to #{ type, name, options, base }: type content, style, glyphset, layout, symbolset or lexicon. |
| `locks` | required | Each lock. | a map of ids to #{ type, options }, options able to use o. |
| `connect` | none | The wiring. | an array of [output, input] pairs, as lock.connect takes them. |
| `fixed` | none | Values for inputs, as lock.set_input sets them. | a map of ID.NAME to values. |
| `illustrations` | none | Illustrations attached, as lock.attach attaches them. | a map of ids to #{ type, options, inputs }: options able to use o, inputs a map of each illustration input to the ID.NAME it draws. |

#### `fn layout() in a chain file`

Optional: where the lock editor draws each lock and illustration: #{ ID: [x, y] }.

#### `fn example() in a chain file`

Optional: a value for each of the chain's open inputs, #{ ID.NAME: value }, run with its default options by --check-locks and cargo test, which lock and unlock it and need the inputs back, its fixed inputs too; the lock editor's test case. A chain whose inputs are all fixed (a page's secrets, kept with its locks) is its own example: it's checked without one.

#### `integer(), number(), string(), bool(), array()`

Option types, in options(): an option of that type, required unless given a default. An integer is fine for a number.

| option | default | what it does | takes |
|---|---|---|---|
| `default` | none, so it's required | What the option is when lock.add leaves it out. | a value of the type. |

#### `one_of(choices), one_of(choices, default)`

An option type: one of some values.

| argument | what it does | takes |
|---|---|---|
| `choices` | The values it can be. | a non-empty array. |

| option | default | what it does | takes |
|---|---|---|---|
| `default` | none, so it's required | What it is when left out. | one of the choices. |

#### `symbol_type(base)`

The type of symbols in a base, such as Base27Symbol: an array of whole numbers from 0 to base - 1. Other types are a value kind's (Graph, HuffmanCode, Maze, StarChart: values checked against the kind's shape), String, Any (which matches every type) or a name of the file's own.

| argument | what it does | takes |
|---|---|---|
| `base` | The base. | a whole number from 2 to 27. |

#### `symbols(base, text), symbols(base, text, options) in lock files`

Text as an array of symbols: symbols(27, HI) is [8, 9].

| argument | what it does | takes |
|---|---|---|
| `base` | The base, as symbols takes it in journals. | a whole number from 2 to 27. |
| `text` | The text. | a string of the base's symbols. |

| option | default | what it does | takes |
|---|---|---|---|
| `options.lenient` | false | As in journals: any text made to fit. | true or false. |

#### `symbol_text(base, symbols)`

Symbols back as text: symbol_text(27, [8, 9]) is HI.

| argument | what it does | takes |
|---|---|---|
| `base` | The base. | a whole number from 2 to 27. |
| `symbols` | The symbols. | an array of whole numbers from 0 to base - 1. |

#### `new_random(seed)`

A generator for lock files, the only randomness they have: the same seed gives the same numbers every run. Copies share it, so a helper handed one moves it on for its caller too.

| argument | what it does | takes |
|---|---|---|
| `seed` | Which numbers. | a whole number. |

#### `random.next()`

A number from 0 up to 1.

#### `random.range(low, high)`

A number from low up to high.

| argument | what it does | takes |
|---|---|---|
| `low`, `high` | The range. | numbers. |

#### `random.pick(items)`

One of the items.

| argument | what it does | takes |
|---|---|---|
| `items` | What to pick from. | a non-empty array. |

### Illustration files

An illustration file, illustrations/TYPE.rhai, runs in the journal's engine, so it can call everything a journal can, and draws lock values as canvases; see the library's illustrations/README.md. o, in each, is its options: its defaults with what lock.attach, or illustration(name, options) and illustration.run, gave over them.

#### `fn options()`

Optional, in an illustration file: its options and their defaults, #{ NAME: value }; lock.attach, illustration(name, options) and illustration.run can give only these, each like its default, a colour option taking a colour or a gradient (see Gradients).

#### `fn inputs(o)`

In an illustration file: the values it draws and their types, #{ NAME: type }, as a lock file's inputs are written (Base27Symbol, Maze, StarChart, String, Any...), or TextStyle, Glyphset or Layout for what a chain's style, glyphset or layout source gives. A TextStyle input comes whole, #{ style, type, paragraph } (and spans, if it has any), as text_style gives it, whatever map it was given as.

| argument | what it does | takes |
|---|---|---|
| `o` | The options. | a map. |

#### `fn render(o, i)`

In an illustration file: a canvas, or an array of canvases, drawing the values.

| argument | what it does | takes |
|---|---|---|
| `o` | The options. | a map. |
| `i` | The values, as lock files see them: symbols as arrays of whole numbers, value kinds' data as maps. | a map of its input names to values. |

#### `fn fallbacks(o)`

Optional, in an illustration file: what inputs nothing's wired to draw with, #{ NAME: value }, each NAME one of its inputs; an input without one must be wired. A TextStyle input wired a bundle missing a key, or a type missing a glyphset, size, gap, space width, skew or joining, takes the fallback's: a pen-only style keeps the fallback's glyphs and size. The library's illustrations take each kind of text they write as a TextStyle input, drawn whole (its pen and hand, its glyphs at its size, its paragraph), with fallbacks made from their options, a ROLE_size option giving each one's size.

| argument | what it does | takes |
|---|---|---|
| `o` | The options. | a map. |

#### `fn example()`

Optional, in an illustration file: values to draw it with when nothing's connected, as the web editor previews it and cargo test checks it: #{ NAME: value }.

### Layout files

A layout file, layouts/NAME.rhai, runs in the journal's engine, so it can call everything a journal can; see the library's layouts/README.md.

#### `fn options()`

Optional, in a layout file: its options and their defaults, #{ NAME: value }; layout(name, options) can give only these, each like its default, a colour option taking a colour or a gradient (see Gradients).

#### `fn page(n, info)`

Gives page n's tree of boxes.

| argument | what it does | takes |
|---|---|---|
| `n` | Which page, from 0. | a whole number. |
| `info` | What's left to set: flows maps each flow's name to how many characters of it are left, art lists the art's names, width and height are the page's size, and options are the layout's options. | a map, #{ flows, art, width, height, options }. |

#### `fn page_size(o), fn page_size()`

Optional: the page's size, #{ width, height }, positive numbers, given the options. typeset's width and height take its place.

#### `fn example()`

Optional, in a layout file: what to typeset to preview it, as the web editor does and cargo test checks: typeset's options, #{ flows, roles, art, ... }.

### Symbol set files

symbolsets/NAME.json or symbolsets/NAME.rhai: a symbol set, loaded by symbol_set(name); the library's symbolsets/README.md says the same. A name can't be both. A simple set is a JSON object, a glyphset's glyphs drawn in a style; a scripted set is a script that gives the same and draws each symbol itself. Its description is the file's description key, or its opening comment.

| key | default | what it does | takes |
|---|---|---|---|
| `description` | none | What it's for, as the web editor lists it. | a string. |
| `glyphset` | required, but with symbols only where a symbol gives none | The glyphset its glyphs come from; with symbols, the one a symbol uses unless it gives its own. | a glyphset's name. |
| `glyphs` | all the glyphset's own, in order | The glyphs' names in symbol order, so the base is how many there are; null is a blank symbol, set as a space. | an array of 1 to 1024 glyph names (the glyphset's own, not its fallbacks') and nulls. |
| `glyph`, `count` | none | In place of glyphs, one glyph that many times: for a scripted set whose script draws a mark in the glyph's box. | a glyph's name, and a whole number from 1 to 1024. |
| `symbols` | none | In place of glyphs (or glyph and count), the symbols in order, each named, drawn from a glyphset of its own if it gives one, and standing for the things its association lists (set.names, set.associations). A set may mix glyphsets: each glyph keeps its own glyphset's size and padding. Only one of symbols, glyphs and glyph is given. | an array of 1 to 1024 maps of `name` (required, a string, each different), `glyph` (required: a glyph of its glyphset, or null for a blank), `glyphset` (optional), `association` (optional, a string of comma-separated things) and `relations` (optional: what the symbol is to others, set.lexicon's facts, a list of [word, other], other a symbol's name, or [word] for a word about the symbol alone; a word is the set's own (words) or one every set knows: becomes and follows (maps: the symbol becomes the other), opposes and mirrors (swaps), endures and keeps (stays), unmakes (undoes), and the kinds' own names, maps, stays, swaps, undoes and identity. An error for an unknown word or name, an other given to stays or identity or missing from the rest, a symbol swapped with itself, or one mapped two ways). |
| `words` | none | With symbols, the set's own words for kinds of relation. | a map of words to maps, stays, swaps, undoes or identity. |
| `style` | required in a simple set | A styles/ file whose pen, hand and size draw the glyphs (its `size` and `color` are the set's options). A scripted set's hand is only this, its inks being its script's. | a text style's name. |
| `size` | the style's | The glyph scale it draws at. | a positive number. |

A scripted set defines:

| function | gives |
|---|---|
| `options()` | Optional: `#{ NAME: default }`, its options, as an illustration's. |
| `symbols(o)` | The map above, `#{ glyphset, glyphs, symbols, or glyph and count, style, size }`, with the options `o` given: so its base can follow them. One of style and size must give a size. |
| `draw(o, symbol, glyph)` | A canvas for each non-blank symbol: `symbol` the whole number, `glyph` its glyph as placed (position, scale, rotation, skew). Text keeps clear of the glyph's outline, not of what's drawn: pick a glyph whose box covers it. |

### Style files

styles/NAME.json: a text style, a JSON object of every setting a style, type and paragraph have, as the web editor's style form sets them, every key optional; text_style(name) gives what it describes. Styles were once scripts, styles/NAME.rhai: the web editor converts those a file can say all of when it loads a journal, and says what's stopping the others; nothing else reads them.

A file of version 2 gives its lengths in glyph scales, so one file writes the same hand at any size: its brush's size (brush_size), pressure_wander_length, pass_end_jitter, stroke_point_jitter, stroke_warp and stroke_warp_length, and its paragraph's clearance, line_start_jitter, line_gap_jitter and overhang, a span's and a line's style's too, all times its size, which they then need. Those it leaves out are 0.05 (brush_size), 0.5 (pressure_wander_length), 0.8 (stroke_warp_length) and 0.1 (clearance) glyph scales, the rest 0. In an older file, of version 1 or none, they're in canvas units, as a style takes them; the web editor brings such a file up to version 2 when it loads a journal, each length over its size.

| key | default | what it does | takes |
|---|---|---|---|
| `version` | 1 | Whether its lengths are in glyph scales (2) or canvas units (1), as above. The web editor writes 2. | 1 or 2. |
| `description` | none | What it's for, as the web editor lists it. | a string. |
| `example` | lorem ipsum, content("lorem") | The text to preview it with, as the web editor does and cargo test checks. | a string. |
| `color` | black | Its ink, and the color option's default. | a colour, or a gradient as data: { colors, ...new_gradient's options } (see Gradients). |
| `brush`, `brush_size`, `min_pressure`, `max_pressure`, `pressure_profile`, `pressure_wander`, `pressure_wander_length`, `pool`, `pool_depth`, `color_jitter` | default_style()'s, its lengths as above | Its pen; brush_size and pressure_wander_length in glyph scales in a file of version 2. | as new_brush_style takes them. |
| `passes`, `pass_end_jitter`, `stroke_point_jitter`, `stroke_warp`, `stroke_warp_length`, `glyph_rotation_jitter`, `glyph_scale_jitter` | default_style()'s, its lengths as above | Its hand; pass_end_jitter, stroke_point_jitter, stroke_warp and stroke_warp_length in glyph scales in a file of version 2. | as new_handwriting_style takes them. |
| `glyph_position_jitter`, `baseline_wander` | 0 | Its hand, in glyph scales here, not canvas units, wherever they're written, a span's and a line's too: they follow its size, and need one. | numbers of at least 0; glyph_position_jitter also [across, down]. |
| `glyphset` | none | The glyphs it's set in. | a glyphset's name. |
| `size` | none | Its glyph scale, and the size option's default. | a positive number. |
| `glyph_scale_factor`, `glyph_outline_gap`, `glyph_tracking`, `space_width`, `skew`, `italic`, `joined` | those of a type_style | Its type. | as new_type_style takes them. |
| `underline`, `strike` | none | Lines under and through it. | as new_type_style takes them, a line's style a map of settings, its colour a colour or a gradient as data. |
| `line_height`, `paragraph_gap`, `indent`, `align`, `valign`, `fit`, `layout`, `angle`, `split_words`, `split_padding`, `break_words`, `clearance`, `line_start_jitter`, `line_gap_jitter`, `overhang` | those of a paragraph_style, its lengths as above | Its paragraph; clearance, line_start_jitter, line_gap_jitter and overhang in glyph scales in a file of version 2. | as new_paragraph_style takes them. |
| `spans` | none | Named spans, as a role has them: each one's style and type are maps of settings, colours and gradients as above and glyphsets by name. | an object of span names to their style and type. |

### Brush files

brushes/NAME.yaml: a Darkly brush, in the format Darkly writes and copies brushes in, so a brush can go from one to the other as it is. Its nodes are wired from the pen (pen_input: position, pressure, tilt, speed...) through shapes, textures and maths to the nodes that paint each dab (brush_settings, stamp, paint...). Styles draw with it by its name, its name key or, without one, NAME: new_brush_style(colour, name, #{ brush_size: size }). Two of a journal's brush files of one name are an error; a journal's stands in for a library brush of its name. The web editor's brush editor wires its nodes, previews it in Darkly, and writes it back in this format.

SVG output can't paint a brush as Darkly does, so it draws a band of the stroke's width; a tag in the brush's file, `tags: ["svg:LOOK"]`, draws it otherwise: faint (the band, faint: washes), soft (faint at its edges, stronger down its middle: glows), dashed (a thread down its middle, cut into dashes), dotted (dots scattered through it: stipple, stars), hatched (short lines at a slant across it), crosshatched (both ways) or lines (fine lines down it: staves, strands). Solid without one; Darkly keeps tags as they are.

A noise node's scale (its grain's feature size) is in pixels at scale 1 without supersampling: where it's a number rather than wired from something, it's scaled with the render (its scale times its supersampling, as brush sizes are), so a brush's grain looks the same however it's rendered. Wire `brush_settings.size` into it (through a multiply) for grain that grows with the brush, too.

| key | default | what it does | takes |
|---|---|---|---|
| `name` | NAME | What styles call it. | a string. |
| `description`, `author` | none | What it is, and who made it. | strings. |
| `tags` | none | Darkly's tags for it. | a list of strings. |
| `stabilizer` | none | Darkly's stroke stabilizer settings. | as Darkly writes them. |
| `nodes` | required | Its nodes, by id: each one's `type` (a Darkly node type), and optionally its `name`, a `comment`, `inputs` set otherwise than their defaults, and `ranges` for its inputs' sliders. | a map of ids to nodes. It must have a brush_settings node, whose size and stabilize it's drawn at. |
| `connections` | none | Its wires, each from an output to an input of a type it takes. | a list of "node.output -> node.input". |
| `exposed_ports` | none | The inputs Darkly's brush bar shows, in order. | a map of "node.input" to {}. |
| `defaults` | none | The settings new_brush_style starts a style in it with, so it draws well as it comes: its size, pressures, profile and the rest. Darkly keeps them and doesn't read them. | a map of brush style settings (any but color, brush and inputs, which its nodes set) to their values, as new_brush_style's options take them. |

## The Library

The built-in library, webapp/library/, holds what any journal can use; a journal's own file of the same name stands in for one (see Journals and Their Files). Its files, by directory:

| glyphset | what it writes |
|---|---|
| `plain` | Easy-reading letters, capitals, digits and punctuation: the one to label and write body text in. |
| `loche_upper` | Loche capitals, for headings; `loche_lower` is its small letters, falling back on the capitals. |
| `copper` | Copperplate capitals and small letters, with variants picked at random, for headings; it falls back on `loche_upper`. `debug_copper_lower` is a few small letters of it, for testing. |
| `ayan` | A cursive traced from the US Declaration's hand, its words joined up; it falls back on `plain`. |
| `sharp_lower` | Sharp small letters. |
| `nivelia` | Traced from Nivelia's letter; it falls back on `loche_upper` for the capitals she never wrote. |
| `lang` | Capitals, small letters and punctuation in a hand of its own. |
| `blackletter` | Textura: broken minims with diamond feet, capitals, old-style figures and punctuation, for a broad flat nib (styles/blackletter); it falls back on `plain`. |
| `rotunda` | Round gothic: textura's letters with their sides curved, and gothic capitals with a doubling hairline: display lines (styles/rotunda); it falls back on `plain`. |
| `missal_hand` | A book hand: round letters on straight stems, an uncial d, capitals, figures and punctuation (styles/missal_hand); it falls back on `plain`. |
| `missal_italic` | Its italic: narrower, leant, with single-storey a, a descending f and a looped k (styles/missal_italic); it falls back on `plain`. |
| `jagged_caps` | Display capitals with spurred stems and uncial A, D, E and T, for a nib held flat (styles/jagged_caps); lower case is set in them. |
| `lombardic` | Lombardic versals for initials: swelling crescents and waisted stems as filled parts with hairline serifs, A to Z (styles/lombardic); it falls back on `jagged_caps`. |
| `whisperlight_basic` | Letters nearly English, after the Black Priests: Latin's, written in the strokes of `thirteen_black_priests`, and those of its digits that pass for one; capitals, small letters, figures and punctuation, for a calligraphy nib (styles/whisperlight_basic); it falls back on `plain`. Made by scripts/whisperlight_fonts.py, as are the two below. |
| `whisperlight` | The same a step further from English: strokes left out, a tick hung where one was, more of the digits put for letters (styles/whisperlight); it falls back on `plain`. |
| `whisperlight_angular` | Letters as far from English as whisperlight's, cut square and hung from a beam, for a Fraktur nib (styles/whisperlight_angular); it falls back on `plain`. |
| `whisperlight_extreme` | whisperlight's signs gone arcane: every letter, figure and mark in five forms, none legible as it. glyphset.variants(name) gives them in order, the first nearly whisperlight's, each after it further from the letter and nearer the Black Priests' manner; text picks among the five at random. For whisperlight's nib, its lines set wider for the tall fifth forms (styles/whisperlight_extreme); it falls back on `plain`. Made by scripts/whisperlight_extreme_font.py. |
| `ornaments` | Printer's ornament, each glyph a fill part (a woodcut's black ground, holes in it for its white, shapes in those black again) and lines, its outlines: rosette_tile and cross_tile, square woodcut tiles; scroll_band, a band's tile twice as long as it's broad, half rings at its ends that the next completes; scroll_corner, its corner; leaf_band, a band's vine; leaf_spray, a fleuron of five leaves; fleuron, a hedera leaf; rosette; bead; and corner_curl, a ruled corner. For art::frame and path.band; glyphset("ornaments").characters() names them. |
| `music` | What music::staff engraves with, pen-drawn: treble and bass, sharp, flat, natural and double_sharp, rest_whole, rest_half, rest_quarter, rest_eighth and rest_sixteenth, head, head_open and head_whole, flag_up and flag_down, common and cut, fermata, coda, accent and the digits. Glyphs are in lines and fill parts, a staff space 0.2 glyph units, each glyph's origin where music::staff puts it (a clef's on its line, a head's at its pitch). Made by scripts/music_glyphs.py. |
| `map_marks` | What lib/map draws a map's land with, engraved: mountain (four variants) and peak, their shaded sides a hatch part; hill; tree (three, crowns laid flat) and pine; town, city and castle; marsh and wave; compass, a rose; and pointer, a diamond pointing off the map. Mountains, hills and trees stand on their origin; each has a mask part, the outline it covers, which isn't drawn. Made by scripts/map_glyphs.py. |
| `lang_liturgy` | The Book of Lang's liturgy: twelve broad, letter-like glyphs, under r, s, e, m, h, n, u, o, v, x, g and l, for a Fraktur nib in blue (styles/lang_liturgy); symbolsets/lang_liturgy names them. Made by scripts/book_scripts.py, as are the four below. |
| `missal_runes` | Twenty-five runes under a to y, stems with forks, hooks and horns, for a Fraktur nib in red (styles/missal_runes); symbolsets/missal_runes names them. |
| `missal_materials` | Thirteen marks of materials under a to m, written as with a brush, for a Fraktur nib held flat (styles/missal_materials); symbolsets/missal_materials names them. |
| `eldritch_display` | Display glyphs under a to z, tall and angular, boxed, cupped and hooked, for a fine pen (styles/eldritch_display); it falls back on `plain`. |
| `eldritch_cursive` | A cipher cursive under a to z, looped and joined up, each word written in one stroke (styles/eldritch_cursive); it falls back on `plain`. |
| `eldritch` | Strange letters, one for each of a to z. |
| `twig` | Small letters of straight stems and arms, traced from a notebook, and . , ? ! ' (a full stop is two dots, a comma one, a question mark three in a triangle, an exclamation mark three in a line), with three variants of each picked at random, for a fine pen; capitals are set in them. |
| `balanced_ternary` | A glyph for each three-trit balanced-ternary number, -13 to 13: glyph(balanced_ternary(n)) draws n. |
| `symbols` | Marks named for what they are (basic_eye, archangel_0 to archangel_3, ploughdiem...): glyphset("symbols").characters() names them. |
| `the_four_divine` | Base 4 digits, written a, i, l and v. |
| `figures` | Small pictures, in parts to style apart (glyph.parts, canvas.add(glyph, styles)): gull (outline, mantle, tips, lines, legs, eye, spot), gull_flying (one stroke), pig (outline, legs, far_legs, hooves, snout, nostrils, ear, eye, mouth, tail), pig_above (outline, snout, ears, tail), hermit (shell, shell_lines, crab, eyes, pupils), scarecrow (post, coat, coat_lines, arms, straw, head, face, hat) and footprint (sole, toes), each facing right or up. |
| `thirteen_black_priests` | Base 13 digits, written 0 to 8, A, E, f and s. |

| symbol set | what it draws |
|---|---|
| `letters`, `plain_letters`, `old_letters`, `fine_letters` | Space then A to Z (a to z in `old_letters`'s eldritch glyphs), base 27: in loche capitals and a heavy pen, plain and easy to read, an old drying hand, and a fine pen for small marks. |
| `ternary` | A balanced-ternary glyph for each base-27 symbol, 0 to 13 as they are, 14 to 26 as -13 to -1. |
| `priests`, `four_divine` | The thirteen black priests' digits (base 13), the four divine's (base 4), in a heavy pen. |
| `seven_signs` | Seven named signs, each standing for things (sun, moon, mountain, gate, memory, union, life), from the archangels' seals and the four divine's digits, in a heavy pen: a set of symbols with names and associations; mountain endures (a relation: it stays), which steers locks given its lexicon. |
| `dread_stars` | Five stars that aren't right (art::star: an eye in lashes, a spiral, a thing that weeps, a burst of needles, a banded disc), inked in blood and ink. Options: ink, blood, seed, reach. |
| `moons` | The moon in its phases, d / phases of the way through its month, dark side hatched. Options: phases (8), ink. |
| `gazes` | Eyes (art::eye) each looking a way: 3 ways left, ahead and right; 5, ahead, up, right, down and left; 9, ahead then up and clockwise round the compass. Options: ways (9), ink, iris, seed. |
| `small_marks` | A lozenge, a dot, a cross and a ring, to set between things. Option: ink. |
| `veve_marks` | Eight marks from vévés (lib/veve): a cross with knobbed arms, a crow's foot, a fork, a fern, a ring hung with ticks, a dot, a cup hung with fringe and a ring of dots, standing up their glyphs, in heavy ink. Option: ink. |
| `lang_liturgy` | The twelve liturgy glyphs of a book of rites (glyphset lang_liturgy), each named, Ra, Set, Ret, Mar, Het, Na, Sul, Oul, Vet, Hex, Sang and Vul, with what it stands for, in blue (styles/lang_liturgy). |
| `missal_runes` | A missal's twenty-five runes (glyphset missal_runes), each named, Tree, Grain, Bow and so on to Death, under a to y in their order, so English written in them is a cipher, in red (styles/missal_runes). |
| `missal_materials` | A missal's thirteen materials (glyphset missal_materials), each named, Ivory, Wood, Malachite, Gold, Silver, Lapis, Red Coral, Obsidian, Amber, Copper, Brass, Crystal and Fallen Iron (styles/missal_materials). |

| brush | what it draws |
|---|---|
| `brushes/airbrush` | Airbrush: a fully soft disc that builds colour up gradually. |
| `brushes/blur` | Blur: softens what's already drawn instead of laying down colour. |
| `brushes/calligraphy` | Calligraphy: a broad elliptical nib at a fixed angle, thickening and thinning with direction. |
| `brushes/charcoal` | Charcoal: a soft stick crumbling onto the paper's tooth, for broad, smoky marks. |
| `brushes/clone` | Clone: paints with what's sampled from elsewhere on the canvas. |
| `brushes/hair` | Hair: a lock of single strands, twirling or not. |
| `brushes/ink_pen` | Ink Pen: a crisp-edged nib with a slow pressure ramp, the default. |
| `brushes/liquify` | Liquify: pushes what's under it along the stroke. |
| `brushes/pencil` | Pencil: a graphite tip over paper grain, darker only pressing harder. |
| `brushes/rough_ink` | Rough Ink: an ink nib whose edge is reshaped every dab, bitten rather than printed. |
| `brushes/rough_watercolor` | Rough Watercolor: bleeding pigment over rough paper, granulated, with a broken edge. |
| `brushes/smooth_watercolor` | Smooth Watercolor: wet pigment that pools and blends, with a soft, even edge. |
| `brushes/smudge` | Smudge: a fingertip dragged through what's drawn, leaving nothing of its own. |
| `brushes/sponge` | Sponge: a textured brush for big, smooth shapes. |

| brush, the library's own | what it draws |
|---|---|
| `brushes/iron_gall_quill` | Iron Gall Quill: a cut quill held at a slant, broad one way and a hairline the other, its edge faintly bitten and its ink a little thinner where the parchment's tooth stands proud: a scribe's text. |
| `brushes/crowquill` | Crowquill: a fine steel mapping pen, a hairline under a light hand that swells only when pressed hard: coastlines, rivers, contours and a map's small lettering. |
| `brushes/dry_reed` | Dry Reed: a reed pen nearly out of ink, catching only the tooth's high spots, the hollows filling as it presses harder: tapering ends break up. |
| `brushes/feathered_ink` | Feathered Ink: ink wicking out along the paper's fibres into a faint, hairy halo round a dark line. |
| `brushes/faded_ink` | Faded Ink: old ink gone brown and patchy, each stroke faded its own amount and the page in broad, soft blotches. |
| `brushes/sepia_wash` | Sepia Wash: a thin wash with a broken edge that pools dark at its rim as it dries: shading a coast, a hill or a stain. |
| `brushes/gilt` | Gilt: gold leaf burnished unevenly, bright and dull in patches with a glint here and there, in the style's colour: capitals and seals. |
| `brushes/scorch` | Scorch: a burn, brown at its ragged rim and charred black at its heart, building where it dwells: singed edges and holes burnt through. |
| `brushes/guilloche` | Guilloche: an engraver's rosette stamped close along the stroke in outline only, its lobes weaving into a turned ribbon wherever the stroke bends: banknote and charter borders. |
| `brushes/star_trail` | Star Trail: a path of four-pointed stars of every size, some bright and some faint, with gaps between: star charts and constellations. |
| `brushes/thornline` | Thornline: a briar's stem that sprouts a thorn now and then, raked back on one side or the other: briar borders and vines. |
| `brushes/enchanted_ink` | Enchanted Ink: ink whose colour drifts through the spectrum along each stroke and shimmers, with a faint glow about it: wards and sigils. |
| `brushes/twisted_cord` | Twisted Cord: strands laid slantwise over each other, lit along their middles and in the ink where they turn under: cartouches, bindings and ties. |
| `brushes/driving_rain` | Driving Rain: slanting hairlines of every length and weight scattered along the stroke: a storm's sky. |
| `brushes/levin` | Levin: lightning, crackling along the stroke in short crooked strikes with a longer fork now and then and a pale glare about it. |
| `brushes/baleful_star` | Baleful Star: stars of eight needles, four long and four short, black at the heart, in a sheen that slides through an oil-slick's colours from heart to tip and differs star to star. |
| `brushes/witch_oil` | Witch Oil: a film all but black whose thin bright bands run through the spectrum, lying where they lie on the page whatever stroke uncovers them. |
| `brushes/sanguine` | Sanguine: wet blood, pooling dark at its rim, beading now and then and darkening toward brown the longer the stroke runs. |
| `brushes/veinwork` | Veinwork: lays nothing of its own down, only bares the vessels under the page, thick ones winding and capillaries between; strokes side by side find the same vessels. |
| `brushes/knell` | Knell: a toll every little way along the stroke, each spreading in four rings that fade outward and cross the last toll's, its heart empty. |
| `brushes/keybone` | Keybone: a spine with keys for ribs: each vertebra a key's bow, its shaft out to either side to the teeth of its bit, every shaft snapped somewhere. |
| `brushes/harrow` | Harrow: lays no ink down; drags what's drawn under it along the stroke in furrows, as claws would (like Smudge, it only reaches what its own canvas drew before it). |
| `brushes/glossolalia` | Glossolalia: writes a script of its own, a letter a dab: a lobed bowl opened on one side and a stave struck through at one of four angles, no two alike. |
| `brushes/flying_white` | Flying White: a loaded brush of stiff bristles: solid black pressed hard, splitting into streaks bristle by bristle as it lifts, with dry tails at a tapering stroke's ends. |
| `brushes/rend` | Rend: claws: ragged gouges side by side, unevenly spaced, each biting to its own depth, so they give out one after another as pressure falls. |
| `brushes/strands` | Strands: a lock of fine pen lines of several weights drawn at once, wavering and skipping, gathering to a point as pressure falls: hair, water, smoke, grain. |
| `brushes/horrid` | Horrid: a solid dark with a ragged edge, and fine spines of every length and lean standing out of it on both sides. |
| `brushes/mezzotint` | Mezzotint: a solid velvet black along the stroke's middle, breaking into grain toward its edge, coarser and sparser the further out. |
| `brushes/fraktur` | Fraktur: a blackletter pen, a flat square-cut nib held at a slant: heavy one way, a razor the other, its strokes ending in the nib's sharp corners. |
| `brushes/shroud` | Shroud: black gauze in soft folds down the stroke's length, thin enough between to see through; strokes laid over each other deepen. |
| `brushes/cinder` | Cinder: a charred stroke with a ragged edge, shedding flakes that rise up the page, thick about it and thinning as they go. |
| `brushes/drypoint` | Drypoint: a fine needle line with a fainter skid beside it and a soft grit of burr along both. |
| `brushes/balefire` | Balefire: slender pointed tongues of flame standing up the page from the stroke, most low and a few leaping, their feet run together. |
| `brushes/hatcher` | Hatcher: hatching laid along the stroke, a fine line at a fixed slant on the page every little way, reaching further across the harder it's pressed: shading by the stroke. |
| `brushes/cross_hatcher` | Cross-Hatcher: Hatcher's lines, crossed by a second set at the other slant where it's pressed hardest, so the darkest parts of a shading cross-hatch themselves. |
| `brushes/stipple` | Stipple: dots of ink pinned to the page, which the stroke uncovers, more of them the harder it's pressed; strokes over one place show the same dots, so tone builds as they overlap. |
| `brushes/rastrum` | Rastrum: a music staff's pen, five even lines down the stroke, heavier when pressed: staves, rulings, bands about a jar. |
| `brushes/stitch` | Stitch: a seam's thread, dots pressed lightly and dashes pressed hard: sewing, routes on a map, cut lines. |
| `brushes/bubbles` | Bubbles: rings of every size along the stroke, some broken, with gaps between: rising air, froth, spawn. |
| `brushes/glow` | Glow: soft light that doesn't build up where strokes cross: one stroke round a moon is its halo. For dark grounds. |
| `brushes/ripples` | Ripples: level glints, whatever way the stroke runs, so level strokes make rows of broken water lines. For dark grounds. |
| `brushes/moon_road` | Moon Road: glints laid close and long down the stroke: the moon's road on water. For dark grounds. |
| `brushes/starfield` | Starfield: points of light pinned to the page, which the stroke uncovers, more and brighter the harder it's pressed; strokes over one place show the same stars. Stipple in a dark ink. |
| `brushes/prism` | Prism: a lit hairline whose colour turns through the spectrum with the way the stroke runs: a crystal's facets, each edge its own colour. For dark grounds. |
| `brushes/sparks` | Sparks: new specks every dab, scattered across the stroke's width: sparks, embers, motes. |
| `brushes/rim_light` | Rim Light: a lit edge that knows which way the stroke runs: drawn round a shape clockwise, it lights the edges facing the light (the top and left) and leaves the rest dark: a moon's rim, a lamp-lit face. For dark grounds. |
| `brushes/scatter` | Scatter: round marks thrown across the stroke's width, each dab somewhere new, the middle ones largest, spreading wider the harder it's pressed: snow, motes, stars in a band. |
| `brushes/warding` | Warding: a ward circle's band: a heavy rule and a fine one each side, a row of dots between, and ticks across at a measured step, every one the same distance from the last (draw rings with `new_ellipse`, which goes round once). |
| `brushes/concertina` | Concertina: razor wire coiled along the stroke, loop over loop, every turn the same, with a barb across the wire every so far. |
| `brushes/hatching` | Hatching: fine lines at one slant across the page whichever way the stroke runs, each a hair off true; pressed past 0.55 a second set crosses them: an engraver's shading. |
| `brushes/foxing` | Foxing: lays no ink of its own, only brings up rust spots pinned to the page, pale with a darker rim and a faint stain round them; going over a stroke again brings up nothing more. |
| `brushes/railing` | Railing: a churchyard's iron railing: two rails along the stroke, and bars standing plumb up the page at a measured step, each topped with a spearhead, whichever way the stroke slopes. |
| `brushes/ashlar` | Ashlar: squared stone laid in a course: beds a little chipped either side, a joint across at the end of each block, blocks of no one length as a slower step leaves joints out, the faces pocked by the chisel. |
| `brushes/fetter` | Fetter: a chain, its links face-on and edge-on in turn, each through the last, every one the same length however hard the hand presses (draw rings with `new_ellipse`, which goes round once). |
| `brushes/sutures` | Sutures: a wound sewn shut: a seam down the middle, bruised a little either side, crossed at a steady step by stitches, each through a hole either side. |
| `brushes/woodgrain` | Woodgrain: a plank, hard-edged, its grain in close lines along it that part round knots lying in the page, so boards laid side by side share them. |
| `brushes/plume` | Plume: a feather: a shaft down the middle and barbs raked back either side, fine and fading to their tips, each its own length, the vane parting here and there. |
| `brushes/gossamer` | Gossamer: a hair-fine thread hung with beads of dew at no set step, most small and a few heavy, each dark at its rim and clear in the middle. |
| `brushes/tidemark` | Tidemark: where water stood and dried: barely darker inside, a tide line at the edge, sharp outside and fading in, wandering far from the stroke and back, and a fainter ring inside it. |
| `brushes/obsidian` | Obsidian: black glass, knapped: a solid black with a bitten edge, and pale angular ridges across it where the flakes came off, lying in the page, so they run on where strokes cross. |
| `brushes/wyrmscale` | Wyrmscale: a serpent's belly: broad scales one over the next down the stroke, each a lip facing the way it goes, with a ridge inside it. |

| file | what it is |
|---|---|
| `locks/doublering`, `keyed_doublering`, `huffman`, `huffman_apply`, `huffman_encode`, `maze_lock`, `shift_cipher`, `shift_vigenere`, `star_chart`, `substitution_cipher`, `vigenere_cipher`, `rail_fence`, `columnar_transposition`, `book_cipher`, `circular_maze_lock`, `steiner_triples`, `steiner_cipher`, `star_alignment`, `knights_tour`, `turning_grille`, `scytale`, `morse_code`, `baconian`, `autokey`, `homophonic`, `straddling_checkerboard`, `trifid`, `chaocipher`, `affine_law`, `operation_table`, `seal_turnings`, `cycle_law`, `counting_out`, `change_ringing`, `sequence_key`, `two_classes`, `calendar_reckoning`, `index_table`, `residue_loom`, `magic_square`, `weavers_rule`, `vigil_candles`, `concordance` | Lock types (see Locks for each's options). |
| `helpers/merge_alpha`, `split_symbols`, `string_to_symbols`, `symbols_to_string`, `symbols_to_digits` | Helper types, lock files that join, cut and convert values between locks. |
| `illustrations/eye`, `graph_map`, `modular_maze`, `hidden_message`, `joined_symbol_ring`, `maze_glyphs`, `rearranged_symbol_ring`, `star_pages`, `styled_text`, `symbol_ring`, `trit_message`, `circular_maze`, `orrery`, `serpent`, `sigil`, `spider_web`, `star_sightings`, `steiner_wheels`, `symbol_rows`, `evidence_notes`, `symbol_legend`, `operation_table`, `seal_turnings`, `cycle_ring`, `counting_out`, `change_ringing`, `calendar_leaf`, `power_table`, `residue_loom`, `kamea_sigil`, `knot_rows`, `vigil_candles`, `concordance_clues`, `lineage_tree`, `timeline` | Illustrations (see Value Kinds for what each draws). |
| `chains/moonlit_maze` | A chain: a secret locked under a key (vigenere_cipher), the cipher text hidden along a circular maze's one way (circular_maze_lock, drawn by circular_maze), and the key as the moons' phases, two a letter (symbols_to_digits, symbol_rows with the moons set). |
| `chains/raven_sky` | A chain: a message locked with a text's Huffman code, and the code drawn as a sky of named stars cut into constellations, a page each: the pages are the key. |
| `layouts/bordered_title` | A title page: the title, a flourish and the credits centred in a ruled frame, inside a border of ornamental bands. |
| `layouts/captioned_figure` | A figure filling the page, with its caption centred beneath it. |
| `layouts/two_column_article` | An article in two columns, opening with a heading, a drop cap and a captioned illustration, the body running on over as many pages as it takes. |
| `layouts/hint_slips` | Graded hints as slips to cut out and hand over one at a time, the vaguest first: each slip ruled round, its number over a fold rule and its hint beneath, shrunk to fit; columns by rows of them a page, a heading over the first. Flows hint_1, hint_2, ... (up to 24) and title; roles title, number, hint, cut and fold; options width (1400), height (1080), columns (2), rows (3), gap (36) and word (Hint). A solution's hints, numbered, are its flows. |
| `layouts/ritual_spread` | A rite over two facing pages: its name beside a bar of art; components and notes down the left column, a roundel at its foot that they wrap round; the rite down the right, beside a column of liturgy glyphs; and facing them the rite's diagram, framed, its name at the foot. A rite too long goes on after the diagram in the same two columns. Flows title, components, notes, rite, liturgy and diagram_title; roles for each, heading and folio; art bar, diagram, roundel, frame and filler; options width and height (1200), margin (80), gap (44), headings, liturgy_width (170), roundel (300) and folios (true). |
| `layouts/missal_chapter` | A missal's chapter on landscape pages: its title in display capitals over a wavy rule and a subtitle, then two columns, a drop cap with pen-work opening the first, a woodcut under an arch and its caption the second, the body's notes at each column's foot, a column the text leaves short ending in its filler; later pages two columns. Flows title, subtitle, body and caption; roles for each, notes, initial, rule and folio; art woodcut, arch and filler; options width (1400), height (1100), margin (70), gap (54), initial (120), filigree (true), woodcut (0.46), notes (90), filler_tiles (3) and folios (true). |
| `layouts/glyph_wall` | A wall of glyph text filling the page round a hole in its middle, the shape of the hole's art (four dots at a diamond's corners make a diamond), beside a sidebar of art. Flow wall; art hole and sidebar; options width (1100), height (1420), margin (70), hole (440), sidebar (left or right) and sidebar_width (110). |
| `layouts/seal_page` | A seal over the upper page, a line of glyphs under it, the text in a block below and a row of art at the foot; text too long goes on over pages of the block alone. Flows text and caption; art seal and foot; options width (1100), height (1420), margin (90), seal (0.48, its share of the height) and foot (90). |
| `layouts/missal_title` | A missal's front matter in a frame of bands: a title page (title, an ornament, subtitle and imprint), then a dedication, then the contents under a heading, each page made while its flows are left. Flows title, subtitle, imprint, dedication and contents; art strip (the bands above and below), side and ornament; options width (1400), height (1100), margin (60), strip (64), side (44) and contents_heading (Contents). |
| `styles/plain_hand` | Easy-reading text in plain, written with an ink pen by a hand a little unsteady. |
| `styles/heavy_glyphs`, `fine_glyphs`, `old_hand` | The pens the symbol sets' glyphs are drawn in: heavy rough ink in loche capitals; a fine ink pen in them, for small marks; a watcher's old drying hand in the eldritch glyphs. |
| `styles/copper_heading` | Headings in copper, centred, with a broad calligraphy nib at a constant pressure; strong text gone over twice. |
| `styles/blackletter`, `rotunda`, `missal_hand`, `missal_italic`, `jagged_caps`, `lombardic` | The pen-drawn book faces, each in its glyphset: a Fraktur nib at the angle each was drawn for (nib.rotation), at a constant pressure, in near-black, or red for jagged_caps and lombardic (lombardic's fills and an ink pen's hairlines). |
| `styles/lang_liturgy`, `missal_runes`, `missal_materials`, `eldritch_display`, `eldritch_cursive` | The script glyphsets' pens, each in its glyphset: a Fraktur nib in blue for the liturgy, in red for the runes and near-black, held flat, for the materials; a fine ink pen for the eldritch display glyphs and the cursive. |
| `styles/whisperlight_basic`, `whisperlight`, `whisperlight_angular`, `whisperlight_extreme` | The Whisperlight faces' pens, each in its glyphset: a calligraphy nib, or a Fraktur nib for the angular one, at a constant pressure, in near-black. |
| `content/lorem` | Lorem ipsum, a paragraph of it. |
| `content/voice_scholar` | A scholar's voice for clues (lib/clues): lines of `kind: template`, three or four phrasings of each kind of fact and of a concordance's clues. |
| `lib/clues` | Clue text: voice(text) reads a voice's lines into a map of each kind of fact's templates (maps, stays, swaps, returns, product, identity, undoes, order, cycle and class; and a concordance's clues, same, at, differ, not_at, before, next_to, right_after, either and either_at; {x}, {y}, {z}, {times} and {class} in them), and phrase(fact, set, o) says an Evidence fact in it, naming the symbols by their names or (refer: "association") what they stand for; o: voice (voice_scholar's), refer ("name"), seed (0), classes (the words for class 0 and 1, ["cursed", "blessed"]). The phrasing is picked by sum, not a random stream, so it moves no ink. |
| `lib/huffman` | Reading and writing text with a Huffman code given as its tree. |
| `lib/names` | Names for stars and constellations, made from syllables. |
| `lib/permutations` | Permutations of a base's symbols, as tables, for the substitution and doublering locks. |
| `lib/inks`, `lib/plates`, `lib/chance`, `lib/digit_rows` | What the puzzle illustrations are drawn with (plates' drawing calls each give a canvas to add): a few shared pens (contour, band, detail, fine, fill, pencil, wash, stain, soot) and the art tools' moons, stars and eyes inked with them (inks::moon, inks::star, inks::eye); frames, ticks, rulers (plates::ruler), points round a ring (plates::around), rings and lines ruled twice (plates::double_ring, plates::double_rule), a draughtsman's construction lines, a cross and a broken compass circle in pencil (plates::construction(centre, reach, radius, ink, o), o.weight 1), the words to write round a path at a hand's size with fit_text (plates::inscription), rings of glyphs, blots and the design slots' check (plates::slot); numbers picked by a seed without moving the generator (chance::of(seed, k, n), from 0 up to 1; chance::either_way, from -1; chance::between(seed, k, n, lo, hi), from lo up to hi); and rows of marks. |
| `lib/routes` | Texts written into a grid's cells along a route and read off row by row, the empty cells skipped: what knights_tour and turning_grille share. order(route, count) gives which place of the text each place of the cipher text comes from; check(route, cells, what) throws unless the route takes every cell once. |
| `lib/shapes` | Shapes to draw with: arrays from a function (steps(n, f) gives f(0) to f(n), times(n, f) f(0) to f(n - 1); as a range's own map does: (0..=n).map(f) and (0..n).map(f)), one path of a list of paths (join(items)), the unit vec at an angle (polar), an array backwards (reversed), a grid cell's middle (cell_centre); closed shapes (shape, closed: wound clockwise so shapes added together merge; wound), rings and discs (ring(centre, inner, outer)), what of a path shows behind a solid (behind; canvas.add's covers and canvas.keep_bare do this by each stroke's reach); smooth curves through points (curve, loop_curve), arcs, ellipses and whorls as points (arc_points, ellipse_points, whorl_points), halves mirrored (mirrored), points moved to one side of the way they run (offset(points, d)), tubes and slivers along a curve (tube, as points; sliver, as new_tube draws it; side); and gothic tracery: pointed arches and their orders (arch_points, arch_order, arch_rise), lancets (lancet_points) and foils (foil_points). |
| `lib/sky` | Night skies and night water, each call giving what it draws (a canvas, or a path to draw or leave bare) and every options map optional: night washed on in rough watercolour (sky::wash(region, colour, o): w 34, gap, angle 0.02, brush, lo and hi pressure, holes; it spills about twice its width past its region) or laid in mezzotint velvet (sky::velvet(region, colour, o): w 9, gap, angle 1.15, holes); airbrushed rings of light (sky::halo(centre, r0, r1, colour, o): n 4, squash 1, strength 0.6, w) and one stroke of Glow along a path (sky::glow(path, colour, w, o): pressure 0.85); stars scattered through a shape, most faint and a few bright (sky::stars(region, count, o): seed 0, sizes [1, 9], scatter poisson_disk, density a number or a function \|p\|, fill_rule, ink, pen, and star, a function \|at, size, k\| giving each star's path; sky::star(at, size) by default, a dot with four rays and then eight); water rippled in perspective below a horizon (sky::ripples(region, horizon, o): gaps [3, 26], dashes [6, 60] and weights [0.4, 1.4], each far and near, ink, brush, seed, holes); what stands over it mirrored, squashed and broken (sky::reflection(path, horizon, o): squash 0.8, wave 3, gap 7, cut 2, 0 for unbroken); and the moon's road (sky::moon_road(x, horizon, bottom, w, o): engraving::moon_road's glints; seed, split). |
| `lib/halls` | What iso:: worlds are put together with, each giving blocks: blocks set with options (every(list, o)), moved (moved(list, dx, dy, dz)) or turned a third of the way round (turned(list), and the points and ways down turned with them: turned_point, turned_down); a block in a frame of its own (framed(foot, up, run, side, u0, u1, r0, r1, a0, a1, o)); a flight of stairs (flight(foot, up, run, side, n, o); o: rise 1, deep 1, wide 3, thick 0, and block options); a corbelled doorway's shape (doorway(x, y, z, along, w, t, h, corbel)), a door cut through a wall into a void (door(list, x, y, z, along, w, h, deep)) and a row of them (doors); the point (u, v) on a plane #{ f, p } (on); and a region engraved as world.engrave engraves a face of kind f, to darken or redraw part of one (face_tone(region, t, f, o); o: ink, gap). |
| `lib/engraving` | Darks as an engraver lays them, in an ink given, each as a canvas to add: shapes massed solid with holes left bare (mass(outline, holes, ink, gap)), closed shapes filled ragged-edged (dark(region, ink, gap)), a mezzotint's velvet (velvet(region, ink, gap)), a shape hatched with its lit side left bare (shade(region, gap, o): o as path.hatch takes it, and lit, a vec toward the light: what the shape moved that far covers is left bare; gives the path), water at night in level lines laid so close they close up black (black_water(region, holes, ink, o); o: gap, wave, weight, seed), and the moon's road on it as slivers to leave bare (moon_road; o.split leaves a reflection dark). |
| `lib/gothic` | Gothic figures: headstones (headstone, kinds round, gothic, shoulder, cross), bare trees, rooks flying and perched, reeds, as closed shapes to mass; a star that watches (watcher), looking-glasses with their glints (looking_glass, glints), a canvas reflected or a text written backwards (reflected, backwards); swords and knives of black glass (sword, glass_knife). Each draws in the ink it's given; glints(glass, centre, size, ink) gives a canvas. |
| `lib/leaves` | A journal's aged leaves: leaf(name, seed, o) gives a leaf stained, foxed, folded, tide-marked and burnt or rotted at its edges (o: size; ink, black; stains, 3, in tea, [96, 58, 20], stain_size [110, 90] and stain_strength [0.1, 0.08]; foxing, 140, in fox, [110, 66, 26], foxing_margin 30 in; fold, "none", "down" or "across"; tide, 0, in tide_ink; burn, 1, with char, brown, brown_width and rim); place, place_open, clear and jot put figures and notes on it with the account kept off them; bind(leaf, account, o) walls the account round them and gives the page (o: size, hand, area, density). Writing: note (a cursive note turned a little, o.hand for another hand), centred, wall (o.density, 0.5, how much text it's given), ribbon(points, width, text, hand, ink) (a band of writing along a curve, #{ canvas, hole }), old_text, repeated; the hands: wall_hand, note_hand, figures_hand, title_hand, carved_hand; the ageing on its own: stains, foxing, crease, tidemarks, scorch (stains, foxing and crease give a canvas to add). |
| `lib/circular_maze`, `lib/steiner`, `lib/crt` | A circular maze's rings and its way through; the Steiner triple system S(2, 3, 13) (its 26 triples, and the pairs and third points they make); remainders, gcd, lcm and the Chinese remainder theorem. |
| `lib/symbol_rings` | Rings of a base's symbols and the walks round them, for the symbol ring illustrations; arrowhead(tip, direction, size) draws an arrowhead; draw_walk, draw_symbols and draw_middle give a canvas of what they draw. |
| `lib/marks` | Marks set round shapes: corners(path), each corner of each subpath as #{ at, out, angle } (out the unit vec away from the shape, halfway between its two edges and turned away from the subpath's middle; an open subpath's ends too, out along it); on_edges(path, count), count places evenly along each edge between corners, out the edge's side away from the middle; and staff(from, to, glyphs, style, o), a canvas: glyphs strung evenly on a stem from `from` to `to`, turned to run along it, each centred on its place, the stem broken round each (o: size, the glyphs' scale, 0 to fit the one reaching furthest along the stem to nine tenths of the room each has; gap 2; ends "none", "ring", "bar" or "dot"; end_size, a third of the longest glyph's reach; glyph_style, style). |
| `lib/veve` | Vévés, drawn in one heavy ink, each stroke a path: fringe(path, o), ticks along one side (o: gap 8, length 10, side 1, to the left of the way it runs, outward round an arc drawn clockwise; -1 the right; 0 across); dots(path, o), small circles along it to fill (gap 10, size 2.5, a dot's radius); what lines end in, at a point, size long, pointing an angle: cross(at, size, angle) (centred, its arms knobbed), trefoil, fork, ring, fern(from, to, o) (a stem with barbs in pairs leaning toward `to`: count 8, length a quarter of the stem, spread 0.6, taper 0.4, bare 0.15), and any by name with terminal(kind, at, size, angle); ray(from, to, kind, size), a line ending in one; mirror(path, axis), a half and its mirror image across x = axis; and sigil(center, size, o), a whole vévé picked by o.seed (0), as #{ lines, fill }, the lines to draw in a heavy pen and the dots to lay flat. |
| `lib/spirals` | Spirals, and circles packed to hold them: spiral(center, radius, o), wound from o.inner (0) out (o: turns 4; angle 0, where it ends; clockwise true); pack(region, o), circles filling a closed shape, the biggest room first, as #{ center, radius } (o: sizes [12, 90], each circle's cap picked between them; gap 4; seed 0; count 300, at most); panel(region, o), a path: a spiral in each circle pack finds, wound either way, its turns o.spacing (6) apart, and a ring round each where o.rings (true). |
| `lib/map` | Maps drawn as old engraved maps are, each part a path or a canvas, in o's pen (near-black; fine for shading and a coast's second line) and text (plain, near-black): coast(points, o), a coastline roughened from a few points (o: closed true; detail 5, how often each span is split; rough 0.3, how far its middle moves; seed 0) and shore(coast, d), its second line d outside it; river(points, o), a river winding through points (o: step 11, the swings' spacing; wind 1.2, how far a swing goes, in steps; seed 0); border(points, o), dashed (o: dash 7, gap 5, curved false); mountains(points, o), a range along a ridge (o: size [34, 56], their heights; spacing 0.7; band 24, how far either side of the ridge; names, the glyphs to pick among; seed 0); forest(region, o), trees filling a closed shape (o: size 13, spacing 0.75, names ["tree"], seed 0); town(at, name, o), a mark and its name (o: kind town, city or castle; size 18 across, a castle 32; side right, left, above or below); pointer(at, name, angle, o), a diamond off the map's edge, its name beyond its tail (o: size 60); compass(at, o), a compass rose (o: size 80, north "N"); lettering(text, at, o), a name centred, or set along o.along; strew(region, name, o), waves or marsh tufts scattered (o: size 16, count 12, avoid a closed shape, seed 0); and marks(placed, o), map_marks glyphs drawn in order, each covering, with o.halo (a fifth of its size) round it, the lines of those before it, as the rest draw theirs. |
| `lib/callouts` | Labels for a figure, in o's pen (near-black) and text (plain, near-black): aligned(points, labels, x, o), labels in a column at x, each as high as its point as the others let it be (o: gap 6, align right or left, leaders false, a line to each point stopping clear 4 short); around(points, labels, tree, o), each label at the first of eight places round its point, distance (26) off or twice that, clear of the avoidance tree and the labels set before it, which join the tree (o: leaders true, clear 3, margin 4); across(y, x0, x1, o), a rule broken round o.avoid (a closed shape, clear 8), labelled left and right under its ends and over on it at its start (in o.small, plain at 11); swatches(colors, at, o), a row of colour squares laid flat and outlined, names under them (o: size 24, gap 6, names, across true; false runs down, the names beside them). |
| `lib/graph_maps` | A Graph drawn as a map, what graph_map and modular_maze draw with: draw(graph, options, styles, who) lays it out and draws it as graph_map does, with a style for each way (edge_styles and line_styles, by index) and the places listed in twice boxed twice; check(options, who) checks label_place. |

## Building

### `journalbuild NAME [flags]`

Runs a journal's entries, each on its own, with the visual editor's edits (edits/ENTRY.json), and renders their pages, an entry's into a directory named for it. An entry that fails doesn't stop the others rendering: the failures, and why, are listed at the end, and the exit status is 1.

| argument | what it does | takes |
|---|---|---|
| `NAME` | Which journal. | a directory with a journal.json in the journals directories (the first that has it), or a journal directory's path (anything with a slash). |

| option | default | what it does | takes |
|---|---|---|---|
| `--entry E,...` | every entry, in order | Builds only these entries. | entry names, separated by commas, as --entry letter_1. |
| `--page P,...` | every page | Renders only these pages of each entry built; other pages' existing output is kept. | page indices (from 0) or names, separated by commas, as --page 0,maze. |
| `--scale S` | 1 | Scales output images, brushes included; Darkly work scales with output size, so 0.25 renders much faster. | a positive number. |
| `--supersample K` | 3 | Renders Darkly output K times larger and filters it back down, smoothing thin, aliased strokes; memory grows with K squared. Stops short of K where a render would pass 8192 pixels across or down. | a number of at least 1; 1 turns it off. |
| `--renderer R` | tiles | What draws the strokes and floods, other than with --svg. tiles draws them many at once, in tiles of the page, with shaders of its own for the brushes used most (the pens, inks and quills, the Airbrush, the watercolours, Liquify and many more) and Darkly's for the rest; what it draws can't be told from Darkly's by eye, though its pixels differ by a step or two here and there. exact draws in tiles as well, but every stroke with Darkly's shaders, to the pixel. darkly is Darkly's own engine, which draws every stroke one at a time. Each is several times slower than the one before it on most pages. Strokes in brushes that read the page as they're drawn go one at a time except in tiles, and there only those of a few brushes do (Blur, Smudge, Clone and Sanguine among them). | tiles, exact or darkly. |
| `--svg` | off | Renders each canvas as an SVG, PAGE_CANVAS.svg, and that SVG as a PNG, on the CPU, instead of with Darkly: it needs no GPU, and so takes no --parchment, --pdf, --stitch, --supersample or --renderer. What's happened to a page (page.add(effect): water, bled ink, fire, folds, tears, the sun, stains, wear, a gutter, a deckle) isn't drawn in it, nor floods' grain and textures. | a flag. |
| `--answers` | off | Also writes each entry's answer key, answers.md, beside its renders: every chain it ran (lock.run), what each was given and shows, and each deduction lock's solution: its steps, its hints from the vaguest, and its effort. | a flag. |
| `--strict-glyphs` | off | Fails an entry before rendering it if any of its characters had no glyph, rather than drawing it as X and warning. | a flag. |
| `--parchment` | off | Renders each page as one image, darkly_PAGE.png, its canvases layered on its paper (page.paper, or the journal's: procedural parchment unless they say); light inks are drawn dark (but floods), and ink soaks in a little unevenly, very slightly thinner in places. | a flag. |
| `--pdf` | off | Puts each entry's pages in one PDF, ENTRY.pdf, a page each at 150 canvas units to the inch, rather than writing images; on parchment with --parchment; with --stitch, a page for each stitch instead. A PDF page longer than 200 inches, the most one can be, is scaled down to fit. | a flag. |
| `--stitch N`, `--stitch entry`, `--stitch journal`, `--stitch rows` | off | Also lays every N pages side by side, in order, tops level, named for the pages they hold: page_0 to page_5 as darkly_page_0-5.png (the last may have fewer; a page left alone is not stitched). Pages are rendered one image each, as with --parchment, on parchment with it. With --pdf, the PDF's pages are the stitches instead, a page left alone at the end a page of its own. entry does the same with all of an entry's pages in one stitch. journal lays the pages of every entry built side by side in one image, in the entries' order (or --entry's), NAME.png in the output directory, beside the entries' directories; with --pdf, NAME.pdf, of one page, is written instead of a PDF for each entry. rows is journal with each entry's pages on a row of their own, one under another. An entry that fails is left out of them. | a whole number of at least 1, entry, journal or rows. |
| `--crop X,Y,W,H` | the whole page | Renders only that region of each page, in canvas units, X and Y its top-left corner: to look closely at part of a page, quickly. | four numbers, separated by commas, the width and height above 0. |
| `--sheet COLS` | off | Renders each entry's pages as one contact sheet instead, sheet.png in its directory, COLS pages across, in order (with --svg, from the SVG renders); it takes no --pdf or --stitch. | a whole number of at least 1. |
| `--run FILE.rhai` | off | Runs a script with the journal's files instead of its entries, as an entry is run, and renders the pages it adds, if any, into a directory named for the file: for trying something out. It takes no --entry. | a rhai script's path. |
| `--journals-dir DIR` | the repository's journals/, then webapp/journals/ (the web editor's built-in journals) | Where journals are, in place of the default's two. | a directory. |
| `--library DIR` | the repository's webapp/library/ | The built-in library the journal's files stand in front of. | a directory. |
| `--output-dir DIR` | NAME_output in the current directory | Where renders go, a directory for each entry. The default's entry directories are emptied first, except with --page (and an earlier --stitch journal or rows image or PDF removed, when every entry is built whole); in a given directory, earlier .png, .svg and .pdf renders in an entry's directory are cleared first, except with --page. | a directory. |

### `journalbuild --check-locks [NAME] [--journals-dir DIR] [--library DIR]`

Runs every lock file's examples, and every chain file's, through lock and unlock instead of building a journal: the library's, or with NAME, the journal's own, and then the journal's checks (checks/NAME.rhai, each passing if it runs without an error). Unlocking must give back what was locked: the example's inputs, and a chain's fixed inputs; a chain with every input fixed is checked without an example.

| option | default | what it does | takes |
|---|---|---|---|
| `NAME` | none: the library's | Which journal's lock and chain files. | a journal, as journalbuild NAME takes it. |
| `--journals-dir DIR`, `--library DIR` | the repository's | As for journalbuild NAME. | a directory. |

### `journalbuild --check-gpu`

Checks that Darkly can render here, that there's a GPU wgpu can use, instead of building a journal. Fails if there isn't one; --svg renders still work without one.
