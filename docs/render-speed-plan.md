# Rendering 1,000 times faster: the plan

[render-architecture.md](render-architecture.md) made drawing 20 times faster. This is
what could come next: what's slow now, which big lifts I found, what each would gain,
and the order to build them in. Times are from an M2 MacBook Air at full size on
parchment. Those marked ≈ are estimates; the rest were measured, or worked out from
things that were ([How this was measured](#how-this-was-measured)).

**Built so far:** [page damage on the GPU](#3-page-damage-on-the-gpu-built). It took a
full run from 173 s to 108. The other figures here are from before it.

## In short

- **1,000 times faster is within reach, but only by not redoing work.** Rendering every
  page of every journal takes 174 s. After an edit to one entry it could take 0.08 s,
  2,200 times less. That's the median: 72% of the edits I tried come out over 1,000
  times faster, and the slow ones bring the average down to 530.
- **The page you're editing gets about 14 times faster,** from 1.1 s to 0.07. The four
  slowest entries go from 25 s to 1.6.
- **A page drawn for the first time gets about 2 times faster.** I found nothing that
  makes the drawing itself hundreds of times faster. It's no longer the slow part.
- **Scripts are the slow part:** 54% of all the work, and nearly all of it repeats what
  the last run did. Remembering what each function call made is the biggest lift here.
- **Page damage was next,** at 18%, all of it on the CPU. On the GPU it's 11 times
  faster.

## What it comes to

| | Now | With all of this | Times faster |
|---|---|---|---|
| Every page of every journal, after an edit to one entry | 174 s | 0.08 s, or 0.33 s on average | 2,200, or 530 on average |
| A page asked for again, with nothing changed | 1.1 s, the slowest 26 s | ≈0.005 s | ≈200 to 5,000 |
| The page you're editing, in 52 of the 56 entries | 1.1 s | 0.07 s | 14 |
| The page you're editing, in the four slowest | 25 s | 1.6 s | 18 |
| Everything, for the first time | 174 s | ≈90 s | ≈2 |

These are medians where they don't say otherwise. Edits vary a lot: one in ten gains
less than 4 times, because what it changes is itself the slow part.

## Where the time goes

All 56 entries, 490 pages, come to 266 s of work. Some of it overlaps, so a full run
takes 174 s by the clock.

| | Seconds | Share |
|---|---|---|
| Running scripts | 144.1 | 54% |
| Page damage, on 101 pages | 46.9 | 18% |
| Strokes on the GPU | 33.0 | 12% |
| Placing dabs | 8.2 | 3% |
| Filtering down to size | 7.3 | 3% |
| Saving PNGs | 7.2 | 3% |
| Compiling shaders | 7.1 | 3% |
| Reading back, parchment, uploads, scheduling and the rest | 12.0 | 5% |

- **Four scripts take 65% of the script time,** 22 to 24 s each: the last two drafts of
  `moons_own_mouth` and both of `venom_physic`. The median script takes 0.65 s.
- **A damaged page spends 465 ms on its damage.** Drawing a page takes about 120 ms
  without it.
- **`--page 0` still runs the whole script.** So does each change in the web editor, and
  its Darkly preview runs it a second time.

In this project's Claude sessions since 25 December, `journalbuild` ran 180 times, for
28 minutes. Half the runs took over 2.3 s, one in ten over 20 s, and the longest 121 s.
A typical run draws two pages, and a third of them asked for the same page as the run
before. Compiling and tests now cost more waiting than that: 1.2 hours of compiling
and 0.6 of tests over the same days. This plan doesn't change those.

## The lifts

### 1. Remember what each script call made

When a script calls one of its functions with the same arguments as last time, the
answer is already known. Keep it, and an edit only runs the calls it changes.

**What it gains.** I changed one number at a time in every entry, 214 times in all, and
added up only the calls whose answer could have changed:

| | Script now | Left to run, median |
|---|---|---|
| 52 entries | 0.55 s median, 4.1 s at most | 8 ms |
| The four slowest | 22 to 24 s | 1.5 s |

- With nothing changed, a few milliseconds are left: 1.4 of 1,907 in one entry.
- Looking calls up costs 0.35% of a script's time, over 19 entries.
- What calls over 1 ms add to canvases comes to 3 MB an entry, 16 at most. Shapes they
  return weren't counted.
- Wrapping every function this way left every stroke the same in the 54 entries I
  checked.

**How it works.** Scripts already go through `prep::compile`, which rewrites them, so
each function can be wrapped there with no change to rhai. A call is known by:

- its code, and the code and constants of everything it calls,
- its arguments, by what's in them,
- the random generator's state,
- the canvases and paths it's given, as they stand,
- the files it reads, and the visual editor's edits to canvases it commits.

What's kept is what it returned, what it changed, the generator's state after, and
anything it printed.

**What it needs.**

- Each canvas and path holds a hash of its contents, worked out once and dropped when
  it changes. Otherwise big canvases get hashed again at every call.
- Canvases share their strokes until one of them changes. A kept answer can then be
  handed out without copying, and nothing done to it later can spoil it.
- A function that returns the canvas it was given must return that same canvas, not a
  copy.
- Quick calls count too. Keeping only those over 1 ms left four times as much to run,
  so the limit should be nearer 0.1 ms.
- Answers stay in memory, in a process that keeps running (lift 2). The web editor's
  workers already keep running, so they can do the same.

**What could go wrong.** If a call depends on something its key leaves out, the page
comes out stale. A function that touches anything unaccounted for isn't kept, and a
test runs every entry both ways and compares every stroke.

### 2. Keep finished pages, and keep `journalbuild` running

- **An entry is known by its file and every file it read.** If none has changed, its
  script doesn't run.
- **A page is known by its strokes, their seeds, its damage and the options.** If it's
  the same, it isn't drawn or saved again.
- **`journalbuild` hands its work to a process that stays open.** That saves 0.11 s of
  starting up, and 0.2 to 0.5 s of compiling shaders. It starts by itself, quits after
  a while with nothing to do, and restarts when `journalbuild` is rebuilt.

By itself this takes a full run after an edit from 174 s to about 1 s, or 2.6 on
average. What's left is mostly the edited entry's script, which still runs in full, so
it does little for the page you're editing. That's what lift 1 is for.

Finished ink is kept apart from finished pages. A change to how damage works then only
redoes the damage.

### 3. Page damage on the GPU (built)

Every effect is worked on the GPU now, and so is the paper under it.
[How it works](render-architecture.md#page-damage), effect by effect.

| | Before | Now |
|---|---|---|
| Damage, over every page of every journal | 46.9 s | 4.1 s |
| Each of the 101 damaged pages | 465 ms | 41 ms |
| Every page of every journal, all told | 173 s | 108 s |
| A page with seven effects, drawn by the web editor in Chromium | 4.2 s | 0.09 s |

A full run gains more than the damage itself took. Damage kept every core busy while
the next entries' scripts ran, which is probably why.

Pages look the same. Over all 490, 39 pixels are off by more than 3 of 255, and the
furthest off is 13.

One thing is left. Much of an effect doesn't depend on the ink: where the water
reached, where the creases fall. Keep that, and changing a page's ink only applies it
again. I'd guess that saves half of the 41 ms at most, so it can wait.

### 4. Make scripts' first runs faster

Any change to the engine empties what's kept, so first runs still matter.

| | What it is | What I found |
|---|---|---|
| Gather covers | `add(x, #{ covers: shape })` cuts the shape out of every fill already there, one cover at a time. Cut each fill once, by all its covers together. | About a million cuts in the four slowest scripts: 24 to 37% of their time |
| Keep shapes ready | `contains` and `distance_to` prepare the whole shape again for every point asked about. | Tried: `tell_the_bees` 3.8 times faster, `in_the_walls` 2.9, `moons_own_mouth` 1.3 |
| Tone in native code | `toned`, `engrave` and `lay` work out shading in rhai, a point at a time. | Half of `moons_own_mouth`'s time, and at least a third of `venom_physic`'s |
| Run only the page asked for | `venom_physic`'s ten pages each start from a seed of their own, but `--page 3` runs all ten. | A tenth of the script to run for entries written that way, half for the others |
| Run pages side by side | The same entries, a page to a thread. | At most 4 times: one of those pages takes a quarter of the time |
| Fit text faster | Text in shapes tries many sizes and lines. | 40 to 70% of `struck_names`, `the_end`, `one_too_many` and `moonwater` |

Together they might take the 144 s of scripts down to ≈75. They also shrink the slow
edits that lift 1 can't help, where one big call is what changed.

### 5. Keep the tiles an edit doesn't touch

On the page it changes, a typical edit changes 4% of the strokes. The rest of the page
could stay as it was drawn. How much that saves depends on the strokes' seeds:

| Drawing the edited page, median | All of it, as now | Tiles kept, today's seeds | Tiles kept, seeds that stay put |
|---|---|---|---|
| 52 entries | 133 ms | 40 ms, 30% of tiles | 38 ms, 20% of tiles |
| The four slowest | 173 ms | 131 ms, 66% of tiles | 25 ms, 10% of tiles |

Today a stroke's seed comes from its place in the list (`stroke_seeds`), so adding one
changes all those after it. Taking it from the stroke itself fixes that, but changes
the ink of existing pages, once. Most pages gain nearly as much without it.

This only shows once lifts 1 and 3 are in.

### Looked at and left out

- **One equation for a whole run of dabs.** Overlapping dabs could be summed at once
  and not one by one. It could speed up strokes on the GPU, 12% of the work, but it's
  untested. Skipping Darkly's rounding showed on faint dabs last time, and per-stroke
  gradients have to keep working.
- **Skipping unchanged statements, not calls.** Much simpler than lift 1, but one page
  still needs over half its script, because statements share random numbers and
  canvases.
- **Faster PNGs.** About 15 ms a page. Worth it only once everything else is done.

## The order

| | Build | Size | Then |
|---|---|---|---|
| 1 | Shapes kept ready | Small | Two scripts run 3 to 4 times faster |
| 2 | Finished pages kept, `journalbuild` staying open | Medium | Unchanged pages take ≈5 ms, and a full run after an edit about 1 s |
| 3 | Script calls remembered | Large | An edit runs ≈10 ms of a typical script, not 650, and a full run after one takes about 0.1 s |
| 4 | Page damage on the GPU: **built** | Large | Damage takes 4 s over the library, not 47 |
| 5 | Covers gathered, native tone, `--page` running its page | Medium | Scripts' first runs take half as long, and the four slowest entries edit faster |
| 6 | Tiles kept | Medium | An edited page draws in ≈40 ms, not 130 |

Step 1 stands alone. Steps 3 and 6 need step 2.

`--no-cache` does everything from scratch. The tests use it, and compare both ways.

## What you'd need to decide

1. **May `journalbuild` leave a process running?** I'd say yes, quitting after half an
   hour with nothing to do. Without one, each run pays for starting up, and remembered
   calls would have to be written to disk and read back.
2. **Should seeds stay put?** Only heavy pages gain much, so I'd leave this until step 6,
   and make it a setting in `journal.json` so finished pages keep their ink.

## What could go wrong

- **Stale pages,** if a key misses something. This is the main risk, and why
  `--no-cache` and the test that compares both ways come with step 2.
- **Engine changes empty what's kept.** After one, everything runs as a first run.
  Lifts 3 and 4 are what help then.
- **Memory.** Kept calls and GPU pages add up, so both get a limit, with the oldest
  dropped first.
- **Real edits may be bigger than the ones I tried.** Those changed one number each.
  Most real edits change several, or rewrite a function.
- **Shaders may not cost what they seem to.** macOS keeps some of them between runs, so
  what staying open saves needs checking first.

## How this was measured

- **Stage times** are from timers added to a scratch copy, over every page of every
  entry.
- **The full run** is `journalbuild JOURNAL --parchment` on each journal in turn.
- **Edits.** Each changed one number in an entry, or in a file of the journal's `lib`
  it imports. A trace of every call, with what it was given, showed which could have
  been skipped. The figures after an edit add up what's left to run and draw. Nothing
  was really skipped, and they count neither storing answers nor handing them back.
  They take a call to only add to the canvases it's given, all damage to gain as much
  as water did, and 5 ms for everything else. Files shared between entries were counted
  in one entry only.
- **The four slowest entries** had 12 of the 214 edits, so their figures are rough.
- **Tiles** are 64 pixels square, counted from the boxes of the strokes that changed.
- **Damage on the GPU** was timed round each page's damage, reading back included, in a
  run of every entry. The browser's page was drawn by its build of 24 December and by
  one with this in. The full runs before and after went one straight after the other.
