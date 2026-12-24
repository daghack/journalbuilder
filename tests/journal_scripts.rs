//! Evaluates every entry of every journal (without rendering) so API
//! changes that break a journal fail `cargo test`, instead of surfacing
//! minutes into a render.

use scribe::journal::rhaientries::{Journal, Resources};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicUsize, Ordering};

fn journals(dir: &str) -> Vec<PathBuf> {
    let mut journals: Vec<PathBuf> = std::fs::read_dir(dir)
        .unwrap_or_else(|e| panic!("Failed to read {}: {}", dir, e))
        .map(|entry| entry.expect("Failed to read directory entry").path())
        .filter(|path| path.join("journal.json").is_file())
        .collect();
    journals.sort();
    journals
}

fn check_journals(dirs: &[PathBuf]) {
    let mut failures = Vec::new();
    let mut entries = Vec::new();
    for dir in dirs {
        match Journal::open(dir) {
            Ok(journal) => entries.extend(journal.manifest.entries.iter().map(|name| (dir, name.clone()))),
            Err(err) => failures.push(err),
        }
    }
    // Side by side, as journalbuild runs them.
    let next = AtomicUsize::new(0);
    let threads = std::thread::available_parallelism().map_or(1, |n| n.get());
    let mut failed: Vec<(usize, String)> = std::thread::scope(|scope| {
        let threads: Vec<_> = (0..threads).map(|_| scope.spawn(|| {
            let mut failed = Vec::new();
            while let Some((i, (dir, name))) = Some(next.fetch_add(1, Ordering::Relaxed)).and_then(|i| Some((i, entries.get(i)?))) {
                if let Err(err) = check_entry(dir, name) {
                    failed.push((i, err));
                }
            }
            failed
        })).collect();
        threads.into_iter().flat_map(|thread| thread.join().expect("an entry crashed")).collect()
    });
    failed.sort();
    failures.extend(failed.into_iter().map(|(_, err)| err));
    assert!(failures.is_empty(), "journal entries failed:\n{}", failures.join("\n"));
}

/// What's wrong with entry `name` of the journal in `dir`, if anything is.
fn check_entry(dir: &Path, name: &str) -> Result<(), String> {
    let journal = Journal::open(dir)?;
    let failed = |err: String| format!("{}/{}: {}", journal.name(), name, err);
    let mut engine = journal.engine(Resources::library()).map_err(failed)?;
    match journal.build_entry(&mut engine, name).map_err(failed)?.page_count() {
        0 => Err(failed("produced no pages".to_string())),
        _ => Ok(()),
    }
}

#[test]
fn every_journal_entry_evaluates() {
    let journals: Vec<PathBuf> = scribe::journal::rhaientries::DEFAULT_JOURNALS_DIRS.iter().flat_map(|dir| journals(dir)).collect();
    assert!(!journals.is_empty(), "no journals found in journals/ or webapp/journals/");
    check_journals(&journals);
}

#[test]
fn smoke_fixture_evaluates() {
    let journals = journals(concat!(env!("CARGO_MANIFEST_DIR"), "/tests/smoke_journals"));
    assert!(!journals.is_empty(), "smoke fixture missing from tests/smoke_journals/");
    check_journals(&journals);
}
