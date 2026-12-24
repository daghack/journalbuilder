//! Running entries' scripts side by side, each on a thread of its own, and
//! handing on what they made in the order they were asked for: a run says
//! and writes the same as if they'd run one after another.

use super::{panic_message, Args};
use scribe::journal::progress::Progress;
use scribe::journal::rhaientries::{FinishedPage, Journal, Resources};
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::path::{Path, PathBuf};
use std::sync::mpsc::{self, RecvTimeoutError, Sender};
use std::sync::Mutex;
use std::time::Duration;

/// A script to run: an entry's, or --run's.
pub struct Script {
    /// The entry's name, or for --run the file's, without its extension.
    pub name: String,
    pub path: PathBuf,
}

/// What a script made.
pub struct Built {
    /// Its pages to render: every one, or those asked for with --page.
    pub pages: Vec<FinishedPage>,
    /// Its answer key, with --answers, if it ran any chains.
    pub answers: Option<String>,
}

/// What a script's thread sends back as it goes.
enum News {
    Printed(String),
    Warning(String),
    Done(Result<Built, String>),
}

/// The stack of the threads scripts run on: plenty, as only what's used of
/// it takes memory.
const STACK: usize = 64 << 20;

/// How often to redraw the spinner while waiting for a script.
const SPIN_EVERY: Duration = Duration::from_millis(80);

/// Run `scripts` with the resources of the journal in `dir`, and hand each
/// in order to `render`, with what it made or what's wrong with it. As many
/// run at once as there are cores, while `render` is called on this thread.
/// What a script prints and warns of is said when its turn comes.
pub fn run_each(args: &Args, dir: &Path, scripts: &[Script], mut render: impl FnMut(&Script, Result<Built, String>)) {
    let threads = std::thread::available_parallelism().map_or(1, |n| n.get()).min(scripts.len());
    let (senders, receivers): (Vec<_>, Vec<_>) = scripts.iter().map(|_| mpsc::channel()).unzip();
    let to_run = Mutex::new(scripts.iter().zip(senders));
    // What a script made takes memory until it's rendered, so they run only
    // so far ahead of the rendering: each takes a turn to start, and one
    // rendered gives another its turn.
    let (turns, next_turn) = mpsc::channel();
    let next_turn = Mutex::new(next_turn);
    for _ in 0..2 * threads {
        turns.send(()).expect("the receiver is still here");
    }
    std::thread::scope(|scope| {
        // Dropped as this closure ends, however it does, which stops the
        // threads waiting for a turn.
        let turns = turns;
        for _ in 0..threads {
            std::thread::Builder::new().name("script".to_string()).stack_size(STACK).spawn_scoped(scope, || {
                while next_turn.lock().expect("no thread panics holding it").recv().is_ok() {
                    let Some((script, news)) = to_run.lock().expect("no thread panics holding it").next() else { break };
                    let built = catch_unwind(AssertUnwindSafe(|| build(args, dir, script, &news)))
                        .unwrap_or_else(|panic| Err(format!("{} crashed the build: {}", script.path.display(), panic_message(&*panic))));
                    // Nobody's listening only if the run's stopping.
                    let _ = news.send(News::Done(built));
                }
            }).expect("couldn't start a thread to run scripts on");
        }
        for (script, news) in scripts.iter().zip(receivers) {
            let mut running = Progress::new(&format!("Running {}", script.name), 0);
            let built = loop {
                match news.recv_timeout(SPIN_EVERY) {
                    Ok(News::Printed(text)) => {
                        running.finish();
                        println!("{}", text);
                    }
                    Ok(News::Warning(warning)) => {
                        running.finish();
                        eprintln!("warning: {}", warning);
                    }
                    Ok(News::Done(built)) => break built,
                    Err(RecvTimeoutError::Timeout) => running.tick(""),
                    Err(RecvTimeoutError::Disconnected) => unreachable!("a script's thread always says when it's done"),
                }
            };
            running.finish();
            render(script, built);
            let _ = turns.send(());
        }
    });
}

/// Run `script` in an engine of its own (entries share the journal's
/// resources, not code), for its pages to render.
fn build(args: &Args, dir: &Path, script: &Script, news: &Sender<News>) -> Result<Built, String> {
    let journal = Journal::open(dir)?;
    let mut engine = journal.engine(Resources::dir(&args.library_dir))?;
    let send = |kind: fn(String) -> News| {
        let news = news.clone();
        move |text: &str| { let _ = news.send(kind(text.to_string())); }
    };
    engine.on_print(send(News::Printed));
    engine.on_debug(send(News::Printed));
    engine.on_warn(send(News::Warning));
    let warn = send(News::Warning);

    let mut entry = if args.run.is_some() {
        let path = script.path.display();
        let source = std::fs::read_to_string(&script.path).map_err(|e| format!("couldn't read {}: {}", path, e))?;
        engine.build_entry(&source).map_err(|err| match err.line {
            Some(line) => format!("{}:{}: {}", path, line, err.message),
            None => format!("{}: {}", path, err.message),
        })?
    } else {
        journal.build_entry(&mut engine, &script.name)?
    };
    if let Some([x, y, w, h]) = args.crop {
        entry.crop(parry2d::math::Vec2::new(x, y), parry2d::math::Vec2::new(x + w, y + h));
    }
    // Characters drawn with the fallback glyph.
    if let Some(report) = engine.glyphsets().missing_glyph_report() {
        if args.strict_glyphs {
            return Err(format!("{} (failing because of --strict-glyphs)", report));
        }
        warn(&report);
    }
    if entry.page_count() == 0 && args.run.is_none() {
        return Err(format!("{} produced no pages; add them with journal_entry.add(page)", script.path.display()));
    }
    let empty = entry.empty_canvases();
    if !empty.is_empty() {
        warn(&format!("skipping {} empty canvas(es) in {}, with nothing drawn on them: {}", empty.len(), script.name, empty.join(", ")));
    }
    let only: Option<Vec<usize>> = match &args.pages {
        // --run's script needn't add any.
        Some(pages) if entry.page_count() > 0 => Some(pages.iter().map(|page| entry.page_index(page))
            .collect::<Result<_, _>>()
            .map_err(|err| format!("{} (in {})", err, script.name))?),
        _ => None,
    };
    Ok(Built {
        pages: entry.finished(only.as_deref()),
        answers: args.answers.then(|| engine.answers_markdown()).flatten(),
    })
}
