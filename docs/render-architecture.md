# Rendering 100 times faster: an architecture

This is a design for replacing how pages are drawn, tested with a prototype. Its
first two steps are built: the quick fixes, and the exact renderer, which
`journalbuild` and the web editor now draw with (see "What's built"). Times are from
an M2 MacBook Air, on the first page of each of 40 entries (ten pages of the
showcase), and are the prototype's unless they say otherwise.

## In short

- **The slow part is starting GPU jobs, not laying ink.** Darkly draws one
  stroke at a time, so those pages' 338,000 strokes become 3.6 million jobs.
- **The design gives the GPU a whole page at once,** cut into small tiles. Each
  pixel looks up the strokes that cross its tile, works down from the top one,
  and stops when nothing underneath can show.
- **It reaches 100 times on two of the four slowest pages.** From strokes to
  finished PNG, the prototype drew The End 259 times faster than Darkly,
  welcome_home 100, undertide 92 and dry_harbor 69. Over 35 pages it averaged 79
  times. That's for strokes in the three main pens, which are 85% of all stroke
  length.
- **Per-stroke gradients stay.** They're a requirement, so anything that can't draw
  them is ruled out. The figures above have them on. An exact way of drawing gives
  the same pixels as today, and a fast way comes close.
- **For the whole library I expect about 50 times on this Mac.** Watercolour, Liquify
  and fills aren't built yet. Light pages gain less, mostly 10 to 20 times.
- **Scripts are the other half of the wait.** They take 79 of a full run's 155
  seconds. Two changes, both built, bring that to 17.

## What's built

`journalbuild` draws strokes in tiles, the exact way: Darkly's own dabs and shader
code, gradients included. `--renderer darkly` draws them as before, a stroke at a
time. Every option works with either, and images and PDFs came out the same. The web
editor draws in tiles too (see "In the browser").

| First page | Darkly, s | Tiles, s | Times faster |
|---|---|---|---|
| The End | 8.0 | 0.30 | 27 |
| belfry, verdant, welcome_home, vigil | 14.8 | 1.6 | 9 |
| door | 4.1 | 0.49 | 8 |
| undertide | 4.3 | 1.2 | 3.5 |
| dry_harbor | 4.3 | 1.8 | 2.5 |
| moon_wake: mostly watercolour | 3.7 | 2.6 | 1.4 |
| prism_hymnal_three: fills | 6.4 | 5.7 | 1.1 |
| **All 41 entries** | **94.0** | **28.6** | **3.3** |

What's left is what the next steps are for. About 9 s is the three prism_hymnals,
mostly fills. The rest is mostly the GPU going through dabs a sample at a time, and
Darkly's engine drawing watercolours.

- **The pixels are the same.** On 25 of the 41 pages none differs. On eight more at
  most 14 do, by 1 of 255 on white or black. (Nearly clear pixels can hold another
  colour, too faint to show.)
- **The other eight have washes that cross the page's edge.** Darkly keeps ink that
  falls off the page while it draws, and a wash there picks some of it up. Tiles
  keep none. Most of those pages' pixels are the same and the rest are close: at
  most 15 of 255 off on dry_harbor, 10 on moon_wake, where it reaches two pixels in
  five, and 8 or less on the others.
- **The quick fixes are always on.** With the first two, claude_generated's scripts
  went from 73.6 s to 19.3, and event_22's from 11.2 to 6.5. Quicker functions came
  after (see "Making scripts faster").
- **A whole run is 4.5 times faster.** `journalbuild` over every journal, first pages
  only, took 173 s before, 107 with the first quick fixes, 47 with the tiles as well,
  and 38 with the quicker functions.
- **Big pages no longer go the slow way.** The GPU is asked for buffers over 128 MB,
  which pages at `--scale 2` need. There The End went from 41 s to 5.5, script
  included, and moon_wake took half the memory.

## Where the time goes today

This is before anything was built:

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

So faster shaders or fewer samples can't bring 100 times. The unit of work has to
change from a stroke to a page.

## How a page gets drawn

```
script ─> strokes ─> runs ─> tile lists ─> pixels ─> filter ─> PNG
 (as today)          CPU     CPU           GPU       GPU       CPU
```

The new renderer takes over at `render_started` in `src/journal/darkly.rs`, which
both `journalbuild` and the web editor call, and gives back the same `Rendered`.
Scripts, canvases, parchment, damage and stitching stay as they are.

What follows is the fast form, step 3 of the work. The exact way that's built has the
same tile lists, but draws each dab with Darkly's code, at every sample.

### 1. Strokes become runs

A run is a straight stretch of evenly spaced dabs, held in 32 bytes: where the
first dab is, the step to the next, the pressure and its step, the first dab's
number, and how many there are. dry_harbor's 3.8 million dabs become 319,000
runs.

Dabs are never stored. The GPU works each one out from its run when a pixel needs
it. That includes its random numbers, since Darkly makes those from the stroke's
seed and the dab's number.

- The CPU walks each stroke as Darkly does, a dab at a time. It packs as many dabs
  into a run as sit within 0.03 render pixels of evenly spaced.
- Strokes of one even pressure skip the walk, since their spacing never changes.
- Tiny strokes, like the dots on i's, use today's exact points. Cut any coarser,
  the dots change size.

### 2. Runs go into tiles

A tile is 8 by 8 output pixels. The CPU lists the runs that reach each tile, in
drawing order.

Only tiles with ink get memory. That ends a limit of today's renderer: large pages
lose supersampling to fit inside Darkly's 8,192 pixels.

### 3. Each pixel draws itself

There's one GPU thread for each output pixel, and it holds all nine of the
pixel's samples:

```wgsl
var show = nine ones;                   // how much still shows through each sample
for stroke in tile, last to first {
    if nothing shows through { break; }
    var clear = nine ones;              // this stroke's dabs, built up
    for run in stroke {
        for dab in the dabs of the run that reach this pixel {
            let edge = outline(dab, pixel);
            clear *= 1 - pressure * coverage(edge, nine samples);
        }
    }
    ink  += colour(stroke, pixel) * average(show * (1 - clear));
    show *= clear;
}
```

- **Strokes that share a brush go in one job:** 29 jobs for dry_harbor's 2,281
  strokes.
- **Covered ink is never drawn,** because each pixel starts at the top.
- **One small equation gives the dabs of a run that reach a pixel,** so pixels
  don't search for them.
- **A dab's outline is worked out once for all nine samples.** That alone took
  dry_harbor's drawing from 61 ms to 33.

Dabs under about 7 render pixels in radius lose detail that way, so they work out
their outline at every sample.

### 4. The filter

Each output pixel keeps its average ink, and how the ink leans across it and down
it. Today's Lanczos filter then reads those in place of nine samples. On
dry_harbor that takes 2 ms, against 9.8 when it reads every sample.

### Brushes with a wash

The Iron Gall Quill, and any brush with `buildup` below 1, adds only as much ink
as the paper under it will still take, so it can't be drawn from the top. In each
tile, the topmost stroke like that splits the list. Strokes above it are drawn
from the top down, and the rest from the bottom up.

### Gradients

A gradient can run along each stroke, down each path or across the page, and each
stroke can be a shade of its own. Today Darkly paints the strokes that share one
white, on a layer the size of the page, then gives each pixel the colour of the
nearest stroke. The layers are what's slow. Tiles keep the rule and drop the layers:

- **Strokes that share a gradient are drawn as a group.** Their ink builds up
  together. The pixel then takes its colour from the nearest stroke: how far along
  or down it the pixel is, in that stroke's own shade.
- **Finding the nearest uses work already done.** The pixel has worked out where it
  falls on each run, and each run knows how far along its stroke it is.
- **A pixel keeps the two nearest,** so the line where two strokes meet stays as
  smooth as today.
- **A tile lists every stroke that could be nearest,** even one whose own ink stops
  short of it.
- **A group is never cut short.** Elsewhere a pixel stops once nothing underneath
  can show. In a group it looks at every stroke, since a covered one can still be
  the nearest.
- **A group can mix brushes.** What a pixel knows so far passes from one brush's
  job to the next.

All this adds about 40% to the GPU's time over seven pages with gradients: 6% on
undertide, 61% on struck_names. The figures here include it.

The exact way gives each group a white layer, only in the tiles it reaches, and
colours it with the shader code the journal uses now. Groups that share no tile go
together, so The End's 364 passes become 42 rounds. Any brush without a fast form
has its gradients drawn this way.

## What each kind of stroke needs

| Strokes | Share of stroke length | How they're drawn | Where it stands |
|---|---|---|---|
| Ink Pen, Rough Ink, Calligraphy | 85% | The fast form above | Drawn the exact way for now. The prototype's fast form is 79 times faster than Darkly, gradients included. |
| Iron Gall Quill, Fraktur, Mezzotint, Cinder and other textured brushes | 10% | Darkly's own shader code at every sample, in tiles. The common ones get a fast form later. | Built |
| Airbrush, Scorch and other soft brushes | 2% | Darkly's shader code once per output pixel, since they have no fine detail | Drawn at every sample for now. The prototype took Airbrush on black_halls from 123 ms to 14. |
| Watercolour, Liquify | 3% | In rounds, below | Drawn by Darkly's engine, one at a time, between the tiles' strokes |
| Fills | on 4 pages | Below | On the CPU, as today |

### Watercolour and Liquify

These pick up the colour of the page under each dab, so they have to wait for
what's below them. For now the tiles stop at each one, and Darkly's stroke engine
draws it on what they've drawn so far, in its own pass and with its gradient. Left
that way, they alone would hold the whole library to about 12 times faster, so they
have to move too.

Only strokes that overlap need to wait for each other. Sorted that way, most
pages' watercolour strokes, up to 165 of them, fall into 4 to 9 rounds. Each round
is two jobs: one samples the page under every dab, and one draws the strokes.
moon_wake is the hard case, with 159 rounds.

With an ordinary brush of the same size standing in, those strokes took 6 to 10 ms
a page, and 28 on moon_wake. The sampling job isn't built, so its cost isn't in
those numbers.

On three pages (becoming_us, struck_names and response_1) some of these strokes
have a gradient. In the rounds, their group would get its own white layer and be
coloured as today.

### Fills

Fills run on the CPU today and take 2.5 s, most of it on prism_hymnal. At first the
tiles can take their pixels as they are. To get the speed, their edges
have to go into the tile lists, and the noise behind their textures has to be
rewritten for the GPU.

## What it adds up to

| Drawing | Today | New | |
|---|---|---|---|
| Three main pens, 35 pages, to PNG | 42.2 s | 0.53 s | Measured |
| Other brushes, 21 pages, GPU time only | 20.1 s | 0.52 s | Measured |
| Watercolour and Liquify | 4.8 s | 0.25 s | Estimated from stand-ins |
| The showcase and pages the prototype can't do | | 0.1 s | Estimated |
| **Everything but fills** | **about 73 s** | **about 1.4 s** | **Estimated: about 50 times** |

The parts were timed separately, so today's column doesn't add up exactly. Fast
forms for the quill and the soft brushes should bring the total to about 1.2 s, or
60 times. Fills have to move to the GPU as well: left on the CPU, they'd take longer
than all the rest.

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

With the first three and the new renderer, a full run should take about 10 s
instead of 155.

## Keeping the machine busy

- **Prepare whole pages side by side,** one thread each, with one thread sending
  them to the GPU and others writing PNGs. Splitting each page over every core
  left the GPU waiting.
- **Never wait for the GPU inside wgpu's `poll`.** It holds a lock that sending
  needs. Checking now and then instead took mixed pages from 20.6 ms to 15.4.
- **Speed up the walk.** On dry_harbor the CPU is now the slower side: pages come out
  every 57 ms, and the GPU is done in 34. More than a third of the walk there is
  working out the noise in the pen's pressure, which could be done less often.
- **Stay running.** Starting Darkly's engine takes 0.1 s, and each brush's shader
  0.1 to 0.2 s the first time macOS sees it. A `journalbuild` that watches the
  journal pays that once.
- **Keep unchanged tiles.** After an edit, a tile whose list is the same needn't be
  drawn again. That needs seeds that stay put: today, adding a stroke changes the
  seed of every later one (`stroke_seeds`).

## In the browser

The web editor draws in tiles through WebGPU. Of 14 pages in Chrome, nine come out to
the pixel as the old way drew them, and two more but for at most ten pixels, by 1 of
255. The other three have washes that cross the page's edge, as above. An entry's PDFs
and stitched images came out the same, byte for byte. Six of the pages did as well in
Safari's engine, but for one's washes. Firefox hasn't been tried.

Drawing a preview at its usual size (scale 0.5) in Chrome, scripts not counted:

| Page | Before, ms | Tiles, ms | Times faster |
|---|---|---|---|
| verdant | 1,097 | 192 | 5.7 |
| welcome_home | 1,450 | 272 | 5.3 |
| door | 1,443 | 307 | 4.7 |
| The End | 3,342 | 778 | 4.3 |
| black_halls_second_draft | 2,596 | 1,055 | 2.5 |
| undertide | 1,512 | 648 | 2.3 |
| dry_harbor | 1,594 | 846 | 1.9 |
| becoming_us | 1,008 | 597 | 1.7 |
| moon_wake: mostly watercolour | 1,076 | 682 | 1.6 |
| prism_hymnal_three: fills | 7,444 | 6,952 | 1.1 |

Four light pages went from between 30 and 89 ms to between 13 and 28. Exports gain as
much: at scale 1 The End went from 13.9 s to 2.8, and at scale 2, where it used to
crash the browser's GPU, it takes 11 or 12.

Scripts gain a little less from the quicker functions than they do natively. Timed in
Node, whose engine is Chrome's, struck_names went from 8.0 s to 3.6, black_halls from
8.0 to 4.0, moonwater from 3.8 to 2.1 and the showcase from 4.9 to 4.5.

The fast form will meet two limits there:

- **Eight storage buffers in a shader.** The prototype's uses seven, and all eight
  in tiles with a gradient, so there's no room for another.
- **One CPU thread.** Runs and tile lists took 158 ms that way for dry_harbor, 29
  for door and 3 for copper_letter_1. If that's too slow, the GPU can do both
  steps, as [Vello](https://github.com/linebender/vello) does.

## Keeping pages the same

There are two ways to draw, and they share everything but the shader:

- **Exact** (built)**:** Darkly's own dabs and shader code, in tiles of 16 by 16 render
  pixels. Any brush that doesn't read the page can use it, 67 of the 76 there are, and
  they come out the same but for the odd pixel, by 1 of 255.
- **Fast:** runs, and nine samples to a thread. It looks the same but isn't
  identical. Over 35 pages, 0.01% to 0.76% of inked pixels are off by more than 16 of
  255, along the edges of strokes. Inside strokes, gradients included, no pixel is
  off by more than 12. In the worst patches of five pages with gradients and the
  test page, at six times size, I couldn't tell the two apart.

Exact is the default now. Once fast is built, either could be: fast for speed, or
exact to keep gradients the same to the pixel.

`tests/svg_renders` only compares SVGs, so no test noticed a change in what Darkly
draws. `tests/tiles.rs` now draws pages both ways and compares them, pixel by
pixel: every brush, every kind of gradient, brushes that read the page, fills,
and the smoke fixture. The fast form should go in it too, with its own limits.

## Order of work

Each step is useful by itself. Until step 5, Darkly draws whatever isn't covered.

0. **Quick fixes** (done)**:** the script search, entries side by side, quicker
   functions, and the crash and warning below.
1. **The tile renderer, exact** (done, and the default)**:** every brush that doesn't
   read the page, and gradients from the start. This frees The End from its 364 passes.
2. **Fills.**
3. **The fast form** for the three main pens, gradients included, with pages prepared
   side by side.
4. **Fast forms** for the quill, and soft brushes once per output pixel.
5. **Watercolour and Liquify,** with their gradients. After this Darkly no longer
   draws pages.
6. **The browser** (the exact way is done)**:** the fast forms, once they're built.
7. **Kept canvases and tiles,** and a `journalbuild` that stays running.

The renderer lives in `src/journal/tiles/`. The Darkly fork needn't change: it
already gives out each brush's compiled shader and textures, and the rules for size
and spacing. The shader code copied from Darkly keeps its AGPL licence.

## What could go wrong

- **The last stretch may need a bigger GPU.** Most of the time left is the GPU
  stepping through dabs. Four ideas for speeding that up didn't help: nearest dabs
  first, a formula for the solid middle of a stroke, letting each pixel move on by
  itself, and a cheaper outline. More GPU cores should help, since this work
  spreads over them, but I only had this Mac to test on.
- **Watercolour's sampling cost is unknown,** and moon_wake's 159 rounds could stay
  slow.
- **Deep stacks of gradient strokes.** A group's pixels can't stop early, so a page
  with many layers of them gains less.
- **Heat.** This Mac has no fan. After a minute of steady drawing its pages took
  nearly twice as long. A run over the library draws for a second or two, so it
  shouldn't show.
- **Some brushes would exist twice.** A fast form repeats Darkly's maths, so a
  change to one of those tips in the fork has to be made in both. `tests/tiles.rs`
  would catch a miss.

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

The pens' times here are one page at a time, each step after the last, so they're
slower than the overlapped times above. "Off" is the share of inked pixels more
than 16 of 255 from Darkly's. Pages with gradients have them on. Watercolour
and Liquify times include about 75 ms for an empty canvas.

| Page | Script, s | Drawing, s | Main pens: Darkly, ms | New, ms | Times faster | Off | Other brushes, GPU: Darkly, ms | Tiles, ms | Watercolour and Liquify, ms |
|---|---|---|---|---|---|---|---|---|---|
| the_end | 2.2 | 8.34 | 7,994 | 52 | 153 | 0.44% |  |  |  |
| undertide | 7.1 | 4.43 | 4,198 | 71 | 59 | 0.22% | 77 | 11 | 198 |
| welcome_home | 1.0 | 4.38 | 4,529 | 72 | 63 | 0.76% |  |  |  |
| dry_harbor | 0.4 | 4.06 | 3,966 | 80 | 50 | 0.01% |  |  | 89 |
| black_halls_second_draft | 4.4 | 3.50 | 1,454 | 68 | 21 | 0.61% | 2,034 | 15 | 203 |
| black_halls_third_draft | 9.8 | 3.49 | 1,468 | 70 | 21 | 0.61% | 1,988 | 26 | 199 |
| moon_wake | 2.4 | 3.45 | 122 | 7 | 18 | 0.12% | 1,200 | 103 | 2,230 |
| becoming_us | 0.6 | 3.44 | 1,578 | 46 | 34 | 0.29% |  |  | 705 |
| door | 3.5 | 2.94 | 1,229 | 31 | 40 | 0.25% | 1,695 | 23 | 144 |
| moonwater | 3.4 | 2.72 | 1,750 | 48 | 37 | 0.23% | 930 | 18 | 164 |
| belfry | 0.4 | 2.45 | 758 | 15 | 50 | 0.21% | 1,589 | 20 | 120 |
| prism_hymnal | 0.7 | 2.37 |  |  |  |  | 93 | 12 |  |
| verdant | 0.1 | 2.35 | 691 | 14 | 51 | 0.22% | 1,536 | 20 | 125 |
| vigil | 0.5 | 2.33 | 683 | 13 | 51 | 0.16% | 1,528 | 19 | 155 |
| mere | 1.4 | 2.28 | 1,444 | 31 | 47 | 0.15% | 796 | 19 | 157 |
| almanac | 0.7 | 2.16 | 668 | 15 | 45 | 0.17% | 1,357 | 19 | 129 |
| apothecary | 0.4 | 2.05 | 688 | 16 | 44 | 0.57% | 1,249 | 18 | 139 |
| psalter | 1.7 | 2.05 | 1,151 | 30 | 39 | 0.25% | 776 | 19 | 157 |
| struck_names | 5.8 | 2.03 | 989 | 43 | 23 | 0.48% |  |  | 457 |
| black_halls_first_draft | 13.3 | 1.92 | 691 | 31 | 22 | 0.67% | 1,104 | 23 | 171 |
| warden | 0.3 | 1.90 | 649 | 15 | 43 | 0.17% | 1,134 | 16 | 128 |
| black_glass | 2.9 | 1.84 | 1,656 | 42 | 39 | 0.19% | 78 | 13 | 166 |
| showcase (10 pages) | 2.8 | 1.60 |  |  |  |  |  |  |  |
| black_halls | 6.4 | 1.40 | 520 | 32 | 16 | 0.40% | 835 | 112 | 180 |
| prism_hymnal_two | 0.5 | 0.99 |  |  |  |  |  |  |  |
| night_almanac | 0.7 | 0.91 | 751 | 45 | 17 | 0.38% | 75 | 4 | 166 |
| first_codex | 0.0 | 0.68 | 622 | 27 | 23 | 0.27% |  |  |  |
| missing_pages | 2.8 | 0.61 | 572 | 46 | 12 | 0.37% |  |  |  |
| matter_of_pyrius | 0.0 | 0.52 |  |  |  |  |  |  |  |
| response_1 | 0.0 | 0.45 |  |  |  |  |  |  | 115 |
| entry_18 | 0.0 | 0.37 | 377 | 28 | 13 | 0.72% |  |  |  |
| every_way | 2.1 | 0.32 | 228 | 22 | 11 | 0.18% | 36 | 8 | 158 |
| mikey_proofs | 0.1 | 0.16 | 88 | 6 | 14 | 0.62% | 32 | 4 |  |
| letter_1 | 0.0 | 0.15 | 123 | 10 | 12 | 0.06% |  |  |  |
| entry_17 | 0.0 | 0.15 | 129 | 12 | 11 | 0.56% |  |  |  |
| loche_rules | 0.0 | 0.15 | 120 | 10 | 13 | 0.43% |  |  |  |
| copper_letter_1 | 0.1 | 0.13 | 114 | 6 | 19 | 0.15% |  |  |  |
| black_priests | 0.0 | 0.09 | 68 | 11 | 6 | 0.27% |  |  |  |
| raven_constellations | 0.0 | 0.08 | 73 | 4 | 19 | 0.07% |  |  |  |
| lang_font | 0.0 | 0.07 | 54 | 5 | 11 | 0.12% |  |  |  |

The prototype couldn't run the pens end to end on the rows left blank:

- matter_of_pyrius and response_1 don't come to exactly three render pixels per
  output pixel, which the prototype assumes. The real renderer can't assume that.
  An earlier version drew matter_of_pyrius 14 times faster.
- The two prism_hymnal pages are mostly fills, and the showcase wasn't tried.

## Appendix: how this was measured

- Today's times are Darkly as the project runs it, with its engine already warm.
- The prototype's times run from the canvas's strokes to PNG bytes. The 79 times
  is 105 pages in a row, going round the 35, compared with Darkly drawing the same
  strokes, with the Mac cool. A run of 70 just before came to 76. An earlier version
  dropped to between 38 and 60 times when the Mac was hot or busy.
- Each heavy page's figure is 40 copies of it in a row.
- Ten of the 40 pages have gradients: along strokes, down them, and spreading from a
  point. None has one straight across the page, so test pages
  draw all four kinds: in the main pens both ways, and in Fraktur, Mezzotint,
  Cinder, Iron Gall Quill, Airbrush and Scorch the exact way.
- Script times are for the entry's whole script, not only its first page.
- The prototype was throwaway code, and isn't in the repository.
