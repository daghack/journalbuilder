//! Watching the journal's directory, the library's and the journal's
//! linked content, so a change made anywhere (by another editor, or the
//! app itself) redraws what it touches.

use std::path::{Path, PathBuf};

use notify::{Event, EventKind, RecommendedWatcher, RecursiveMode, Watcher};

use crate::worker::Changed;

/// The watchers, which stop when this is dropped.
pub struct Watch {
    _watchers: Vec<RecommendedWatcher>,
}

/// Watch the journal in `journal_dir`, the library in `library_dir` and
/// `links`, calling `changed` with what changed, as the worker reads it.
pub fn start(journal_dir: &Path, library_dir: &Path, links: &[PathBuf], changed: impl Fn(Vec<Changed>) + Send + Sync + Clone + 'static) -> Result<Watch, String> {
    let mut watchers = Vec::new();
    let roots: Vec<(PathBuf, bool)> = [(journal_dir.to_path_buf(), true), (library_dir.to_path_buf(), true)]
        .into_iter()
        .chain(links.iter().map(|link| (link.clone(), false)))
        .collect();
    for (root, files_by_name) in roots {
        if !root.exists() {
            continue;
        }
        let root = root.canonicalize().unwrap_or(root);
        let changed = changed.clone();
        let under = root.clone();
        let mut watcher = notify::recommended_watcher(move |event: notify::Result<Event>| {
            let Ok(event) = event else { return };
            if matches!(event.kind, EventKind::Access(_)) {
                return;
            }
            let found: Vec<Changed> = event.paths.iter().filter_map(|path| classify(&under, path, files_by_name)).collect();
            if !found.is_empty() {
                changed(found);
            }
        }).map_err(|e| format!("couldn't watch {}: {}", root.display(), e))?;
        let mode = if root.is_dir() { RecursiveMode::Recursive } else { RecursiveMode::NonRecursive };
        watcher.watch(&root, mode).map_err(|e| format!("couldn't watch {}: {}", root.display(), e))?;
        watchers.push(watcher);
    }
    Ok(Watch { _watchers: watchers })
}

/// What a change to `path`, under `root`, means: a file by its path from
/// `root` (for the journal and the library), or everything (the manifest,
/// linked content); nothing for what no run reads (renders, hidden and
/// temporary files).
fn classify(root: &Path, path: &Path, files_by_name: bool) -> Option<Changed> {
    // A removed file can't be canonicalised, but its directory can.
    let path = path.canonicalize().ok()
        .or_else(|| Some(path.parent()?.canonicalize().ok()?.join(path.file_name()?)))
        .unwrap_or_else(|| path.to_path_buf());
    let relative = path.strip_prefix(root).ok()?;
    let parts: Vec<String> = relative.components().map(|c| c.as_os_str().to_string_lossy().into_owned()).collect();
    if parts.iter().any(|part| part.starts_with('.') || part.ends_with('~') || part.ends_with("_output")) {
        return None;
    }
    if !files_by_name {
        return Some(Changed::Everything);
    }
    match parts.as_slice() {
        [file] if file == "journal.json" => Some(Changed::Everything),
        [dir, file] if !dir.is_empty() && !file.is_empty() => Some(Changed::File(format!("{}/{}", dir, file))),
        // Deeper (glyphset folders, images in folders): its directory's kind.
        [dir, ..] if parts.len() > 2 => Some(Changed::File(format!("{}/{}", dir, parts[1..].join("/")))),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn changes_are_named_as_runs_read_them() {
        let root = Path::new("/j");
        let file = |p: &str| classify(root, Path::new(p), true);
        assert_eq!(file("/j/styles/plain_hand.json"), Some(Changed::File("styles/plain_hand.json".into())));
        assert_eq!(file("/j/journal.json"), Some(Changed::Everything));
        assert_eq!(file("/j/.git/index"), None);
        assert_eq!(file("/j/edits/.showcase.json.tmp"), None);
        assert_eq!(file("/j/showcase_output/a.png"), None);
        assert_eq!(classify(root, Path::new("/j/notes.txt"), false), Some(Changed::Everything));
    }
}
