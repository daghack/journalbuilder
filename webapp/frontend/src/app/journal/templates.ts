// What a new file of each kind starts as: something that works, to change.

import { BLANK_ENTRY, type Kind } from './journal-files';
import { DEFAULT_STYLE, styleFile } from './style-builder';

/** A new file of `kind`, called `name`, with extension `ext`. */
/** A new graph content file: two places and a way between them. */
const GRAPH_TEMPLATE = `# A place is a line of its own, its glyphs after a colon;
# a way joins two, -> one way or -- both, its text after a colon.
Paper Mazes: basic_eye
Saint's Rest

Paper Mazes -> Saint's Rest: Follow the red thread
`;

/** A new brush, called `name`: Darkly's Ink Pen, a crisp round nib whose marks grow with pressure. */
export function brushTemplate(name: string): string {
  const quoted = /^[A-Za-z][A-Za-z0-9_]*$/.test(name) && !/^(true|false|yes|no|on|off|null)$/i.test(name) ? name : `'${name}'`;
  return `name: ${quoted}
description: A crisp round nib whose marks grow heavier and wider with pressure.
nodes:
  brush_settings:
    type: brush_settings
  circle:
    type: circle
    inputs:
      softness: 0.1
  paint:
    type: paint
  paint_color:
    type: paint_color
  pen_input:
    type: pen_input
  stamp:
    type: stamp
connections:
- circle.mask -> stamp.tip
- paint_color.color -> stamp.color
- pen_input.position -> paint.position
- pen_input.pressure -> paint.build_flow
- pen_input.pressure -> paint.size
- stamp.dab -> paint.rgba
exposed_ports:
  brush_settings.size: {}
  circle.softness: {}
  paint.build_flow: {}
  paint.opacity: {}
`;
}

export function template(kind: Kind, name: string, ext: string): string {
  switch (kind) {
    case 'brushes':
      return brushTemplate(name);
    case 'entries':
      return BLANK_ENTRY;
    case 'chains':
      return `// ${name}: what the chain locks, and how.

fn chain(o) {
\t#{
\t\tlocks: #{},
\t\tconnect: [],
\t\tfixed: #{},
\t}
}
`;
    case 'locks':
      return `// ${name}: every symbol moved \`shift\` places along the base, wrapping
// around.

fn options() {
\t#{ base: integer(27), shift: integer(1) }
}

fn inputs(o) {
\t#{ plain_text: symbol_type(o.base) }
}

fn outputs(o) {
\t#{ cipher_text: symbol_type(o.base) }
}

fn lock(o, i) {
\t#{ cipher_text: i.plain_text.map(|s| ((s + o.shift) % o.base + o.base) % o.base) }
}

fn unlock(o, out) {
\t#{ plain_text: out.cipher_text.map(|s| ((s - o.shift) % o.base + o.base) % o.base) }
}

fn examples() {
\t[
\t\t#{ options: #{ base: 27, shift: 1 }, inputs: #{ plain_text: symbols(27, "HAL") }, outputs: #{ cipher_text: symbols(27, "IBM") } },
\t]
}
`;
    case 'helpers':
      return `// ${name}: a text's symbols in reverse order.

fn options() {
\t#{ base: integer(27) }
}

fn inputs(o) {
\t#{ text: symbol_type(o.base) }
}

fn outputs(o) {
\t#{ reversed: symbol_type(o.base) }
}

fn lock(o, i) {
\tlet reversed = i.text;
\treversed.reverse();
\t#{ reversed: reversed }
}

fn unlock(o, out) {
\tlet text = out.reversed;
\ttext.reverse();
\t#{ text: text }
}

fn examples() {
\t[
\t\t#{ options: #{ base: 27 }, inputs: #{ text: symbols(27, "STOP") }, outputs: #{ reversed: symbols(27, "POTS") } },
\t]
}
`;
    case 'illustrations':
      return `// ${name}: what it draws, and how.

fn options() {
\t#{ size: 40.0 }
}

fn inputs(o) {
\t#{ text: "Base27Symbol" }
}

fn render(o, i) {
\tlet c = new_canvas();
\tc.add(write_line(\`\${i.text.len()} symbols\`, vec2(0, 0), #{ style: default_style(), type: new_type_style(glyphset("plain"), o.size) }));
\tc
}

// What the editor previews it with.
fn example() {
\t#{ text: symbols(27, "HELLO").symbols() }
}
`;
    case 'layouts':
      return `// ${name}: a heading over a column of text.
//
// Flows: "title", "body". Roles: "heading", "body".

fn options() {
\t#{ width: 1200.0, height: 1600.0, margin: 100.0 }
}

fn page_size(o) {
\t#{ width: o.width, height: o.height }
}

fn page(n, info) {
\tlet o = info.options;
\tcolumn([
\t\tif n == 0 { flow("title", #{ role: "heading", flex: #{ height: 120 } }) } else { spacer(#{ flex: #{ height: 0 } }) },
\t\tflow("body", #{ flex: #{ grow: 1 } }),
\t], #{ flex: #{ padding: o.margin, gap: 30 } })
}

// What the editor previews it with.
fn example() {
\t#{
\t\tflows: #{ title: "Lorem Ipsum", body: content("lorem") + "\\n\\n" + content("lorem") },
\t\troles: #{ heading: text_style("copper_heading"), body: text_style("plain_hand") },
\t}
}
`;
    case 'styles':
      return styleFile(DEFAULT_STYLE);
    case 'content':
      if (ext === 'json') return '{ "base": 27, "text": "" }\n';
      return ext === 'graph' ? GRAPH_TEMPLATE : '';
    case 'glyphsets':
      return '{\n\t"space_width": 0.5,\n\t"glyphs": {}\n}\n';
    case 'symbolsets':
      if (ext === 'json') {
        return '{\n\t"description": "Three signs, each named and standing for something.",\n\t"glyphset": "symbols",\n\t"style": "heavy_glyphs",\n\t"symbols": [\n\t\t{ "name": "sun", "glyph": "archangel_0", "association": "beginning, fire" },\n\t\t{ "name": "mountain", "glyphset": "the_four_divine", "glyph": "l", "association": "stability, what endures" },\n\t\t{ "name": "life", "glyph": "archangel_4", "association": "growth, the green world" }\n\t]\n}\n';
      }
      return `// ${name}: three marks, a circle, a cross and a square, a symbol each.

fn options() {
\t#{ ink: "#2b1d12" }
}

fn symbols(o) {
\t#{ glyphset: "plain", glyph: "O", count: 3, size: 40.0 }
}

// symbol is the whole number, glyph the glyph it stands for, placed.
fn draw(o, symbol, glyph) {
\tlet r = glyph.scale / 2.0;
\tlet pen = new_style(new_brush_style(o.ink, "Ink Pen", #{ brush_size: 1.6 }), new_handwriting_style());
\tlet c = new_canvas();
\tif symbol == 0 { c.add(new_circle(glyph.position, r), pen); }
\telse if symbol == 1 { c.add(new_line(glyph.position - vec2(r, r), glyph.position + vec2(r, r)), pen).add(new_line(glyph.position - vec2(r, -r), glyph.position + vec2(r, -r)), pen); }
\telse { c.add(new_rectangle(glyph.position, r * 2.0, r * 2.0), pen); }
\tc
}
`;
    case 'images':
      return '';
    case 'edits':
      return '{ "version": 1, "canvases": {} }\n';
    case 'checks':
      return `// ${name}: passes if it runs; assert() what should hold.

assert(1 + 1 == 2, "sums");
`;
    case 'lib':
      return `// ${name}: shared functions, for import "lib/${name}" as ${name};

fn twice(x) {
\tx * 2
}
`;
  }
}
