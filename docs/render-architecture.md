# Rendering 100 times faster: an architecture

This is the design for how pages are drawn, and what came of building it.
`journalbuild` and the web editor both draw with it. Times are from an M2 MacBook Air,
at full size, on the first page of each of 41 entries, unless they say otherwise.

## In short

- **Drawing those pages takes 4.8 seconds, down from 94.** That's 20 times faster
  overall, not 100. The End is 82 times faster, and the other slow pages mostly 15 to
  35. The ones that took under a second to begin with gain 3 to 19 times.
- **A full run is three times faster than the last release.** Every page of every
  journal, all 405, takes 52 s, scripts included. It took 153.
- **The slow part was starting GPU jobs, not laying ink.** Darkly draws one stroke at a
  time, so those pages' 338,000 strokes became 3.6 million jobs. Now the GPU gets
  thousands of strokes at once, cut into small tiles, and most pages take under a
  hundred jobs.
- **Per-stroke gradients stay.** They're a requirement, so anything that can't draw
  them was ruled out. Every figure here has them on.
- **Pages look the same but aren't identical to the pixel.** Over all 405 pages, two
  inked pixels in 100,000 are off by more than 8 of 255. `--renderer exact` still
  draws what Darkly does.
- **What's left is spread out.** Watercolour takes 28% of the GPU's time. Half of a
  light page's time goes on filtering it down to size. On a run of first pages,
  scripts take longer than drawing.

## What's built

| First page | Darkly, s | Exact tiles (last release), s | Now, s | Times faster than Darkly |
|---|---|---|---|---|
| The End | 8.0 | 0.30 | 0.10 | 82 |
| prism_hymnal_three: fills | 6.4 | 5.7 | 0.19 | 34 |
| belfry, verdant, welcome_home, vigil | 14.8 | 1.6 | 0.45 | 33 |
| door | 4.1 | 0.49 | 0.15 | 27 |
| dry_harbor | 4.3 | 1.8 | 0.17 | 25 |
| undertide | 4.3 | 1.2 | 0.23 | 19 |
| moon_wake: mostly watercolour | 3.7 | 2.6 | 0.69 | 5 |
| **All 41 entries** | **94.0** | **28.6** | **4.8** | **20** |

Whole runs of `journalbuild`, scripts and PNGs included, with every journal one after
another:

| Seconds | Before any of this | Last release | Now |
|---|---|---|---|
| First pages only | 173 | 38 | 21 |
| Every page | | 153 | 52 |
| claude_generated, every page | | 113 | 29 |
| showcase, every page | | 22 | 11 |

At `--scale 2`, The End takes 3.7 s with its script. It took 41 before any of this, and
5.5 in the last release.

I'd expected about 50 times for drawing, going by a prototype that only drew the three
main pens. Part of the gap is shortcuts it took and this doesn't. It kept one average
for each output pixel in place of nine samples, worked out a dab's edge once for all
nine, and didn't round ink to 8 bits as Darkly does. The last two showed, on small
letters and faint dabs.

## Where the time went

Before anything was built:

| 40 entries, first pages | Seconds |
|---|---|
| Running scripts | 78.6 |
| Drawing | 75.3 |
| Writing PNGs | 0.6 |

Three things show that jobs are what cost, not pixels:

- The number of jobs explains 79% of the difference in GPU time between pages.
  The area of ink explains 3%.
- Without supersampling there are a ninth of the pixels, but Darkly is only 2.6
  to 4.6 times faster.
- Each gradient needs a pass of its own, as big as the page. The End has 364, and
  is the slowest page of all.

So faster shaders or fewer samples alone couldn't do it. The unit of work had to
change from a stroke to a page.

## How a page gets drawn

```
script ─> strokes ─> runs ─> tile lists ─> pixels ─> filter ─> PNG
                     CPU     CPU           GPU       GPU       CPU
```

The renderer is in `src/journal/tiles/`. It takes over at `render_started` in
`src/journal/darkly.rs`, which both `journalbuild` and the web editor call. Scripts,
canvases and stitching are as they were. The Darkly fork didn't need to change, and the
shader code that repeats Darkly's keeps its AGPL licence.

What happens to a page once it's drawn (water, fire, folds) is worked on the GPU as
well, before the PNG: [page damage](#page-damage).

There are two ways to draw a tile. This is the quick one, which 33 brushes have, with
nearly all the strokes. The rest are drawn the exact way: the same tile lists, but
Darkly's own shader at every sample.

### 1. Strokes become runs

A run is up to 64 evenly spaced dabs, held in 48 bytes: where the first is, its size
and pressure, how much each changes by the next, and its number. dry_harbor's
3.8 million dabs become about 450,000 runs.

- **The CPU walks each stroke as Darkly does,** a dab at a time. It puts as many into a
  run as sit within 0.03 render pixels of evenly spaced.
- **The GPU works out each dab from its run** when a pixel needs it. That includes its
  random numbers, since Darkly makes those from the stroke's seed and the dab's
  number.
- **Threads share the strokes out,** and a long stroke is split between them. One of
  dry_harbor's has 2.9 million points. On one thread it held up the page for 260 ms.

### 2. Runs go into tiles

A tile is 24 by 24 render pixels, which is 8 by 8 on the finished page. The CPU lists
the runs that reach each tile, in drawing order, and sorts the tiles into jobs, each
drawing with one brush. The End takes one job for its strokes and dry_harbor 72.

### 3. Each pixel draws itself

There's one GPU thread for each output pixel, and it draws all nine of the pixel's
samples at once:

```wgsl
var shows = nine ones;                  // how much still shows through each sample
for stroke in tile, last to first {
    if nothing shows through { break; }
    var laid = nine zeros;              // this stroke's dabs, built up
    for run in stroke {
        for dab in the dabs of the run that reach this pixel {
            laid = built_up(laid, pressure * coverage(dab, nine samples));
        }
    }
    ink   += colour(stroke) * shows * laid;
    shows *= 1 - laid;
}
```

- **Covered ink is never drawn,** because each pixel starts at the top.
- **One small equation gives the dabs of a run that reach a pixel,** so pixels
  don't search for them.
- **What the samples share is worked out once:** a dab's place, size, turn and random
  numbers. Its edge is worked out for each sample: once a pixel made small letters
  look light.
- **Ink builds up in steps of 1 in 255,** as Darkly's textures hold it. Without that,
  faint dabs come out the wrong strength.

### 4. The filter

The same Lanczos filter as before brings the page down to size, with the same result
to the bit. Pixels above and below each other add up many of the same rows, and now
they share the sums. That took it from 34 ms a page to 13.

### Brushes with a wash

The Iron Gall Quill, and any brush with `buildup` below 1, adds only as much ink
as the paper under it will still take, so it can't be drawn from the top. Their jobs
go through a tile's strokes from the first to the last.

### Gradients

A gradient can run along each stroke, down each path or across the page, and each
stroke can be a shade of its own. Darkly paints the strokes that share one white, on a
layer the size of the page, then each pixel gets the colour of the nearest stroke.
The layers were what was slow. Tiles keep the rule and drop the layers:

- **Strokes that share a gradient are drawn as a group,** in white, only in the tiles
  they reach.
- **Each pixel then takes its colour from the nearest point of those strokes:** how far
  along or down it is, in that stroke's own shade. It's the shader code the journal
  already used.
- **A tile goes through one group after another in the same job.** The End has 364 of
  them, which used to be 364 passes over the page.

## What each kind of stroke needs

The GPU's average time to draw a brush's strokes in one tile, over every page of five
journals:

| Brush | Exact, µs | Quick, µs | Times faster | Share of the GPU's time now |
|---|---|---|---|---|
| Rough Watercolor | drawn by Darkly | 0.65 | | 28% |
| Rough Ink | 26.1 | 2.5 | 10 | 20% |
| Ink Pen | 2.9 | 0.8 | 3.6 | 10% |
| Cinder | 6.6 | not built | | 7% |
| Iron Gall Quill | 7.9 | 2.7 | 2.9 | 7% |
| Mezzotint | 51 | 9.5 | 5.4 | 6% |
| Fills | drawn on the CPU | 1.2 | | 4% |
| Scorch | 4.3 | 1.7 | 2.5 | 4% |
| Airbrush | 6.4 | 1.8 | 3.5 | 3% |
| Fraktur | 5.0 | 2.2 | 2.3 | 1% |
| Calligraphy | 3.6 | 0.8 | 4.6 | under 1% |

All of it together takes 20 s now. The exact way took 68, not counting watercolours
and fills.

`quick.rs` reads what a brush does from the shader Darkly compiles for it, and makes the
quick one from that. A brush with anything in it that this doesn't know is drawn the
exact way, so a new brush always works.

### Watercolour and Liquify

These pick up the colour of the page under each dab, so they have to wait for what's
below them. Only strokes that overlap need to wait for each other, so they go in
groups that are clear of each other. Each group takes two jobs: one looks at the ink
under every dab, and one draws.

Their gradients work as for any other brush. Blur, Smudge, Clone and Sanguine are still
drawn by Darkly, a stroke at a time, on the ink the tiles have.

### Fills

The CPU finds which of a tile's pixels are inside a fill, and which of its edges could
be nearest. The GPU works out how far each pixel is from those, and from that its edge,
colour and texture. Only fills coloured by a picture are still drawn on the CPU.

## Page damage

Water, fire, folds and the rest were worked out on the CPU, a pixel at a time. Now
they're worked on the GPU, in `src/journal/gpu_damage/`, and so is the paper under
them. Over every page of every journal, that takes 4.1 s in place of 46.9.

One page, 1400 by 1900, with its paper painted and the page read back:

| With | On the CPU, ms | On the GPU, ms | Times faster |
|---|---|---|---|
| Nothing but its paper | 205 | 16 | 13 |
| Crumple | 920 | 46 | 20 |
| Water, one stain as big as the page | 569 | 53 | 11 |
| Fold | 434 | 24 | 18 |
| Fire | 369 | 48 | 8 |
| Tear | 339 | 35 | 10 |
| Bleed | 295 | 28 | 11 |
| Sun | 293 | 24 | 12 |
| Wear | 270 | 19 | 14 |
| Stains, gutter or deckle | 206 to 215 | 16 | 13 |

- **The page stays on the GPU from one effect to the next.** Its ink goes up once. Each
  effect works on the ink, the paper and how much of the paper is left, and only the
  finished page comes back.
- **Some of it is still the CPU's:** filling outlines in, where folds and stains fall,
  and finding the scraps of paper a fire or a tear cuts loose. For the scraps, which
  pixels are gone has to come back partway, a bit each.
- **The CPU's version is still there.** It draws pages too big for the GPU to hold, and
  all of them with `JOURNAL_CPU_PIXELS=1`. Both have to change together:
  `tests/gpu_damage.rs` does every effect both ways and compares them.
- **Pages look the same but aren't identical.** Over all 490 pages, 39 pixels are off by
  more than 3 of 255, and the furthest off is 13.

## Making scripts faster

1. **Skip a needless search** (built). Each time a closure reads a variable it
   captured, rhai first looks through every function by name. Once a script is
   compiled, `slots.rs` now fills in where each captured variable is, as rhai
   does for all the others, with no change to rhai. The 40 scripts went from
   78.6 s to about 68, and black_halls_first_draft from 13.3 s to 6.9. It also
   ends the trap where a captured variable named like a function was read as the
   function. Every stroke on all 398 of their pages came out the same.
2. **Run entries side by side** (built). Each already has an engine of its own. On
   eight threads, all 40 finished in 16.5 s, about as long as the slowest one
   takes.
3. **Quicker functions** (built). Little of what's left was rhai's: 78% of the
   scripts' time went on the functions they call, and 20% on rhai itself. Added up,
   the 41 scripts now take 42.4 s, from 75.7, and side by side 9 s, from 16, with
   every stroke the same. The seconds are what each saves of the 75.7:
   - *Cutting strokes round shapes* (`keep_bare`, `erase_inside`, hatching round
     holes), 12 s. A shape is made ready once (`clip::Cutter`), strokes clear of it
     are left alone, and a long line looks only at the edges along its way.
   - *Joining letters*, 9 s. A join is given up as soon as it costs more than the
     best one so far.
   - *Avoidance trees and free regions*, 5 s. Everything's filed under the cells its
     box is over, so less has to be looked at.
   - *Text in shapes and along paths*, 4 s. Each line tried reads the text left to
     place, where it used to copy it.
   - *Calling scripts' functions back*, 2 s. rhai forgets which functions a callback
     calls from one call to the next; `callback.rs` has it remember. A hatch asks for
     its spacing once at each point, not twice.
   - *Calling built-in functions*, 2 s. rhai looks for a script's function first, at
     every call. `slots.rs` marks the calls that can only mean a built-in one. So a
     lib's function is no longer called in place of a method of its name.
   - *`art::snake`*, 1 s. It worked every snake out twice.

   Of what's left, rhai itself is the biggest part, about 10 s. Some 3 s of that is
   small functions of numbers (hatch spacings, warps), which could be compiled to
   machine code. Not tried.
4. **Keep finished canvases.** If an entry and the files it read haven't changed,
   its script needn't run again. Not tried.

With the first three and the new renderer, a run of first pages takes 21 s instead of
173.

## Keeping the machine busy

- **Pages overlap** (built). While the GPU draws one page, the CPU gets the next one
  ready, and another thread saves the one before.
- **Drawing further ahead doesn't help.** Two or three pages ahead gained 3% at most,
  and took more memory.
- **Never wait for the GPU inside wgpu's `poll` with more to send.** It holds a lock
  that sending needs.
- **Stay running** (not built). Starting Darkly's engine takes 0.1 s, and each brush's
  shader 0.1 to 0.2 s the first time macOS sees it. A `journalbuild` that watches the
  journal pays that once.
- **Keep unchanged tiles** (not built). After an edit, a tile whose list is the same
  needn't be drawn again. That needs seeds that stay put: today, adding a stroke
  changes the seed of every later one (`stroke_seeds`).

## In the browser

The web editor draws the same way through WebGPU. I tried 18 pages in Chrome: each
matches what `journalbuild` draws but for at most 277 pixels, where the browser's maths
places a dab differently. Safari and Firefox haven't been tried with the quick way.

Drawing a preview at its usual size (scale 0.5) in Chrome, scripts not counted:

| Page | Darkly, ms | Exact tiles (last release), ms | Now, ms | Times faster than Darkly |
|---|---|---|---|---|
| prism_hymnal_three: fills | 7,444 | 6,952 | 395 | 19 |
| verdant | 1,097 | 192 | 103 | 11 |
| welcome_home | 1,450 | 272 | 141 | 10 |
| door | 1,443 | 307 | 172 | 8 |
| becoming_us | 1,008 | 597 | 150 | 7 |
| black_halls_second_draft | 2,596 | 1,055 | 447 | 6 |
| undertide | 1,512 | 648 | 295 | 5 |
| dry_harbor | 1,594 | 846 | 335 | 5 |
| The End | 3,342 | 778 | 782 | 4 |
| moon_wake: mostly watercolour | 1,076 | 682 | 372 | 3 |

Light pages take 10 to 28 ms. The End didn't gain that time because most of its time
wasn't drawing: it was the page's water damage, which one CPU thread did alone. That's
on the GPU now. A 900 by 1200 page with seven effects took Chromium 4.2 s, and takes it
0.09.

A browser gives this one CPU thread, so placing dabs costs more there than natively.
The GPU could do that too, as [Vello](https://github.com/linebender/vello) does.

Scripts gain a little less from the quicker functions than they do natively. Timed in
Node, whose engine is Chrome's, struck_names went from 8.0 s to 3.6, black_halls from
8.0 to 4.0, moonwater from 3.8 to 2.1 and the showcase from 4.9 to 4.5.

## Keeping pages the same

`--renderer` picks between three ways to draw:

| | How | Against Darkly |
|---|---|---|
| `tiles`, the default | The quick way, and the exact way for brushes without one | Looks the same |
| `exact` | Darkly's own shaders, in tiles | The same but for the odd pixel, by 1 of 255, and washes that cross the page's edge |
| `darkly` | Darkly's engine, a stroke at a time | |

Against the last release, over all 405 pages, one in five inked pixels differs at all,
nearly always by 1 of 255. Four pixels in the whole library are off by more than 30,
all on pages with photocopy wear, where one step can turn a speck on or off.

Darkly keeps ink that falls off the page while it draws, and a wash there picks some
of it up. Tiles keep none, so pages with such washes come out up to 15 of 255 off
Darkly's. That was already so in the last release.

`tests/svg_renders` only compares SVGs, so it can't notice a change in these.
`tests/tiles.rs` draws pages all three ways and compares them, pixel by pixel: every
brush, every kind of gradient, brushes that read the page, every kind of fill, and
the smoke fixture. The exact and the quick way each have limits of their own there.

## What's next

Everything in the first plan is built but its last step, keeping canvases and tiles.
In the order I'd do what's left:

1. **Keep finished canvases and tiles,** and a `journalbuild` that stays running. After
   a change to one entry, a journal's other entries needn't run or draw again.
2. **Small gains in drawing.** A quick form for Cinder would take 10 to 15 ms off a
   dozen pages. Skipping the edge maths in the middle of a watercolour's dabs might
   save a fifth of its time. Filtering only the tiles that have ink would help light
   pages.

## What could go wrong

- **Some brushes exist twice.** A quick form repeats Darkly's maths, so a change to a
  tip in the fork can leave it behind. `tests/tiles.rs` would catch that.
- **Paper and page damage exist twice,** on the CPU and in shaders. `tests/gpu_damage.rs`
  fails if only one of them changes.
- **Heat.** This Mac has no fan. After a minute of steady drawing its pages took
  nearly twice as long.
- **Bigger GPUs are untested.** I only had this Mac. The work spreads over a GPU's
  cores, so more of them should help.

## Found along the way

- **`prism_hymnal_three` crashed `journalbuild` on page 0** (fixed). A layer came out
  8,448 pixels tall, and the limit was 8,192.
- **A warning was wrong** (fixed). It said Darkly caps pressure at 1, "so their
  heaviest parts look the same". Only the opacity stops there. Most brushes' strokes
  keep getting wider, so now it's only given for those that don't.
- **Darkly leaves stray ink when a watercolour follows a Blur in one layer** (not
  fixed). To save time between strokes it keeps its working textures, and a Blur
  leaves the page's ink in one that a watercolour takes to be empty. None of the
  40 pages shows it. The tile renderer keeps the two apart.
- **Identical dots come out in two sizes on loche_rules.** Of 49, 28 get two dabs
  and 21 get three, from rounding in where dabs are placed.

## Appendix: page by page

The first page of each entry at full size, drawing only: from its strokes to the
finished image, without its script or the PNG.

| Page | Strokes | Darkly, ms | Exact tiles, ms | Now, ms | Times faster than Darkly |
|---|---|---|---|---|---|
| the_end | 1,693 | 8,038 | 297 | 98 | 82 |
| prism_hymnal_three | 1,052 | 6,445 | 5,716 | 191 | 34 |
| black_halls_second_draft | 3,535 | 5,399 | 819 | 216 | 25 |
| welcome_home | 413 | 4,343 | 472 | 118 | 37 |
| undertide | 324 | 4,342 | 1,245 | 230 | 19 |
| dry_harbor | 171 | 4,309 | 1,758 | 174 | 25 |
| becoming_us | 719 | 4,273 | 1,761 | 155 | 27 |
| door | 2,549 | 4,123 | 487 | 151 | 27 |
| belfry | 2,332 | 3,729 | 395 | 113 | 33 |
| moon_wake | 692 | 3,672 | 2,571 | 689 | 5 |
| verdant | 2,294 | 3,436 | 370 | 110 | 31 |
| black_halls_third_draft | 3,408 | 3,308 | 902 | 245 | 14 |
| vigil | 2,225 | 3,244 | 370 | 114 | 29 |
| moonwater | 1,507 | 3,228 | 636 | 160 | 20 |
| almanac | 2,092 | 3,041 | 354 | 110 | 28 |
| apothecary | 2,471 | 2,924 | 358 | 105 | 28 |
| prism_hymnal | 577 | 2,748 | 2,567 | 188 | 15 |
| black_halls | 1,320 | 2,720 | 457 | 165 | 16 |
| warden | 1,800 | 2,707 | 345 | 103 | 26 |
| black_halls_first_draft | 1,811 | 2,665 | 405 | 135 | 20 |
| mere | 1,257 | 2,635 | 521 | 126 | 21 |
| psalter | 1,187 | 2,382 | 415 | 122 | 19 |
| struck_names | 942 | 2,209 | 1,403 | 130 | 17 |
| black_glass | 218 | 1,793 | 619 | 139 | 13 |
| prism_hymnal_two | 3,080 | 1,399 | 861 | 75 | 19 |
| night_almanac | 1,287 | 857 | 304 | 92 | 9 |
| first_codex | 283 | 767 | 275 | 40 | 19 |
| matter_of_pyrius | 3,551 | 592 | 551 | 80 | 7 |
| missing_pages | 1,570 | 559 | 243 | 104 | 5 |
| response_1 | 1,015 | 457 | 210 | 74 | 6 |
| entry_18 | 4,146 | 415 | 180 | 40 | 10 |
| every_way | 280 | 263 | 160 | 46 | 6 |
| entry_17 | 601 | 148 | 54 | 17 | 9 |
| loche_rules | 1,097 | 144 | 72 | 23 | 6 |
| mikey_proofs | 1,166 | 137 | 73 | 22 | 6 |
| letter_1 | 541 | 125 | 123 | 37 | 3 |
| copper_letter_1 | 357 | 123 | 34 | 11 | 11 |
| raven_constellations | 83 | 86 | 53 | 18 | 5 |
| showcase (title page) | 117 | 80 | 50 | 20 | 4 |
| black_priests | 111 | 74 | 40 | 15 | 5 |
| lang_font | 213 | 61 | 29 | 10 | 6 |

## Appendix: how this was measured

- Each page was drawn a few times over, one at a time, with its engine and shaders
  already warm, and the best time counts. The Mac was left to cool first.
- Darkly's times and the exact tiles' are from when the exact tiles were built, on the
  same pages and the same Mac.
- Whole runs were timed once each, after a minute's cooling, with nothing else running.
- GPU times are the GPU's own timestamps around each job.
- Script times are for the entry's whole script, not only its first page.
