//! What the editor places on the entry's pages, as its edits file keeps
//! them (`pages`, see scribe's layers.rs), and the one undo history every
//! change goes into. A change is saved a moment after it's made, into the
//! edits file's `pages` alone: the rest of the file (the canvases' edits
//! the web editor makes) stays as it's written, and pages are written as
//! the web editor writes them, so neither rewrites what the other wrote.

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};

use scribe::journal::rhaientries::{Edits, Layer, Object, PageLayers};

/// The entry's placed objects.
pub struct Model {
    /// The edits file.
    pub path: PathBuf,
    pub pages: BTreeMap<String, PageLayers>,
    /// The file's text as the model has it (none for no file): what's on
    /// disk, or what's to be written.
    text: Option<String>,
    /// What's on disk, as last read or written.
    disk: Option<String>,
    /// Why the file can't be edited, if it can't: it doesn't parse, so
    /// nothing's changed or saved until it's mended.
    pub broken: Option<String>,
}

/// A change to one file, as the history keeps it.
#[derive(Clone, Debug, PartialEq)]
pub struct FileChange {
    pub path: PathBuf,
    pub before: Option<String>,
    pub after: Option<String>,
}

impl Model {
    /// Entry `entry`'s objects, from its edits file at `path`.
    pub fn load(path: PathBuf) -> Model {
        let mut model = Model { path, pages: BTreeMap::new(), text: None, disk: None, broken: None };
        model.read();
        model
    }

    fn read(&mut self) {
        let text = match std::fs::read_to_string(&self.path) {
            Ok(text) => Some(text),
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => None,
            Err(e) => {
                self.broken = Some(format!("couldn't read it: {}", e));
                return;
            }
        };
        self.disk = text.clone();
        self.set_text(text);
    }

    /// Take `text` as the file's, its pages with it.
    fn set_text(&mut self, text: Option<String>) {
        match text.as_deref().map(Edits::parse) {
            None => {
                self.pages = BTreeMap::new();
                self.broken = None;
            }
            Some(Ok(edits)) => {
                self.pages = edits.pages;
                self.broken = None;
            }
            Some(Err(err)) => {
                self.pages = BTreeMap::new();
                self.broken = Some(err);
            }
        }
        self.text = text;
    }

    /// The file's text as it's to be: what the worker runs with.
    pub fn text(&self) -> Option<&str> {
        self.text.as_deref()
    }

    /// Whether there are changes still to be saved.
    pub fn unsaved(&self) -> bool {
        self.text != self.disk
    }

    /// Make the pages `pages`, and say how the file changes; nothing if it
    /// doesn't, or if the file can't be edited.
    pub fn set_pages(&mut self, pages: BTreeMap<String, PageLayers>) -> Option<FileChange> {
        if self.broken.is_some() {
            return None;
        }
        let after = match splice(self.text.as_deref(), &pages) {
            Ok(after) => after,
            Err(err) => {
                self.broken = Some(err);
                return None;
            }
        };
        if after == self.text {
            self.pages = pages;
            return None;
        }
        let change = FileChange { path: self.path.clone(), before: self.text.clone(), after: after.clone() };
        self.pages = pages;
        self.text = after;
        Some(change)
    }

    /// Change page `label`'s layers with `change`, as `set_pages` does.
    pub fn edit_page(&mut self, label: &str, change: impl FnOnce(&mut PageLayers)) -> Option<FileChange> {
        let mut pages = self.pages.clone();
        let page = pages.entry(label.to_string()).or_default();
        change(page);
        if page.layers.is_empty() {
            pages.remove(label);
        }
        self.set_pages(pages)
    }

    /// Put the file back to `text` (undoing or redoing a change).
    pub fn restore(&mut self, text: Option<String>) {
        self.set_text(text);
    }

    /// Write the file, if it's changed: atomically, so nothing reads half
    /// of it; or remove it, if there's nothing left in it.
    pub fn save(&mut self) -> Result<(), String> {
        if !self.unsaved() {
            return Ok(());
        }
        write_file(&self.path, self.text.as_deref())?;
        self.disk = self.text.clone();
        Ok(())
    }

    /// The file changed on disk: read it again unless it's what was last
    /// written (the editor's own save), or there are changes of the
    /// editor's still to be saved, which win. Whether anything changed.
    pub fn reload(&mut self) -> bool {
        let text = std::fs::read_to_string(&self.path).ok();
        if text == self.disk || self.unsaved() {
            return false;
        }
        self.disk = text.clone();
        self.set_text(text);
        true
    }

    /// Every object id in the file.
    pub fn ids(&self) -> impl Iterator<Item = &str> {
        self.pages.values().flat_map(|page| page.layers.iter()).flat_map(|layer| std::iter::once(layer.id.as_str()).chain(layer.objects.iter().map(Object::id)))
    }

    /// An id no layer or object has yet: `prefix` and the next number.
    pub fn new_id(&self, prefix: &str) -> String {
        let taken: std::collections::HashSet<&str> = self.ids().collect();
        (1..).map(|n| format!("{}{}", prefix, n)).find(|id| !taken.contains(id.as_str())).expect("a free id")
    }

    /// Page `label`'s layers.
    pub fn page(&self, label: &str) -> Option<&PageLayers> {
        self.pages.get(label)
    }

    /// The object `id` on page `label`, with its layer.
    pub fn object(&self, label: &str, id: &str) -> Option<(&Layer, &Object)> {
        self.page(label)?.layers.iter().find_map(|layer| layer.objects.iter().find(|o| o.id() == id).map(|o| (layer, o)))
    }
}

/// Write `text` to `path` atomically (a hidden file beside it, renamed
/// over it), or remove `path` for none.
pub fn write_file(path: &Path, text: Option<&str>) -> Result<(), String> {
    let Some(text) = text else {
        return match std::fs::remove_file(path) {
            Ok(()) => Ok(()),
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(()),
            Err(e) => Err(format!("couldn't remove {}: {}", path.display(), e)),
        };
    };
    let dir = path.parent().ok_or_else(|| format!("{} has no directory", path.display()))?;
    std::fs::create_dir_all(dir).map_err(|e| format!("couldn't make {}: {}", dir.display(), e))?;
    let name = path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
    let temporary = dir.join(format!(".{}.journaledit", name));
    std::fs::write(&temporary, text).map_err(|e| format!("couldn't write {}: {}", temporary.display(), e))?;
    std::fs::rename(&temporary, path).map_err(|e| format!("couldn't write {}: {}", path.display(), e))
}

/// The edits file `text` (none for no file) with `pages` for its pages,
/// written as the web editor writes them (see `pages_json`), the rest of
/// it as it is; none if nothing's left in it.
pub fn splice(text: Option<&str>, pages: &BTreeMap<String, PageLayers>) -> Result<Option<String>, String> {
    let head = match text {
        None => "{\n  \"version\": 1,\n  \"canvases\": {}".to_string(),
        Some(text) => {
            let value: serde_json::Value = serde_json::from_str(text).map_err(|e| format!("it isn't JSON: {}", e))?;
            let canvases_empty = value.get("canvases").and_then(|c| c.as_object()).is_none_or(|c| c.is_empty());
            let others = value.as_object().map_or(0, |o| o.keys().filter(|k| !["version", "canvases", "pages"].contains(&k.as_str())).count());
            if pages.is_empty() && canvases_empty && others == 0 {
                return Ok(None);
            }
            without_member(text, "pages")?
        }
    };
    let mut out = head;
    if !pages.is_empty() {
        out.push_str(",\n  \"pages\": ");
        out.push_str(&pages_json(pages)?);
    }
    out.push_str("\n}\n");
    Ok(Some(out))
}

/// `text`, a JSON object, without its member `key` and its closing brace
/// (and the space before it), to be closed again.
fn without_member(text: &str, key: &str) -> Result<String, String> {
    let members = top_level_members(text)?;
    let close = text.rfind('}').ok_or("it isn't an object")?;
    let mut out = String::with_capacity(text.len());
    let mut kept = 0;
    for (name, start, end) in &members {
        if name == key {
            continue;
        }
        out.push_str(if kept == 0 { "{" } else { "," });
        out.push_str(&text[*start..*end]);
        kept += 1;
    }
    if kept == 0 {
        out.push('{');
    }
    // A file written by hand might end its last member differently; this
    // keeps each member's own text, whitespace before it included.
    let _ = close;
    Ok(out.trim_end().to_string())
}

/// The top-level members of the JSON object `text`: each one's key and
/// where its text runs, from just after the brace or comma before it to
/// the end of its value.
fn top_level_members(text: &str) -> Result<Vec<(String, usize, usize)>, String> {
    let bytes = text.as_bytes();
    let open = text.find('{').ok_or("it isn't an object")?;
    let mut members = Vec::new();
    let mut i = open + 1;
    let mut start = i;
    let mut depth = 0usize;
    let mut key: Option<String> = None;
    let mut in_string = false;
    let mut string_start = 0;
    while i < bytes.len() {
        let c = bytes[i];
        if in_string {
            match c {
                b'\\' => i += 1,
                b'"' => {
                    in_string = false;
                    if depth == 0 && key.is_none() {
                        key = Some(serde_json::from_str(&text[string_start..=i]).map_err(|e| e.to_string())?);
                    }
                }
                _ => {}
            }
        } else {
            match c {
                b'"' => {
                    in_string = true;
                    string_start = i;
                }
                b'{' | b'[' => depth += 1,
                b'}' | b']' if depth > 0 => depth -= 1,
                b'}' => {
                    if let Some(name) = key.take() {
                        members.push((name, start, trim_end_at(text, i)));
                    }
                    return Ok(members);
                }
                b',' if depth == 0 => {
                    let name = key.take().ok_or("a member without a key")?;
                    members.push((name, start, trim_end_at(text, i)));
                    start = i + 1;
                }
                _ => {}
            }
        }
        i += 1;
    }
    Err("it doesn't close".into())
}

/// Where the text before `end` stops, its trailing whitespace left out.
fn trim_end_at(text: &str, end: usize) -> usize {
    text[..end].trim_end().len()
}

/// The pages as the web editor's `serializeEdits` writes them in the
/// edits file, at its indent: two spaces a level, points and other lists
/// of numbers on a line of their own (`[40, 60, 300, 200]`), lists of
/// those on one line, and numbers to three decimal places.
pub fn pages_json(pages: &BTreeMap<String, PageLayers>) -> Result<String, String> {
    use serde::Serialize;
    let mut out = Vec::new();
    let mut serializer = serde_json::Serializer::with_formatter(&mut out, Numbers(serde_json::ser::PrettyFormatter::with_indent(b"  ")));
    pages.serialize(&mut serializer).map_err(|e| e.to_string())?;
    let text = String::from_utf8(out).map_err(|e| e.to_string())?;
    // Nested a level down in the file.
    let text = text.replace('\n', "\n  ");
    Ok(compact(&text))
}

/// The web editor's compacting of `JSON.stringify(..., null, 2)`: pairs of
/// numbers on one line, then lists of one-line lists, then (in pages) any
/// list of numbers. Only lists laid out a line an item are compacted, so
/// text in strings never is.
fn compact(text: &str) -> String {
    use std::sync::LazyLock;
    static PAIRS: LazyLock<regex::Regex> = LazyLock::new(|| regex::Regex::new(r"\[\n\s*(-?[\d.e+-]+),\n\s*(-?[\d.e+-]+)\n\s*\]").unwrap());
    static LISTS: LazyLock<regex::Regex> = LazyLock::new(|| regex::Regex::new(r"\[\n\s*(\[[^\[\]\n]*\](?:,\n\s*\[[^\[\]\n]*\])*)\n\s*\]").unwrap());
    static BETWEEN_LISTS: LazyLock<regex::Regex> = LazyLock::new(|| regex::Regex::new(r"\],\n\s*\[").unwrap());
    static NUMBERS: LazyLock<regex::Regex> = LazyLock::new(|| regex::Regex::new(r"\[\n\s*(-?[\d.e+-]+(?:,\n\s*-?[\d.e+-]+)*)\n\s*\]").unwrap());
    static BETWEEN_NUMBERS: LazyLock<regex::Regex> = LazyLock::new(|| regex::Regex::new(r",\n\s*").unwrap());
    let text = PAIRS.replace_all(text, "[$1, $2]");
    let text = LISTS.replace_all(&text, |c: &regex::Captures| format!("[{}]", BETWEEN_LISTS.replace_all(&c[1], "], [")));
    NUMBERS.replace_all(&text, |c: &regex::Captures| format!("[{}]", BETWEEN_NUMBERS.replace_all(&c[1], ", "))).into_owned()
}

/// Pretty JSON with numbers as JavaScript writes them: whole ones without
/// a point, others to three decimal places at most.
struct Numbers(serde_json::ser::PrettyFormatter<'static>);

fn number(value: f64) -> String {
    let rounded = (value * 1000.0).round() / 1000.0;
    if rounded == 0.0 {
        return "0".into();
    }
    let text = format!("{:.3}", rounded);
    text.trim_end_matches('0').trim_end_matches('.').to_string()
}

impl serde_json::ser::Formatter for Numbers {
    fn write_f32<W: ?Sized + std::io::Write>(&mut self, writer: &mut W, value: f32) -> std::io::Result<()> {
        // Through its shortest decimal, so 1.2 stays 1.2.
        let shortest: f64 = format!("{}", value).parse().unwrap_or(value as f64);
        writer.write_all(number(shortest).as_bytes())
    }
    fn write_f64<W: ?Sized + std::io::Write>(&mut self, writer: &mut W, value: f64) -> std::io::Result<()> {
        writer.write_all(number(value).as_bytes())
    }
    fn begin_array<W: ?Sized + std::io::Write>(&mut self, writer: &mut W) -> std::io::Result<()> {
        self.0.begin_array(writer)
    }
    fn end_array<W: ?Sized + std::io::Write>(&mut self, writer: &mut W) -> std::io::Result<()> {
        self.0.end_array(writer)
    }
    fn begin_array_value<W: ?Sized + std::io::Write>(&mut self, writer: &mut W, first: bool) -> std::io::Result<()> {
        self.0.begin_array_value(writer, first)
    }
    fn end_array_value<W: ?Sized + std::io::Write>(&mut self, writer: &mut W) -> std::io::Result<()> {
        self.0.end_array_value(writer)
    }
    fn begin_object<W: ?Sized + std::io::Write>(&mut self, writer: &mut W) -> std::io::Result<()> {
        self.0.begin_object(writer)
    }
    fn end_object<W: ?Sized + std::io::Write>(&mut self, writer: &mut W) -> std::io::Result<()> {
        self.0.end_object(writer)
    }
    fn begin_object_key<W: ?Sized + std::io::Write>(&mut self, writer: &mut W, first: bool) -> std::io::Result<()> {
        self.0.begin_object_key(writer, first)
    }
    fn begin_object_value<W: ?Sized + std::io::Write>(&mut self, writer: &mut W) -> std::io::Result<()> {
        self.0.begin_object_value(writer)
    }
    fn end_object_value<W: ?Sized + std::io::Write>(&mut self, writer: &mut W) -> std::io::Result<()> {
        self.0.end_object_value(writer)
    }
}

/// The changes made, to undo and redo, each a step of one or more files'.
#[derive(Default)]
pub struct History {
    done: Vec<Step>,
    undone: Vec<Step>,
}

pub struct Step {
    /// What it did, for the Edit menu ("Move", "Rename Layer").
    pub label: String,
    pub changes: Vec<FileChange>,
    /// Steps of the same merge key made close together are one: typing a
    /// name, nudging with the arrows.
    merge: Option<String>,
    at: Instant,
}

/// How close together steps of a merge key are taken as one.
const MERGE_WITHIN: Duration = Duration::from_millis(1200);

impl History {
    /// Note a step done; `merge` joins it to the last if that had the same
    /// key and was moments ago.
    pub fn push(&mut self, label: &str, changes: Vec<FileChange>, merge: Option<&str>) {
        if changes.is_empty() {
            return;
        }
        self.undone.clear();
        let now = Instant::now();
        if let (Some(key), Some(last)) = (merge, self.done.last_mut()) {
            // A drag's key is its own, and a placing's: what it writes is
            // one step however long it takes.
            if last.merge.as_deref() == Some(key) && (key.starts_with("drag:") || key.starts_with("place:") || now.duration_since(last.at) < MERGE_WITHIN) {
                for change in changes {
                    match last.changes.iter_mut().find(|c| c.path == change.path) {
                        Some(kept) => kept.after = change.after,
                        None => last.changes.push(change),
                    }
                }
                last.changes.retain(|c| c.before != c.after);
                last.at = now;
                if last.changes.is_empty() {
                    self.done.pop();
                }
                return;
            }
        }
        self.done.push(Step { label: label.to_string(), changes, merge: merge.map(str::to_string), at: now });
    }

    /// The last step, to undo: its files go back to how they were before.
    pub fn undo(&mut self) -> Option<&Step> {
        let step = self.done.pop()?;
        self.undone.push(step);
        self.undone.last()
    }

    /// The last step undone, to do again.
    pub fn redo(&mut self) -> Option<&Step> {
        let step = self.undone.pop()?;
        self.done.push(step);
        self.done.last()
    }

    pub fn undo_label(&self) -> Option<&str> {
        self.done.last().map(|s| s.label.as_str())
    }

    pub fn redo_label(&self) -> Option<&str> {
        self.undone.last().map(|s| s.label.as_str())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn pages_are_written_as_the_web_editor_writes_them() {
        // The showcase's file was written that way: its pages, written back
        // into it, leave it as it was.
        let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../webapp/journals/showcase/edits/showcase.json");
        let text = std::fs::read_to_string(&path).unwrap();
        let edits = Edits::parse(&text).unwrap();
        assert!(!edits.pages.is_empty());
        assert_eq!(splice(Some(&text), &edits.pages).unwrap().as_deref(), Some(text.as_str()));
        // Without its pages, the canvases' edits are as they were.
        let bare = splice(Some(&text), &BTreeMap::new()).unwrap().unwrap();
        assert!(!bare.contains("\"pages\""));
        assert_eq!(splice(Some(&bare), &edits.pages).unwrap().as_deref(), Some(text.as_str()));
    }

    #[test]
    fn a_file_comes_and_goes_with_what_it_holds() {
        let pages: BTreeMap<String, PageLayers> = serde_json::from_str(r#"{ "page_0": { "layers": [{ "id": "l", "objects": [
            { "kind": "glyph", "id": "g", "glyphset": "loche", "glyph": "A", "at": [10.25, 20.0004], "size": 33.3333 }
        ] }] } }"#).unwrap();
        let text = splice(None, &pages).unwrap().unwrap();
        assert!(text.starts_with("{\n  \"version\": 1,\n  \"canvases\": {},\n  \"pages\": {\n    \"page_0\": {"), "{}", text);
        assert!(text.contains("\"at\": [10.25, 20]") && text.contains("\"size\": 33.333"), "{}", text);
        assert_eq!(Edits::parse(&text).unwrap().pages.len(), 1);
        assert_eq!(splice(Some(&text), &BTreeMap::new()).unwrap(), None, "nothing's left");
    }

    #[test]
    fn steps_close_together_are_one() {
        let change = |before: &str, after: &str| vec![FileChange { path: "f".into(), before: Some(before.into()), after: Some(after.into()) }];
        let mut history = History::default();
        history.push("Move", change("a", "b"), None);
        history.push("Nudge", change("b", "c"), Some("nudge"));
        history.push("Nudge", change("c", "d"), Some("nudge"));
        let step = history.undo().unwrap();
        assert_eq!((step.label.as_str(), step.changes[0].before.as_deref(), step.changes[0].after.as_deref()), ("Nudge", Some("b"), Some("d")));
        assert_eq!(history.undo().unwrap().label, "Move");
        assert!(history.undo().is_none());
        assert_eq!(history.redo().unwrap().label, "Move");
    }
}
