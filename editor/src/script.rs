//! Input played to the editor once the page is first drawn, to check it
//! with no one at it: `JOURNALEDIT_INPUT`, steps split by `;`:
//!
//! - `down X Y`, `drag X Y`, `up X Y`: the pointer pressed, moved held
//!   down, and let go, at X, Y in page units; `hover X Y`, moved with
//!   nothing held. Each can end with any of `shift`, `alt`, `cmd`, and a
//!   press with `double`, for a double click.
//! - `action NAME`: the action named, as a key would (`Duplicate`,
//!   `Undo`), on what has the focus.
//! - `wait MS`: a pause, for runs to come back.
//! - `tab pages`, `tab layers`, `tab content`, `tab styles`, `tab glyphs`,
//!   `tab illustrations`: what the left panel shows.
//! - `content new`, `content open NAME`, `content type TEXT`, `content
//!   rename NAME`: the Content tab's new item, an item opened, TEXT typed
//!   over the open item's, the open item renamed.
//! - `link NAME`: the selected frame's text made item NAME's (`own` for
//!   its own).
//! - `style open NAME`, `style new`, `style duplicate`, `style rename
//!   NAME`, `style delete` (or use the library's), `style span NAME` (a
//!   span added), `style preview block|typeset`, `style close`, `style
//!   inspector` (the inspector's tab), `style scroll Y` (the editor
//!   scrolled Y points down): the Styles
//!   tab's and the style editor's buttons. `style set WHERE VALUE`: the
//!   open style's setting WHERE (`brush_size`, `underline.count`,
//!   `strike.kind`, `underline.style.color`, `spans.em.color`) set to
//!   VALUE, JSON, or taken off for `-`.
//! - `tool NAME`: the toolbar's tool NAME (`select`, `direct`, `pen`,
//!   `text`, `region`, `glyph`, `illustration`) clicked.
//! - `field NAME VALUE`: VALUE typed into the inspector's field NAME
//!   (`X`, `W`, `Turn`, or a text frame's `body`, `size`, `ink`, `margin`,
//!   `min_width`, `style`), and Enter pressed. VALUE is the rest of the
//!   step, spaces and all.
//! - `glyphs WHAT VALUE`: the Glyphs tab and the glyph editor (`open
//!   NAME`, `glyph KEY`, `tool NAME`, `down`/`drag`/`up X Y` in glyph
//!   units, `add`, `convert`, `split`, `delete`, ...: see `script_glyphs`).
//! - `glyph WHAT VALUE`: the glyph tool's picker (`set NAME`, `pick KEY
//!   [VARIANT]`, `type CHAR`), and the selected glyph's fields
//!   (`object-set NAME`, `key K`, `size N`, `variant N`, `revert`, `edit`).
//! - `art WHAT VALUE`: the illustration palette (`pick NAME`) and the
//!   selected illustration's form: `option NAME VALUE`, `switch NAME
//!   on|off`, `input NAME SOURCE` (`example`, `own`, `nothing`, `text`,
//!   or a name), `text NAME TEXT`, `example on|off`, `canvas N`. In a
//!   list or map option, NAME is the option and then list places (from
//!   0) and settings' names, `/` between (`bands/1/ticks/0`). `item
//!   OPTION open|close|up|down|copy|remove N` (N from 1, as the inspector
//!   numbers items) and `item OPTION add [number|two numbers|text]` are a
//!   list's buttons; `setting OPTION[/PATH] add|remove NAME` gives a map
//!   a setting by name or takes one out; `reset OPTION` sets an option
//!   back to the illustration's own.
//! - `key COMBO`: COMBO pressed (`g`, `shift-a`, `cmd-z`), as the
//!   window gets a key: through the key bindings, then what has the focus.
//! - `mouse down|move|up X Y`: the mouse pressed, moved (held down if it
//!   was pressed) or let go at X, Y in window points, or `mouse down page X
//!   Y` in page units, as the window gets it: hit-tested, so drags and
//!   drops between panels work as they do by hand. It can end with any of
//!   `shift`, `alt`, `cmd`.
//!
//! The snapshot (`--snapshot`) waits for it to finish.

use std::time::Duration;

use gpui_kit::*;

use crate::app::Editor;
use crate::geometry::P;
use crate::objects::{LeftTab, Tool, FIELD_NAMES};

/// The text frame fields a script can type into.
const TEXT_FIELD_NAMES: [&str; 7] = ["body", "size", "ink", "margin", "min_width", "style", "flow"];
use crate::page_view::Pointer;
use crate::select::Keys;

#[derive(Clone, Debug, PartialEq)]
pub enum Step {
    Down(P, Keys, usize),
    Drag(P, Keys),
    Up(P, Keys),
    Hover(P, Keys),
    Action(String),
    Wait(u64),
    Tab(LeftTab),
    Tool(Tool),
    Content(String, String),
    Link(String),
    Style(String, String),
    Field(usize, String),
    TextField(String, String),
    /// `glyphs WHAT VALUE`: the glyph editor's buttons, fields and canvas.
    Glyphs(String, String),
    /// `glyph WHAT VALUE`: the glyph tool's picker, and a placed glyph's
    /// fields.
    Glyph(String, String),
    /// `art WHAT VALUE`: the illustration palette, and a placed
    /// illustration's form.
    Art(String, String),
    /// `key COMBO`: a key pressed, as the window gets it.
    Key(Keystroke),
    /// `mouse down|move|up ...`: the mouse, as the window gets it.
    Mouse(Press, MouseAt, Keys),
}

/// What a `mouse` step does.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Press {
    Down,
    Move,
    Up,
}

/// Where a `mouse` step is.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum MouseAt {
    /// Window points.
    Window(P),
    /// Page units.
    Page(P),
}

/// The steps of `text`.
pub fn parse(text: &str) -> Result<Vec<Step>, String> {
    let mut steps = Vec::new();
    for part in text.split(';').map(str::trim).filter(|p| !p.is_empty()) {
        let words: Vec<&str> = part.split_whitespace().collect();
        let mut clicks = 1;
        let mut at = || -> Result<(P, Keys), String> {
            let number = |i: usize| words.get(i).and_then(|w| w.parse::<f32>().ok()).ok_or_else(|| format!("'{}' needs X and Y", part));
            let mut keys = Keys::default();
            for word in &words[3.min(words.len())..] {
                match *word {
                    "shift" => keys.shift = true,
                    "alt" => keys.alt = true,
                    "cmd" => keys.cmd = true,
                    "double" if words[0] == "down" => clicks = 2,
                    other => return Err(format!("'{}': no key '{}'", part, other)),
                }
            }
            Ok(([number(1)?, number(2)?], keys))
        };
        steps.push(match words[0] {
            "down" => {
                let (q, k) = at()?;
                Step::Down(q, k, clicks)
            }
            "drag" => at().map(|(q, k)| Step::Drag(q, k))?,
            "up" => at().map(|(q, k)| Step::Up(q, k))?,
            "hover" => at().map(|(q, k)| Step::Hover(q, k))?,
            "action" => Step::Action(words.get(1).ok_or_else(|| format!("'{}' needs an action's name", part))?.to_string()),
            "key" => {
                let combo = words.get(1).ok_or_else(|| format!("'{}' needs a key", part))?;
                // Keystroke::parse keeps its source; a script is parsed once.
                let combo: &'static str = Box::leak(combo.to_string().into_boxed_str());
                Step::Key(Keystroke::parse(combo).map_err(|err| format!("'{}': {}", part, err))?)
            }
            "mouse" => {
                let press = match words.get(1).copied() {
                    Some("down") => Press::Down,
                    Some("move") => Press::Move,
                    Some("up") => Press::Up,
                    _ => return Err(format!("'{}': mouse down, move or up", part)),
                };
                let page = words.get(2) == Some(&"page");
                let first = if page { 3 } else { 2 };
                let number = |i: usize| words.get(i).and_then(|w| w.parse::<f32>().ok()).ok_or_else(|| format!("'{}' needs X and Y", part));
                let q = [number(first)?, number(first + 1)?];
                let mut keys = Keys::default();
                for word in &words[(first + 2).min(words.len())..] {
                    match *word {
                        "shift" => keys.shift = true,
                        "alt" => keys.alt = true,
                        "cmd" => keys.cmd = true,
                        other => return Err(format!("'{}': no key '{}'", part, other)),
                    }
                }
                Step::Mouse(press, if page { MouseAt::Page(q) } else { MouseAt::Window(q) }, keys)
            }
            "content" => {
                let what = words.get(1).copied().unwrap_or("");
                if !["new", "open", "type", "rename"].contains(&what) {
                    return Err(format!("'{}': content new, open, type or rename", part));
                }
                Step::Content(what.to_string(), part["content".len()..].trim_start()[what.len()..].trim().to_string())
            }
            "link" => Step::Link(part["link".len()..].trim().to_string()),
            "glyphs" => {
                let what = words.get(1).copied().ok_or_else(|| format!("'{}' needs what to do", part))?;
                Step::Glyphs(what.to_string(), part["glyphs".len()..].trim_start()[what.len()..].trim().to_string())
            }
            "glyph" => {
                let what = words.get(1).copied().ok_or_else(|| format!("'{}' needs what to do", part))?;
                Step::Glyph(what.to_string(), part["glyph".len()..].trim_start()[what.len()..].trim().to_string())
            }
            "art" => {
                let what = words.get(1).copied().ok_or_else(|| format!("'{}' needs what to do", part))?;
                Step::Art(what.to_string(), part["art".len()..].trim_start()[what.len()..].trim().to_string())
            }
            "style" => {
                let what = words.get(1).copied().unwrap_or("");
                if !["open", "new", "duplicate", "rename", "delete", "span", "preview", "close", "inspector", "set", "scroll"].contains(&what) {
                    return Err(format!("'{}': style open, new, duplicate, rename, delete, span, preview, close, scroll or set", part));
                }
                Step::Style(what.to_string(), part["style".len()..].trim_start()[what.len()..].trim().to_string())
            }
            "tool" => {
                let name = words.get(1).copied().unwrap_or("");
                Step::Tool(Tool::ALL.iter().find(|(_, n, _)| n.eq_ignore_ascii_case(name)).map(|(t, ..)| *t).ok_or_else(|| format!("'{}': no tool '{}'", part, name))?)
            }
            "tab" => Step::Tab(match words.get(1).copied() {
                Some("pages") => LeftTab::Pages,
                Some("layers") => LeftTab::Layers,
                Some("content") => LeftTab::Content,
                Some("styles") => LeftTab::Styles,
                Some("glyphs") => LeftTab::Glyphs,
                Some("illustrations") => LeftTab::Illustrations,
                _ => return Err(format!("'{}': tab pages, layers, content, styles, glyphs or illustrations", part)),
            }),
            "field" => {
                let name = words.get(1).copied().unwrap_or("");
                let value = part["field".len()..].trim_start()[name.len()..].trim().to_string();
                if let Some(field) = FIELD_NAMES.iter().position(|f| f.eq_ignore_ascii_case(name)) {
                    if value.is_empty() {
                        return Err(format!("'{}' needs a value", part));
                    }
                    Step::Field(field, value)
                } else if TEXT_FIELD_NAMES.contains(&name) {
                    Step::TextField(name.to_string(), value)
                } else {
                    return Err(format!("'{}': no field '{}' ({}, {})", part, name, FIELD_NAMES.join(", "), TEXT_FIELD_NAMES.join(", ")));
                }
            }
            "wait" => Step::Wait(words.get(1).and_then(|w| w.parse().ok()).ok_or_else(|| format!("'{}' needs a number of milliseconds", part))?),
            other => return Err(format!("no step '{}' (down, drag, up, hover, action, key, mouse, wait, tab, tool, field, content, link, style, glyphs, glyph, art)", other)),
        });
    }
    Ok(steps)
}

/// The steps still to play, and whether they've started.
pub struct Script {
    pub steps: Vec<Step>,
    pub started: bool,
}

impl Editor {
    /// Play the script, once the page is drawn.
    pub(crate) fn play_script(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(script) = &mut self.script else { return };
        if script.started || self.view.whole.is_none() {
            return;
        }
        script.started = true;
        let steps = script.steps.clone();
        cx.spawn_in(window, async move |this, cx| {
            let mut held = false;
            for step in steps {
                match &step {
                    Step::Wait(ms) => {
                        cx.background_executor().timer(Duration::from_millis(*ms)).await;
                        continue;
                    }
                    // What the window gets goes to it outside the editor's
                    // update, as the platform's does: its handlers update
                    // the editor themselves.
                    Step::Key(keystroke) => {
                        let keystroke = keystroke.clone();
                        let _ = cx.update(|window, cx| window.dispatch_keystroke(keystroke, cx));
                    }
                    Step::Mouse(press, at, keys) => {
                        let position = match at {
                            MouseAt::Window(q) => Some(point(px(q[0]), px(q[1]))),
                            MouseAt::Page(q) => this.read_with(cx, |editor, _| editor.view.to_window(*q)).ok(),
                        };
                        let Some(position) = position else { continue };
                        let modifiers = Modifiers { shift: keys.shift, alt: keys.alt, platform: keys.cmd, ..Default::default() };
                        let event = match press {
                            Press::Down => {
                                held = true;
                                PlatformInput::MouseDown(MouseDownEvent { button: MouseButton::Left, position, modifiers, click_count: 1, first_mouse: false })
                            }
                            Press::Move => PlatformInput::MouseMove(MouseMoveEvent { position, pressed_button: held.then_some(MouseButton::Left), modifiers }),
                            Press::Up => {
                                held = false;
                                PlatformInput::MouseUp(MouseUpEvent { button: MouseButton::Left, position, modifiers, click_count: 1 })
                            }
                        };
                        let _ = cx.update(|window, cx| window.dispatch_event(event, cx));
                    }
                    _ => {
                        let _ = this.update_in(cx, |editor, window, cx| editor.play(&step, window, cx));
                    }
                }
                cx.background_executor().timer(Duration::from_millis(20)).await;
            }
            let _ = this.update(cx, |editor, cx| {
                editor.script = None;
                if let Some(snapshot) = &mut editor.snapshot {
                    snapshot.frames_left = Some(3);
                }
                cx.notify();
            });
        })
        .detach();
    }

    fn play(&mut self, step: &Step, window: &mut Window, cx: &mut Context<Editor>) {
        let in_view = |q: P| [self.view.pan[0] + q[0] * self.view.zoom, self.view.pan[1] + q[1] * self.view.zoom];
        let pointer = match step {
            Step::Down(q, keys, clicks) => Pointer::Down { at: in_view(*q), keys: *keys, clicks: *clicks },
            Step::Drag(q, keys) => Pointer::Move { at: in_view(*q), keys: *keys, pressed: true },
            Step::Hover(q, keys) => Pointer::Move { at: in_view(*q), keys: *keys, pressed: false },
            Step::Up(q, keys) => Pointer::Up { at: in_view(*q), keys: *keys },
            Step::Action(name) => {
                match cx.build_action(&format!("journaledit::{}", name), None) {
                    Ok(action) => window.dispatch_action(action, cx),
                    Err(err) => eprintln!("journaledit: no action {}: {:?}", name, err),
                }
                return;
            }
            Step::Tab(tab) => {
                self.left_tab = *tab;
                cx.notify();
                return;
            }
            Step::Tool(tool) => {
                self.use_tool(*tool, cx);
                return;
            }
            Step::Content(what, value) => {
                match what.as_str() {
                    "new" => self.new_content(window, cx),
                    "open" => match self.content.items.iter().find(|i| i.name == *value).map(|i| i.ext) {
                        Some(ext) => self.open_content(value, ext, window, cx),
                        None => eprintln!("journaledit: no content {}", value),
                    },
                    "type" => {
                        let text = value.replace("\\n", "\n");
                        self.content.body.update(cx, |state, cx| state.set_value(text.clone(), window, cx));
                        self.content_typed(text, cx);
                    }
                    _ => {
                        if let Some((_, state, _)) = &self.content.rename {
                            let value = value.clone();
                            state.update(cx, |state, cx| state.set_value(value, window, cx));
                            self.finish_content_rename(window, cx);
                        } else if let Some((old, _)) = self.content.open.clone() {
                            self.rename_content(&old, value, window, cx);
                        }
                    }
                }
                return;
            }
            Step::Link(name) => {
                let choice = if name == "own" { crate::content::OWN_TEXT.to_string() } else { name.clone() };
                self.link_text(&choice, window, cx);
                return;
            }
            Step::Style(what, value) => {
                if let Err(err) = self.script_style(what, value, window, cx) {
                    eprintln!("journaledit: style {}: {}", what, err);
                }
                return;
            }
            Step::Field(field, value) => {
                let value = value.clone();
                self.fields.inputs[*field].update(cx, |state, cx| state.set_value(value, window, cx));
                self.field_entered(*field, window, cx);
                return;
            }
            Step::TextField(name, value) => {
                if let Err(err) = self.script_text_field(name, value.clone(), window, cx) {
                    eprintln!("journaledit: {}", err);
                }
                return;
            }
            Step::Glyphs(what, value) => {
                if let Err(err) = self.script_glyphs(what, value, window, cx) {
                    eprintln!("journaledit: glyphs {}: {}", what, err);
                }
                return;
            }
            Step::Art(what, value) => {
                if let Err(err) = self.script_art(what, value, window, cx) {
                    eprintln!("journaledit: art {}: {}", what, err);
                }
                return;
            }
            Step::Glyph(what, value) => {
                if let Err(err) = self.script_glyph(what, value, window, cx) {
                    eprintln!("journaledit: glyph {}: {}", what, err);
                }
                return;
            }
            Step::Wait(_) | Step::Key(_) | Step::Mouse(..) => return,
        };
        self.on_pointer(&pointer, window, cx);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    // gpui_kit's glob brings gpui's test macro; the built-in one is meant.
    use std::prelude::v1::test;

    #[test]
    fn steps_are_read() {
        let steps = parse("down 10 20; drag 30 40 shift; up 30 40; action Undo; wait 100").expect("steps");
        assert_eq!(steps[1], Step::Drag([30.0, 40.0], Keys { shift: true, ..Keys::default() }));
        assert_eq!(steps[3], Step::Action("Undo".into()));
        assert!(parse("jump 1 2").is_err());
        assert_eq!(parse("field body Two  words").expect("steps")[0], Step::TextField("body".into(), "Two  words".into()));
        assert_eq!(parse("field size").expect("steps")[0], Step::TextField("size".into(), String::new()));
        assert!(parse("field X").is_err());
    }
}
