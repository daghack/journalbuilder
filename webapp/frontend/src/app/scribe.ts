// What the engine (webapp/wasm, run in the workers) gives back, and the
// messages the app and its workers send each other.

/** A page of an evaluated journal. Its SVG arrives separately. */
export interface PageView {
  index: number;
  label: string;
  /** The box of canvas units its SVG shows, `[x, y, width, height]`; null if nothing's drawn on it. */
  view: [number, number, number, number] | null;
  /** Its set size (`page.size`), if it has one: the region from the origin to there. */
  size?: [number, number] | null;
}

/** A point, `[x, y]`, in canvas units. */
export type Point = [number, number];

/** A box's corners: top left, top right, bottom right, bottom left. */
export type Corners = [Point, Point, Point, Point];

/** A canvas a script committed to the visual editor (`canvas.commit_to_editor(name)`), and where it ended up. */
export interface Committed {
  name: string;
  /** The script line of the commit. */
  line: number | null;
  /** Its box when committed, `[x, y, width, height]`; null if it was empty. */
  box: [number, number, number, number] | null;
  /** The box's corners once its edit moved, turned, scaled and skewed them (not warped). */
  local: Corners | null;
  /** Each place it's drawn: its page, and those corners there. */
  shown: { page: number; corners: Corners }[];
  /** The symbolics it holds (itself, if it's one, and those added to it), in the order they were added. */
  symbolics?: SymbolicInfo[];
}

/**
 * A symbolic a committed canvas holds: what it is to the canvas's edit
 * (`id`, the same every run however many others the script draws), its symbols and symbol set as drawn
 * (the edit applied), their base, and as the script made it; and its box's
 * corners in the canvas as the canvas's edit left it (null if it drew nothing).
 */
export interface SymbolicInfo {
  id: string;
  symbols: number[];
  symbol_set: string;
  base: number;
  script_symbols: number[];
  script_symbol_set: string;
  corners?: Corners | null;
}

export interface ScriptError {
  message: string;
  line: number | null;
  column: number | null;
}

/** What running a script made, and what it said along the way. */
export interface Evaluation {
  pages: PageView[];
  warnings: string[];
  prints: string[];
  missingGlyphs: string | null;
  error: ScriptError | null;
  millis: number;
  /** The journal's files that stand in for the library's, as paths. */
  overrides?: string[];
  /** The canvases committed to the visual editor, in order. */
  committed?: Committed[];
}

/** What the workers are sent of the journal: its files besides the entries, by path (see JournalStore). */
export type JournalPayload = Record<string, string>;

/** How Darkly renders pages, as journalbuild's flags set it. */
export interface RenderOptions {
  scale: number;
  supersample?: number;
  parchment: boolean;
  /** For PDFs and whole journals, which pages go together in one image, as `journalbuild --stitch` takes it: how many, `entry`, `journal` or `rows`; none for a page each. */
  stitch?: string;
}

/** An entry to render: its script, and its edits file's text. */
export interface EntrySource {
  name: string;
  source: string;
  edits: string | null;
}

// ---- the eval worker ----

export type EvalRequest =
  | { type: 'init'; wasmUrl: string }
  | { type: 'journal'; files: JournalPayload }
  | { type: 'evaluate'; generation: number; source: string; edits: string | null; first: number }
  | { type: 'focus'; generation: number; index: number };

export type EvalReply =
  | { type: 'ready'; apiNames: string[] }
  | { type: 'failed'; message: string }
  | { type: 'evaluated'; generation: number; evaluation: Evaluation }
  | { type: 'svg'; generation: number; index: number; svg: string | null }
  /** The renderer panicked: the worker has to be replaced. */
  | { type: 'crashed'; message: string };

// ---- the Darkly worker ----

export type DarklyRequest =
  | { type: 'init'; wasmUrl: string }
  | { type: 'journal'; files: JournalPayload }
  | { type: 'renderPages'; id: number; source: string; edits: string | null; indices: number[]; options: RenderOptions }
  | { type: 'exportPdf'; id: number; source: string; edits: string | null; title: string; options: RenderOptions }
  | { type: 'exportJournal'; id: number; entries: EntrySource[]; title: string; options: RenderOptions; asPdf: boolean };

export type DarklyReply =
  | { type: 'progress'; id: number; page: number; pages: number; fraction: number }
  /** A page rendered by renderPages: a PNG, or null if nothing's drawn on it. */
  | { type: 'page'; id: number; index: number; png: ArrayBuffer | null }
  /** A page rendered by exportJournal: a PNG, and its path in the export. */
  | { type: 'file'; id: number; path: string; png: ArrayBuffer }
  /** `file` is what an export made: a PDF, or exportJournal's PNG. */
  | { type: 'done'; id: number; file?: ArrayBuffer }
  | { type: 'error'; id: number; message: string };

// ---- the tools worker: previews, and the editors' questions ----

/** The engine functions the tools worker calls (see webapp/wasm). */
export type ToolFunction = 'previewSvg' | 'libraryFiles' | 'usedLibrary' | 'lockTypes' | 'lockPorts' | 'lockExamples' | 'chainTypes' | 'runChain' | 'readChain'
  | 'valueKinds' | 'illustrationTypes' | 'illustrationPorts' | 'illustrationPreview' | 'layoutTypes' | 'layoutPreview' | 'styleTypes' | 'convertStyle' | 'convertScript' | 'styleChoices' | 'symbolSetTypes' | 'symbolSetPreview'
  | 'brushNodeTypes' | 'brushTypes' | 'readBrush' | 'writeBrush';

/** Whose a file is: the journal's own, the library's, or both (the journal's standing in for the library's). */
export interface Whose {
  own: boolean;
  builtin: boolean;
}

/** A chain file: chains/*.rhai, lock types wired together that journals use with chain(name). */
export interface ChainType extends Whose {
  name: string;
  description?: string;
  /** Why it doesn't load, if it doesn't. */
  error?: string;
}

/** An illustration type: an illustrations/*.rhai file that draws lock values as canvases. */
export interface IllustrationType extends Whose {
  name: string;
  file?: string;
  description?: string;
  /** Its options' defaults: every option is optional, its type its default's. */
  options?: Record<string, unknown>;
  /** Its inputs, `[name, type]`, with its default options. */
  inputs?: [string, string][];
  /** Whether it has an example() to preview with. */
  example?: boolean;
  /** Why it doesn't load, if it doesn't. */
  error?: string;
}

/** A layout file, layouts/*.rhai, or a text style file, styles/*.json. */
export interface LayoutType extends Whose {
  name: string;
  description?: string;
  /** Its options' defaults. */
  options?: Record<string, unknown>;
  /** A layout: whether it has an example() to preview with. A style: the text it previews with, if its file gives one. */
  example?: boolean | string | null;
  error?: string;
}

/** A symbol set, as the editor lists it. */
export interface SymbolSetType extends Whose {
  name: string;
  description?: string;
  /** Whether a script (symbolsets/NAME.rhai) draws it. */
  scripted?: boolean;
  /** How many symbols it has, at its options' defaults. */
  base?: number;
  /** The glyph scale it draws at. */
  size?: number;
  /** Its options' defaults. */
  options?: Record<string, unknown>;
  error?: string;
}

/** What a preview draws, a page per canvas, as SVG. */
export interface RenderPreview {
  pages: { svg: string | null; view: [number, number, number, number] | null }[];
}

/** A value kind: a lock value type of plain data, and rhai that makes one. */
export interface ValueKind {
  name: string;
  example: string | null;
}

export type ToolsRequest =
  | { type: 'init'; wasmUrl: string }
  | { type: 'journal'; files: JournalPayload }
  | { type: 'call'; id: number; fn: ToolFunction; args: unknown[] };

export type ToolsReply =
  | { type: 'ready' }
  | { type: 'failed'; message: string }
  | { type: 'result'; id: number; value: unknown }
  | { type: 'error'; id: number; message: string }
  /** The renderer panicked: the worker has to be replaced. */
  | { type: 'crashed'; message: string };

/** A script's first page as SVG, for the font editor's text preview. */
export interface Preview {
  svg: string | null;
  view: [number, number, number, number] | null;
  warnings: string[];
  missingGlyphs: string | null;
  error: { message: string; line?: number | null; column?: number | null } | null;
}

/** An option a lock type declares. */
export interface LockOption {
  name: string;
  kind: 'integer' | 'number' | 'string' | 'bool' | 'array' | 'one_of';
  choices?: unknown[];
  default?: unknown;
}

/** A lock type, as the chain editor's palette lists it. */
export interface LockType extends Whose {
  name: string;
  file?: string;
  description?: string;
  composite?: boolean;
  /** A helper type, from helpers/: one that transforms data rather than locks it. */
  helper?: boolean;
  options?: LockOption[];
  /** Why it doesn't load, if it doesn't. */
  error?: string;
}

/** A lock's ports, `[name, type]`, for some options, with defaults filled in. */
export interface LockPorts {
  inputs: [string, string][];
  outputs: [string, string][];
  options: Record<string, unknown>;
  /** An illustration's inputs that draw with its own value when nothing's wired to them. */
  fallbacks?: string[];
}

/** A value from a lock run. */
export interface LockValue {
  type: string;
  text?: string;
  json: unknown;
  /** A value kind's default drawing (a StarChart's pages, a HuffmanCode's tree). */
  art?: {
    viewBox: [number, number, number, number];
    parts: { name: string; d: string }[];
    labels: { x: number; y: number; text: string }[];
    labelSize: number;
  };
}

export interface ChainRun {
  outputs: [string, LockValue][];
  trace: [string, LockValue][];
  recovered: [string, LockValue][] | null;
  roundTrip: boolean | null;
  unlockError: string | null;
  /** Each deduction lock's answers that fit what it shows, and its solution. */
  solutions: DeductionRun[];
}

/** A deduction lock in a test run: `candidates` should hold one answer. */
export interface DeductionRun {
  lock: string;
  candidates: unknown[] | null;
  solution: { steps: { rule: string; text: string }[]; hints: string[]; effort: Record<string, number> } | null;
  error: string | null;
}

/** A chain file read back: `chain` is what its chain(o) returned. */
export interface ChainFile {
  name: string;
  description: string;
  options: LockOption[];
  chain: {
    locks: Record<string, { type: string; options?: Record<string, unknown> }>;
    connect?: [string, string][];
    fixed?: Record<string, unknown>;
    /** The journal's files it draws on, each a node with one output, "id.value". */
    sources?: Record<string, { type: 'content' | 'style' | 'glyphset' | 'layout' | 'symbolset' | 'lexicon'; name: string; options?: Record<string, unknown>; base?: number }>;
    /** Illustrations attached, each input drawing a port, "lock.port". */
    illustrations?: Record<string, { type: string; options?: Record<string, unknown>; inputs?: Record<string, string> }>;
  };
  layout: Record<string, [number, number]> | null;
  /** What its example() returns, if it has one: a value for each open input, by port. */
  example: Record<string, unknown> | null;
  promotionsLost: boolean;
}

/** What a tool answers when it can't. */
export interface ToolError {
  error: string;
}

// ---- brushes: Darkly brush graphs, in Darkly's own file format ----

/** What a wire carries between brush nodes. */
export type WireType = 'Scalar' | 'Int' | 'Bool' | 'Enum' | 'String' | 'Curve' | 'Vec2' | 'Vec4';

/** An input's value as a brush file writes it. */
export type BrushValue = boolean | number | string | number[] | [number, number][];

/** One of a brush node type's ports, as Darkly registers it. */
export interface BrushPortDef {
  name: string;
  dir: 'Input' | 'Output';
  wire_type: WireType;
  /** Its default, as a brush file writes it. */
  value: BrushValue;
  min: number;
  max: number;
  step: number;
  wirable: boolean;
  exposable: boolean;
  /** Whether a new node of the type has it on the brush bar. */
  exposed: boolean;
  description: string;
  unit_type: 'Normalized' | 'Percent' | 'Degrees' | 'Raw' | 'Pixels';
  label: string;
  /** Shown only while the input named holds one of these (an enum's index, a toggle's 0 or 1). */
  visible_when: [string, number[]] | null;
  natural_range: [number, number] | null;
  enum_options?: string[];
}

/** A type of node brushes are made of. */
export interface BrushNodeType {
  type_id: string;
  category: string;
  display_name: string;
  description: string;
  ports: BrushPortDef[];
  is_terminal: boolean;
}

/** A node of a brush file. */
export interface BrushFileNode {
  type: string;
  name?: string;
  comment?: string;
  /** Inputs set otherwise than their type's defaults. */
  inputs?: Record<string, BrushValue>;
  /** Inputs' slider ranges set otherwise than their type's: [min, max]. */
  ranges?: Record<string, [number, number]>;
}

/** A brush file (Darkly's portable brush) as JSON. */
export interface BrushFile {
  name?: string;
  description?: string;
  author?: string;
  tags?: string[];
  stabilizer?: unknown;
  /** The settings new_brush_style starts a style in it with: brush_size, min_pressure, ... */
  defaults?: Record<string, number | string>;
  nodes: Record<string, BrushFileNode>;
  /** Wires, "node.port -> node.port". */
  connections?: string[];
  /** The brush bar's ports, "node.port", in order, with how each shows. */
  exposed_ports?: Record<string, { label?: string; description?: string; icon?: string; invert?: boolean }>;
}

/** A brush file, as the brush list has it: what styles call it (null if the file isn't YAML). */
export interface BrushInfo {
  file: string;
  name: string | null;
  own: boolean;
  builtin: boolean;
}
