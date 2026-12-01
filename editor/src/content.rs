//! Content items: the Content tab's list of the journal's (its own, the
//! library's, and linked ones), the editor for a text or Markdown item of
//! its own, and frames linked to an item, which thread through the frames
//! linked to it in drawing order.

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use std::time::Duration;

use gpui_kit::component::button::{Button, ButtonVariants};
use gpui_kit::component::checkbox::Checkbox;
use gpui_kit::component::input::{Input, InputEvent, InputState, Textarea, TextareaState};
use gpui_kit::component::select::{SelectEvent, SelectState};
use gpui_kit::component::{h_flex, v_flex, ActiveTheme, IconName, Sizable};
use gpui_kit::prelude::*;
use gpui_kit::*;
use scribe::journal::rhaientries::{Edits, Journal, Object, PageLayers, Resources, TextBody};

use crate::app::Editor;
use crate::geometry::P;
use crate::model::{self, FileChange};
use crate::page_view::Mark;
use crate::worker::Changed;
use crate::worker::Request;

/// The text picker's choice for a frame's own words.
pub const OWN_TEXT: &str = "Its own text";
/// How long after typing in an item the pages are drawn again.
const RUN_AFTER: Duration = Duration::from_millis(250);

/// Where an item comes from.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Origin {
    /// The journal's own `content/`.
    Own,
    Library,
    /// A folder or file `linked_content` names.
    Linked,
}

/// A content item, as `content(name)` finds it.
#[derive(Clone, Debug, PartialEq)]
pub struct Item {
    pub name: String,
    /// Its file's extension: `txt`, `md`, `json` (symbols) or `graph`.
    pub ext: &'static str,
    pub path: PathBuf,
    pub origin: Origin,
}

impl Item {
    /// Whether frames can show it: text or Markdown.
    pub fn is_text(&self) -> bool {
        matches!(self.ext, "txt" | "md")
    }

    pub fn kind(&self) -> &'static str {
        match self.ext {
            "txt" => "text",
            "md" => "Markdown",
            "json" => "symbols",
            _ => "graph",
        }
    }
}

/// Every content item `journal` can use, by name and kind.
pub fn items(journal: &Journal, library_dir: &Path) -> Vec<Item> {
    let resources = journal.resources(Resources::dir(library_dir));
    let (own, library) = (journal.dir.join("content"), library_dir.join("content"));
    let mut items = Vec::new();
    for (sources, ext) in [(&resources.text, "txt"), (&resources.markdown, "md"), (&resources.symbols, "json"), (&resources.graphs, "graph")] {
        for name in sources.names().unwrap_or_default() {
            let path = sources.path(&name);
            let origin = if path.starts_with(&own) {
                Origin::Own
            } else if path.starts_with(&library) {
                Origin::Library
            } else {
                Origin::Linked
            };
            items.push(Item { name, ext, path, origin });
        }
    }
    items.sort_by(|a, b| a.name.cmp(&b.name).then(a.ext.cmp(b.ext)));
    items
}

/// Whether `name` can name a content item.
fn good_name(name: &str) -> bool {
    !name.is_empty() && name.chars().all(|c| c.is_ascii_alphanumeric() || c == '_' || c == '-')
}

/// A name for an item made of `words`: their first two, as a name.
fn name_from(words: &str) -> String {
    let name: Vec<String> = words
        .split_whitespace()
        .take(2)
        .map(|w| w.chars().filter(|c| c.is_ascii_alphanumeric()).collect::<String>().to_ascii_lowercase())
        .filter(|w| !w.is_empty())
        .collect();
    if name.is_empty() { "text".to_string() } else { name.join("_") }
}

/// `pages` with every link to content `from` made a link to `to`.
fn relink(pages: &mut BTreeMap<String, PageLayers>, from: &str, to: &str) -> bool {
    let mut changed = false;
    for page in pages.values_mut() {
        for object in page.layers.iter_mut().flat_map(|l| l.objects.iter_mut()) {
            let body = match object {
                Object::Text(text) => Some(&mut text.text),
                Object::Path(path) => path.text.as_mut(),
                _ => None,
            };
            if let Some(body) = body.filter(|b| b.content.as_deref() == Some(from)) {
                body.content = Some(to.to_string());
                changed = true;
            }
        }
    }
    changed
}

/// The Content tab's state, and the editor's for the item open.
pub struct ContentPanel {
    pub items: Vec<Item>,
    /// The item open in the editor: its name and kind.
    pub open: Option<(String, &'static str)>,
    pub body: Entity<TextareaState>,
    /// The file the editor shows, and its text as last read or written.
    showing: Option<(PathBuf, String)>,
    pub rename: Option<(String, Entity<InputState>, Subscription)>,
    /// The inspector's picker of what a frame's text is.
    pub link: Entity<SelectState<Vec<String>>>,
    link_items: Vec<String>,
    /// Text the editor's written to files, till the watcher's seen it.
    written: BTreeMap<PathBuf, Option<String>>,
    /// Whether the open item's file may have changed under the editor.
    pub stale: bool,
    run_soon: Option<Task<()>>,
    _subscriptions: Vec<Subscription>,
}

impl ContentPanel {
    pub fn new(window: &mut Window, cx: &mut Context<Editor>) -> ContentPanel {
        let body = cx.new(|cx| {
            let mut state = TextareaState::new(window, cx);
            state.set_auto_grow(10, 28, cx);
            state
        });
        let link = cx.new(|cx| SelectState::new(Vec::<String>::new(), None, window, cx).searchable(true));
        let subscriptions = vec![
            cx.subscribe_in(&body, window, |editor: &mut Editor, state, event: &InputEvent, _, cx| {
                if matches!(event, InputEvent::Change) {
                    let text = state.read(cx).value().to_string();
                    editor.content_typed(text, cx);
                }
            }),
            cx.subscribe_in(&link, window, |editor: &mut Editor, _, event: &SelectEvent<Vec<String>>, window, cx| {
                if let SelectEvent::Confirm(Some(choice)) = event {
                    let choice = choice.clone();
                    editor.link_text(&choice, window, cx);
                }
            }),
        ];
        ContentPanel { items: Vec::new(), open: None, body, showing: None, rename: None, link, link_items: Vec::new(), written: BTreeMap::new(), stale: true, run_soon: None, _subscriptions: subscriptions }
    }

    /// The item open in the editor.
    pub fn open_item(&self) -> Option<&Item> {
        let (name, ext) = self.open.as_ref()?;
        self.items.iter().find(|i| i.name == *name && i.ext == *ext)
    }

    /// The text item called `name`, as frames would show it.
    pub fn text_item(&self, name: &str) -> Option<&Item> {
        self.items.iter().find(|i| i.name == name && i.is_text())
    }
}

impl Editor {
    /// List the items again, from the files.
    pub(crate) fn refresh_content(&mut self) {
        self.content.items = items(&self.journal, &self.library_dir);
        if self.content.open_item().is_none() {
            self.content.open = None;
            self.content.showing = None;
        }
    }

    /// A file of the journal's, as the watcher and the worker name it.
    fn relative(&self, path: &Path) -> Option<String> {
        path.strip_prefix(&self.journal.dir).ok().map(|p| p.to_string_lossy().into_owned())
    }

    /// Files the editor's written (or taken away) outside the edits file:
    /// the worker is told at once, the watcher's news of them is dropped,
    /// and the list and the editor show them.
    pub(crate) fn wrote(&mut self, files: Vec<(PathBuf, Option<String>)>, window: Option<&mut Window>, cx: &mut Context<Editor>) {
        let changed: Vec<Changed> = files.iter().filter_map(|(path, _)| self.relative(path)).map(Changed::File).collect();
        let relatives: Vec<String> = changed.iter().filter_map(|c| if let Changed::File(f) = c { Some(f.clone()) } else { None }).collect();
        self.glyph_files_changed(false, &relatives);
        for (path, text) in files {
            self.content.written.insert(path, text);
        }
        if !changed.is_empty() {
            let _ = self.worker.try_send(Request::Changed(changed));
        }
        self.refresh_content();
        self.refresh_styles();
        self.styles.stale = true;
        match window {
            Some(window) => self.reload_open(window, cx),
            None => self.content.stale = true,
        }
    }

    /// The watcher's changes, less the editor's own writes it reports.
    pub(crate) fn own_writes(&mut self, changed: &mut Vec<Changed>) {
        let dir = self.journal.dir.clone();
        changed.retain(|change| {
            let Changed::File(relative) = change else { return true };
            let path = dir.join(relative);
            let Some(text) = self.content.written.get(&path) else { return true };
            let now = std::fs::read_to_string(&path).ok();
            if now == *text {
                self.content.written.remove(&path);
                false
            } else {
                true
            }
        });
        if changed.iter().any(|c| matches!(c, Changed::Everything) || matches!(c, Changed::File(f) if f.starts_with("content/") || f == "journal.json")) {
            self.refresh_content();
            self.content.stale = true;
        }
        if changed.iter().any(|c| matches!(c, Changed::Everything) || matches!(c, Changed::File(f) if f.starts_with("styles/"))) {
            self.refresh_styles();
            self.styles.stale = true;
        }
        let everything = changed.iter().any(|c| matches!(c, Changed::Everything));
        let files: Vec<String> = changed.iter().filter_map(|c| if let Changed::File(f) = c { Some(f.clone()) } else { None }).collect();
        self.glyph_files_changed(everything, &files);
        self.illustration_files_changed(everything, &files);
    }

    /// Show the open item's file in the editor, if it's not what's shown.
    pub(crate) fn reload_open(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(item) = self.content.open_item().cloned() else { return };
        let text = std::fs::read_to_string(&item.path).unwrap_or_default();
        if self.content.showing.as_ref().is_some_and(|(path, shown)| *path == item.path && *shown == text) {
            return;
        }
        self.content.showing = Some((item.path.clone(), text.clone()));
        if self.content.body.read(cx).value().as_ref() != text {
            self.content.body.update(cx, |state, cx| state.set_value(text, window, cx));
        }
    }

    pub(crate) fn open_content(&mut self, name: &str, ext: &'static str, window: &mut Window, cx: &mut Context<Editor>) {
        self.content.open = Some((name.to_string(), ext));
        self.content.showing = None;
        self.reload_open(window, cx);
        cx.notify();
    }

    /// Draw the pages again a moment from now, unless asked again first.
    pub(crate) fn run_soon(&mut self, cx: &mut Context<Editor>) {
        self.content.run_soon = Some(cx.spawn(async move |this, cx| {
            cx.background_executor().timer(RUN_AFTER).await;
            let _ = this.update(cx, |editor, cx| editor.run(cx));
        }));
    }

    pub(crate) fn content_typed(&mut self, text: String, cx: &mut Context<Editor>) {
        let Some(item) = self.content.open_item().filter(|i| i.origin == Origin::Own && i.is_text()).cloned() else { return };
        let Some((path, before)) = self.content.showing.clone().filter(|(path, _)| *path == item.path) else { return };
        if before == text {
            return;
        }
        if let Err(err) = model::write_file(&path, Some(&text)) {
            self.say(crate::worker::Level::Error, format!("couldn't save {}: {}", item.name, err), cx);
            return;
        }
        let merge = format!("content-{}", item.name);
        self.history.push(&format!("Typing in {}", item.name), vec![FileChange { path: path.clone(), before: Some(before), after: Some(text.clone()) }], Some(&merge));
        self.content.showing = Some((path.clone(), text.clone()));
        self.wrote(vec![(path, Some(text))], None, cx);
        self.run_soon(cx);
        cx.notify();
    }

    /// Make files as `changes` say, as one step of the history named
    /// `step`, with the entry's pages changed by `pages` (if it changes
    /// them) in the same step.
    pub(crate) fn change_files(&mut self, step: &str, mut changes: Vec<FileChange>, pages: Option<BTreeMap<String, PageLayers>>, window: &mut Window, cx: &mut Context<Editor>) -> bool {
        for change in &changes {
            if let Err(err) = model::write_file(&change.path, change.after.as_deref()) {
                self.say(crate::worker::Level::Error, format!("couldn't change {}: {}", change.path.display(), err), cx);
                return false;
            }
        }
        let written: Vec<(PathBuf, Option<String>)> = changes.iter().map(|c| (c.path.clone(), c.after.clone())).collect();
        if let Some(pages) = pages {
            if let Some(change) = self.model.set_pages(pages) {
                changes.push(change);
                self.schedule_save(cx);
            }
        }
        self.history.push(step, changes, None);
        self.wrote(written, Some(window), cx);
        self.keep_selection();
        self.fields.dirty = true;
        self.run(cx);
        cx.notify();
        true
    }

    /// A name no item has, from `wanted`.
    fn free_name(&self, wanted: &str) -> String {
        let taken = |name: &str| self.content.items.iter().any(|i| i.name == name);
        if !taken(wanted) {
            return wanted.to_string();
        }
        (2..).map(|n| format!("{}_{}", wanted, n)).find(|name| !taken(name)).expect("a free name")
    }

    pub(crate) fn new_content(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let name = self.free_name("untitled");
        let path = self.journal.dir.join("content").join(format!("{}.txt", name));
        if self.change_files("New Content", vec![FileChange { path, before: None, after: Some(String::new()) }], None, window, cx) {
            self.open_content(&name, "txt", window, cx);
            self.start_content_rename(&name, window, cx);
        }
    }

    pub(crate) fn delete_content(&mut self, name: &str, ext: &'static str, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(item) = self.content.items.iter().find(|i| i.name == name && i.ext == ext && i.origin == Origin::Own).cloned() else { return };
        let before = std::fs::read_to_string(&item.path).ok();
        if self.content.open.as_ref().is_some_and(|(n, e)| n == name && *e == ext) {
            self.content.open = None;
        }
        self.change_files(&format!("Delete {}", name), vec![FileChange { path: item.path, before, after: None }], None, window, cx);
    }

    /// The library's item `name` copied into the journal's own content,
    /// where it stands in for the library's.
    pub(crate) fn copy_content(&mut self, name: &str, ext: &'static str, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(item) = self.content.items.iter().find(|i| i.name == name && i.ext == ext && i.origin == Origin::Library).cloned() else { return };
        let text = std::fs::read_to_string(&item.path).unwrap_or_default();
        let path = self.journal.dir.join("content").join(format!("{}.{}", name, ext));
        if self.change_files(&format!("Copy {}", name), vec![FileChange { path, before: None, after: Some(text) }], None, window, cx) {
            self.open_content(name, ext, window, cx);
        }
    }

    /// An item of the journal's own made Markdown, or plain text.
    fn set_markdown(&mut self, name: &str, markdown: bool, window: &mut Window, cx: &mut Context<Editor>) {
        let (from, to) = if markdown { ("txt", "md") } else { ("md", "txt") };
        let Some(item) = self.content.items.iter().find(|i| i.name == name && i.ext == from && i.origin == Origin::Own).cloned() else { return };
        let target = item.path.with_extension(to);
        if target.exists() {
            self.say(crate::worker::Level::Warning, format!("{} is there already", target.display()), cx);
            return;
        }
        let text = std::fs::read_to_string(&item.path).ok();
        let changes = vec![FileChange { path: item.path.clone(), before: text.clone(), after: None }, FileChange { path: target, before: None, after: text }];
        if self.change_files(if markdown { "Make Markdown" } else { "Make Plain Text" }, changes, None, window, cx) {
            self.open_content(name, to, window, cx);
        }
    }

    pub(crate) fn start_content_rename(&mut self, name: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let state = cx.new(|cx| InputState::new(window, cx).default_value(name.to_string()));
        let subscription = cx.subscribe_in(&state, window, |editor: &mut Editor, _, event: &InputEvent, window, cx| {
            if matches!(event, InputEvent::PressEnter { .. } | InputEvent::Blur) {
                editor.finish_content_rename(window, cx);
            }
        });
        state.update(cx, |state, cx| {
            state.focus(window, cx);
            state.select_all(window, cx);
        });
        self.content.rename = Some((name.to_string(), state, subscription));
        cx.notify();
    }

    pub(crate) fn finish_content_rename(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let Some((old, state, _subscription)) = self.content.rename.take() else { return };
        let new = state.read(cx).value().trim().to_string();
        cx.notify();
        if new == old {
            return;
        }
        if !good_name(&new) {
            self.status_note = Some(format!("'{}' can't name content: letters, digits, _ and - only", new));
            return;
        }
        if self.content.items.iter().any(|i| i.name == new) {
            self.status_note = Some(format!("There's content called {} already", new));
            return;
        }
        self.rename_content(&old, &new, window, cx);
    }

    /// Item `old` of the journal's own renamed `new`, and every link to it
    /// in the journal's edits files made a link to `new`.
    pub(crate) fn rename_content(&mut self, old: &str, new: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let own: Vec<Item> = self.content.items.iter().filter(|i| i.name == old && i.origin == Origin::Own).cloned().collect();
        if own.is_empty() {
            return;
        }
        let mut changes = Vec::new();
        for item in &own {
            let text = std::fs::read_to_string(&item.path).ok();
            changes.push(FileChange { path: item.path.clone(), before: text.clone(), after: None });
            changes.push(FileChange { path: item.path.with_file_name(format!("{}.{}", new, item.ext)), before: None, after: text });
        }
        // Links in other entries' edits files, and this one's pages.
        let this_entry = self.entry_name();
        for entry in self.journal.manifest.entries.clone() {
            if entry == this_entry {
                continue;
            }
            let path = self.journal.edits_path(&entry);
            let Ok(text) = std::fs::read_to_string(&path) else { continue };
            let Ok(edits) = Edits::parse(&text) else { continue };
            let mut pages = edits.pages.clone();
            if relink(&mut pages, old, new) {
                if let Ok(Some(after)) = model::splice(Some(&text), &pages) {
                    changes.push(FileChange { path, before: Some(text), after: Some(after) });
                }
            }
        }
        let mut pages = self.model.pages.clone();
        let pages = relink(&mut pages, old, new).then_some(pages);
        let ext = self.content.open.as_ref().filter(|(n, _)| n == old).map(|(_, e)| *e);
        if self.change_files(&format!("Rename {}", old), changes, pages, window, cx) {
            if let Some(ext) = ext {
                self.open_content(new, ext, window, cx);
            }
            // Scripts naming it keep the old name.
            let named = self.journal.manifest.entries.iter().any(|entry| {
                std::fs::read_to_string(self.journal.dir.join("entries").join(format!("{}.rhai", entry))).is_ok_and(|s| s.contains(&format!("\"{}\"", old)))
            });
            if named {
                self.say(crate::worker::Level::Warning, format!("scripts that name \"{}\" still name it that: they need changing to \"{}\"", old, new), cx);
            }
        }
    }

    /// The selected frame's text made content item `choice`'s, or its own.
    pub(crate) fn link_text(&mut self, choice: &str, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(body) = self.selected_text_body().cloned() else { return };
        if choice == OWN_TEXT {
            let Some(name) = body.content.clone() else { return };
            // It keeps the item's words as its own.
            let item = self.content.text_item(&name).cloned();
            let words = item.as_ref().and_then(|i| std::fs::read_to_string(&i.path).ok()).unwrap_or_default();
            let markdown = item.is_some_and(|i| i.ext == "md");
            self.edit_text("Unlink Text", cx, |t| {
                t.content = None;
                t.body = Some(words);
                t.markdown = markdown;
                t.flow = true;
            });
        } else if body.content.as_deref() != Some(choice) {
            let name = choice.to_string();
            self.edit_text("Link Text", cx, |t| {
                t.content = Some(name);
                t.body = None;
                t.markdown = false;
            });
        }
        self.text_fields.showing = None;
        self.refresh_text_fields(window, cx);
    }

    /// The selected frame's own words made a new content item, linked to.
    pub(crate) fn save_as_content(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let Some(body) = self.selected_text_body().cloned() else { return };
        let (Some(words), None) = (body.body.clone(), &body.content) else { return };
        let Some(label) = self.page_label() else { return };
        let Some(id) = self.selection.first().cloned() else { return };
        let name = self.free_name(&name_from(&words));
        let ext = if body.markdown { "md" } else { "txt" };
        let path = self.journal.dir.join("content").join(format!("{}.{}", name, ext));
        let mut pages = self.model.pages.clone();
        let Some(page) = pages.get_mut(&label) else { return };
        for object in page.layers.iter_mut().flat_map(|l| l.objects.iter_mut()).filter(|o| o.id() == id) {
            let target = match object {
                Object::Text(text) => Some(&mut text.text),
                Object::Path(path) => path.text.as_mut(),
                _ => None,
            };
            if let Some(t) = target {
                t.content = Some(name.clone());
                t.body = None;
                t.markdown = false;
            }
        }
        if self.change_files("Save as Content", vec![FileChange { path, before: None, after: Some(words) }], Some(pages), window, cx) {
            self.open_content(&name, ext, window, cx);
            self.text_fields.showing = None;
            self.refresh_text_fields(window, cx);
        }
    }

    /// Keep the inspector's text picker's choices and choice up to date.
    pub(crate) fn refresh_link(&mut self, window: &mut Window, cx: &mut Context<Editor>) {
        let mut choices = vec![OWN_TEXT.to_string()];
        for item in self.content.items.iter().filter(|i| i.is_text()) {
            if !choices.contains(&item.name) {
                choices.push(item.name.clone());
            }
        }
        if choices != self.content.link_items {
            self.content.link.update(cx, |state, cx| state.set_items(choices.clone(), window, cx));
            self.content.link_items = choices;
        }
        let Some(body) = self.selected_text_body() else { return };
        let chosen = body.content.clone().unwrap_or_else(|| OWN_TEXT.to_string());
        if self.content.link.read(cx).selected_value() != Some(&chosen) {
            self.content.link.update(cx, |state, cx| state.set_selected_value(&chosen, window, cx));
        }
    }

    /// The frames linked to each item on this entry's pages.
    fn links_to(&self, name: &str) -> usize {
        self.model
            .pages
            .values()
            .flat_map(|p| p.layers.iter().flat_map(|l| &l.objects))
            .filter(|o| match o {
                Object::Text(t) => t.text.content.as_deref() == Some(name),
                Object::Path(p) => p.text.as_ref().is_some_and(|t| t.content.as_deref() == Some(name)),
                _ => false,
            })
            .count()
    }

    /// The runs of item `name`'s thread, in drawing order: each the frames
    /// (id, page, place in it) from one that starts it over.
    fn thread_runs(&self, name: &str) -> Vec<Vec<(String, String, usize)>> {
        let mut runs: Vec<Vec<(String, String, usize)>> = Vec::new();
        for report in &self.report.objects {
            let Some(place) = report.thread.as_ref().filter(|t| t.content == name) else { continue };
            match runs.last_mut() {
                Some(run) if place.index > 0 && run.last().is_some_and(|(.., i)| *i + 1 == place.index) => run.push((report.id.clone(), report.page.clone(), place.index)),
                _ => runs.push(vec![(report.id.clone(), report.page.clone(), place.index)]),
            }
        }
        runs
    }

    /// Where the frame `id` is in its item's thread, as the inspector says.
    pub(crate) fn thread_note(&self, id: &str) -> Option<String> {
        let place = self.reports.get(id)?.thread.clone()?;
        let run = self.thread_runs(&place.content).into_iter().find(|run| run.iter().any(|(i, ..)| i == id))?;
        let pages: Vec<&String> = run.iter().map(|(_, page, _)| page).collect();
        let across = if pages.iter().any(|p| *p != pages[0]) { " (over more than one page)" } else { "" };
        Some(match run.len() {
            1 => format!("The only frame {} flows through", place.content),
            n => format!("Frame {} of {} that {} flows through{}", place.index + 1, n, place.content, across),
        })
    }

    /// The threads of the frames selected, on this page: an arrow from each
    /// frame to the next, and each frame's place, by its first corner.
    pub(crate) fn thread_marks(&self, color: Hsla) -> (Vec<Mark>, Vec<(P, String)>) {
        let (mut marks, mut badges) = (Vec::new(), Vec::new());
        let Some(label) = self.page_label() else { return (marks, badges) };
        let mut names: Vec<String> = self.selection.iter().filter_map(|id| self.reports.get(id)?.thread.as_ref().map(|t| t.content.clone())).collect();
        names.dedup();
        let arrow = Hsla { a: 0.8, ..color };
        let head = 9.0 / self.view.zoom;
        for name in names {
            for run in self.thread_runs(&name) {
                let here: Vec<(&String, [P; 4], usize)> = run.iter().filter(|(_, page, _)| *page == label).filter_map(|(id, _, i)| Some((id, self.reports.get(id)?.corners?, *i))).collect();
                for (_, corners, index) in &here {
                    badges.push((corners[0], (index + 1).to_string()));
                }
                for pair in here.windows(2) {
                    let ((_, a, i), (_, b, j)) = (&pair[0], &pair[1]);
                    if i + 1 != *j {
                        continue;
                    }
                    let (from, to) = (a[2], b[0]);
                    let (dx, dy) = (to[0] - from[0], to[1] - from[1]);
                    let length = dx.hypot(dy).max(1e-3);
                    let (ux, uy) = (dx / length, dy / length);
                    let back = [to[0] - ux * head, to[1] - uy * head];
                    let side = [-uy * head * 0.45, ux * head * 0.45];
                    marks.push(Mark::Line { points: vec![from, to], closed: false, color: arrow, width: 1.5 });
                    marks.push(Mark::Line { points: vec![[back[0] + side[0], back[1] + side[1]], to, [back[0] - side[0], back[1] - side[1]]], closed: false, color: arrow, width: 1.5 });
                }
            }
        }
        (marks, badges)
    }

    /// The Content tab.
    pub(crate) fn content_panel(&self, cx: &mut Context<Editor>) -> impl IntoElement + use<> {
        let theme = cx.theme();
        let (active, hover, muted) = (theme.list_active, theme.list_hover, theme.muted_foreground);
        let mut list = v_flex().id("content").size_full().overflow_y_scroll().p_2().gap_0p5();
        list = list.child(
            h_flex()
                .px_1()
                .pb_1()
                .justify_between()
                .child(div().text_xs().text_color(muted).child("Content"))
                .child(Button::new("new-content").icon(IconName::Plus).ghost().xsmall().tooltip("New text content").on_click(cx.listener(|this, _, window, cx| this.new_content(window, cx)))),
        );
        if self.content.items.is_empty() {
            return list.child(div().px_1().text_xs().text_color(muted).child("No content yet. Add an item, or save a frame's text as one."));
        }
        for (index, item) in self.content.items.iter().enumerate() {
            let open = self.content.open.as_ref().is_some_and(|(n, e)| *n == item.name && *e == item.ext);
            let (name, ext, origin) = (item.name.clone(), item.ext, item.origin);
            let links = self.links_to(&item.name);
            let from = match item.origin {
                Origin::Own => "",
                Origin::Library => " · library",
                Origin::Linked => " · linked",
            };
            let about = if links > 0 { format!("{}{} · {} frame{}", item.kind(), from, links, if links == 1 { "" } else { "s" }) } else { format!("{}{}", item.kind(), from) };
            let title: AnyElement = match &self.content.rename {
                Some((renaming, state, _)) if *renaming == item.name && origin == Origin::Own => Input::new(state).xsmall().into_any_element(),
                _ => div().truncate().text_sm().when(open, |d| d.font_weight(FontWeight::SEMIBOLD)).child(item.name.clone()).into_any_element(),
            };
            let (open_name, rename_name, delete_name) = (name.clone(), name.clone(), name.clone());
            list = list.child(
                h_flex()
                    .id(("content-item", index))
                    .gap_1()
                    .px_1()
                    .py_0p5()
                    .rounded_md()
                    .when(open, move |d| d.bg(active))
                    .hover(move |s| s.bg(hover))
                    .child(v_flex().flex_1().min_w_0().child(title).child(div().text_xs().text_color(muted).truncate().child(about)))
                    .when(origin == Origin::Own, |row| {
                        row.child(
                            Button::new(("content-delete", index))
                                .icon(gpui_kit::assets::IconName::Trash)
                                .ghost()
                                .xsmall()
                                .tooltip("Delete it")
                                .on_click(cx.listener(move |this, _, window, cx| this.delete_content(&delete_name, ext, window, cx))),
                        )
                    })
                    .on_click(cx.listener(move |this, event: &ClickEvent, window, cx| {
                        if event.click_count() >= 2 && origin == Origin::Own {
                            this.start_content_rename(&rename_name, window, cx);
                        } else {
                            this.open_content(&open_name, ext, window, cx);
                        }
                    })),
            );
        }
        list
    }

    /// The open item's editor, under the inspector.
    pub(crate) fn content_editor(&self, cx: &mut Context<Editor>) -> Option<AnyElement> {
        let item = self.content.open_item()?.clone();
        let theme = cx.theme();
        let (muted, border) = (theme.muted_foreground, theme.border);
        let links = self.links_to(&item.name);
        let header = h_flex()
            .justify_between()
            .child(
                v_flex()
                    .min_w_0()
                    .child(div().text_sm().font_weight(FontWeight::SEMIBOLD).truncate().child(item.name.clone()))
                    .child(div().text_xs().text_color(muted).child(format!("{} content{}", item.kind(), if links > 0 { format!(", {} frame{} here", links, if links == 1 { "" } else { "s" }) } else { String::new() }))),
            )
            .child(Button::new("close-content").icon(IconName::Close).ghost().xsmall().tooltip("Close it").on_click(cx.listener(|this, _, _, cx| {
                this.content.open = None;
                cx.notify();
            })));
        let mut section = v_flex().id("content-editor").gap_2().p_3().border_t_1().border_color(border).max_h(px(420.)).overflow_y_scroll().child(header);
        let (name, ext) = (item.name.clone(), item.ext);
        match (item.origin, item.is_text()) {
            (Origin::Own, true) => {
                let markdown = item.ext == "md";
                section = section.child(Textarea::new(&self.content.body).small()).child(
                    Checkbox::new("content-markdown").label("Marked up (Markdown)").checked(markdown).small().on_click(cx.listener(move |this, checked: &bool, window, cx| {
                        this.set_markdown(&name, *checked, window, cx);
                    })),
                );
            }
            (_, true) => {
                let text = std::fs::read_to_string(&item.path).unwrap_or_default();
                section = section.child(div().text_sm().whitespace_normal().child(text));
                section = match item.origin {
                    Origin::Library => section.child(div().text_xs().text_color(muted).child("The library's: journals share it.")).child(
                        h_flex().child(
                            Button::new("copy-content")
                                .label("Make the journal's own copy")
                                .small()
                                .outline()
                                .on_click(cx.listener(move |this, _, window, cx| this.copy_content(&name, ext, window, cx))),
                        ),
                    ),
                    _ => section.child(div().text_xs().text_color(muted).child(format!("Linked from {}: change it there.", item.path.display()))),
                };
            }
            (_, false) => {
                section = section.child(div().text_xs().text_color(muted).child("Illustrations take this as an input; journaledit doesn't change it."));
            }
        }
        Some(section.into_any_element())
    }

    /// The inspector's part for what a frame's text is: its own or an
    /// item's, its place in the item's thread, and whether it goes on from
    /// the frame before.
    pub(crate) fn link_section(&self, cx: &mut Context<Editor>) -> Option<AnyElement> {
        let body: TextBody = self.selected_text_body()?.clone();
        let id = self.selection.first()?.clone();
        let muted = cx.theme().muted_foreground;
        let mut part = v_flex().gap_2().child(gpui_kit::component::select::Select::new(&self.content.link).small());
        match &body.content {
            Some(name) => {
                let flow = body.flow;
                let (open_name, ext) = (name.clone(), self.content.text_item(name).map_or("txt", |i| i.ext));
                if let Some(note) = self.thread_note(&id) {
                    part = part.child(div().text_xs().text_color(muted).child(note));
                }
                part = part
                    .child(Checkbox::new("flow").label("Go on from the frame before").checked(flow).small().on_click(cx.listener(move |this, checked: &bool, _, cx| {
                        let checked = *checked;
                        this.edit_text(if checked { "Continue Thread" } else { "Start Over" }, cx, |t| t.flow = checked);
                    })))
                    .child(
                        h_flex().child(
                            Button::new("edit-content")
                                .label(format!("Edit {}", name))
                                .small()
                                .outline()
                                .on_click(cx.listener(move |this, _, window, cx| {
                                    this.left_tab = crate::objects::LeftTab::Content;
                                    this.open_content(&open_name, ext, window, cx);
                                })),
                        ),
                    );
            }
            None => {
                part = part.child(
                    h_flex().child(
                        Button::new("save-as-content")
                            .label("Save as content")
                            .small()
                            .outline()
                            .tooltip("Make its text a content item it shows, which other frames can go on with")
                            .on_click(cx.listener(|this, _, window, cx| this.save_as_content(window, cx))),
                    ),
                );
            }
        }
        Some(part.into_any_element())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    // gpui_kit's glob brings gpui's test macro; the built-in one is meant.
    use std::prelude::v1::test;

    #[test]
    fn names_are_made_and_checked() {
        assert_eq!(name_from("Lorem ipsum dolor"), "lorem_ipsum");
        assert_eq!(name_from("  — "), "text");
        assert!(good_name("moon-water_2"));
        assert!(!good_name("two words") && !good_name("") && !good_name("../up"));
    }
}
