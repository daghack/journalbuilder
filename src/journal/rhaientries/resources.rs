//! A journal's resources: its lock, helper, layout, illustration, chain
//! and lib scripts, text styles, brushes, glyphsets and content, each kind in a directory of its
//! own, in front of the built-in library's (`webapp/library/`), which has
//! the same directories. A journal's file stands in for a library file of
//! the same name.
//!
//! ```text
//! locks/NAME.rhai          lock types: ciphers and puzzles
//! helpers/NAME.rhai        helper types: lock files that transform data
//! layouts/NAME.rhai        page layouts, for layout(name)
//! illustrations/NAME.rhai  what chains draw their values with
//! chains/NAME.rhai         locks wired together, for chain(name)
//! styles/NAME.json         text styles, for text_style(name)
//! brushes/NAME.yaml        Darkly brushes, in Darkly's own format, for brush styles
//! lib/NAME.rhai            helpers any script imports: import "lib/NAME"
//! glyphsets/NAME.json      glyphsets, for glyphset(name)
//! symbolsets/NAME.json     simple symbol sets, for symbol_set(name)
//! symbolsets/NAME.rhai     scripted symbol sets, for symbol_set(name)
//! content/NAME.txt         plain text, for content(name)
//! content/NAME.md          marked-up text, for content(name)
//! content/NAME.json        symbols, #{ base, symbols }, for content(name)
//! content/NAME.graph       a graph of places and ways, for content(name)
//! images/NAME.png          pictures, for image(name)
//! images/NAME.jpg          pictures, for image(name)
//! ```
//!
//! Pictures are read as text like the rest, as data URLs
//! (`data:image/png;base64,...`), which is how the web editor and the
//! compiled-in library hold them; `Sources::read_bytes` gives their bytes.

use super::sources::Sources;
use crate::journal::fonts::FontBook;
use std::cell::RefCell;
use std::collections::BTreeSet;
use std::path::{Path, PathBuf};
use std::rc::Rc;

/// The built-in library's directory. Resolved at build time, so it's found
/// whatever directory journalbuild (or a test) runs from.
pub const DEFAULT_LIBRARY_DIR: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/webapp/library");

/// The repository's journals.
pub const DEFAULT_JOURNALS_DIR: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/journals");

/// The journal built into the web editor: the showcase.
pub const BUILT_IN_JOURNALS_DIR: &str = concat!(env!("CARGO_MANIFEST_DIR"), "/webapp/journals");

/// Where journals are found by name, in order.
pub const DEFAULT_JOURNALS_DIRS: [&str; 2] = [DEFAULT_JOURNALS_DIR, BUILT_IN_JOURNALS_DIR];

/// Every kind of resource: its directory, and its files' extension.
pub const KINDS: [(&str, &str); 17] = [
    ("locks", "rhai"),
    ("helpers", "rhai"),
    ("layouts", "rhai"),
    ("illustrations", "rhai"),
    ("chains", "rhai"),
    ("styles", "json"),
    ("brushes", "yaml"),
    ("lib", "rhai"),
    ("glyphsets", "json"),
    ("symbolsets", "json"),
    ("symbolsets", "rhai"),
    ("content", "txt"),
    ("content", "md"),
    ("content", "json"),
    ("content", "graph"),
    ("images", "png"),
    ("images", "jpg"),
];

/// A journal's resources, each kind in front of the library's.
#[derive(Clone, Debug)]
pub struct Resources {
    pub locks: Sources,
    /// Helper types: lock files that transform data rather than lock it.
    pub helpers: Sources,
    pub layouts: Sources,
    pub illustrations: Sources,
    pub chains: Sources,
    pub styles: Sources,
    /// Darkly brushes: their node graphs, as Darkly keeps them.
    pub brushes: Sources,
    pub lib: Sources,
    pub glyphsets: Sources,
    /// Symbol sets: a glyphset's glyphs as the symbols of a lock, each
    /// drawn in a style (`symbolsets/NAME.json`) or by a script
    /// (`symbolsets/NAME.rhai`).
    pub symbol_set_data: Sources,
    pub symbol_set_scripts: Sources,
    /// Content: plain text, marked-up text, symbols and graphs.
    pub text: Sources,
    pub markdown: Sources,
    pub symbols: Sources,
    pub graphs: Sources,
    /// Pictures: PNGs and JPEGs.
    pub png_images: Sources,
    pub jpg_images: Sources,
    /// The journal's colours by name, from its manifest's `palette`, for
    /// `palette(name)`.
    pub palette: std::rc::Rc<std::collections::BTreeMap<String, String>>,
    /// What the journal's pages are drawn on, those that don't say, from
    /// its manifest's `paper`.
    pub paper: Option<crate::journal::parchment::Paper>,
}

impl Resources {
    /// The resources in the directories under `root`; a directory that
    /// isn't there has none.
    pub fn dir(root: impl AsRef<Path>) -> Self {
        let root = root.as_ref();
        Self::from_kinds(|kind, ext| Sources::dir(root.join(kind)).with_ext(ext))
    }

    /// The built-in library, from `webapp/library/`.
    pub fn library() -> Self {
        Self::dir(DEFAULT_LIBRARY_DIR)
    }

    /// The built-in library, compiled in, for builds with no files to read.
    #[cfg(feature = "embedded-assets")]
    pub fn embedded() -> Self {
        Self::from_kinds(|kind, ext| embedded::sources(kind, ext))
    }

    /// No resources: a journal with none of its own over nothing.
    pub fn none() -> Self {
        Self::from_kinds(|kind, ext| Sources::none(kind).with_ext(ext))
    }

    fn from_kinds(sources: impl Fn(&str, &'static str) -> Sources) -> Self {
        Resources {
            locks: sources("locks", "rhai"),
            helpers: sources("helpers", "rhai"),
            layouts: sources("layouts", "rhai"),
            illustrations: sources("illustrations", "rhai"),
            chains: sources("chains", "rhai"),
            styles: sources("styles", "json"),
            brushes: sources("brushes", "yaml"),
            lib: sources("lib", "rhai"),
            glyphsets: sources("glyphsets", "json"),
            symbol_set_data: sources("symbolsets", "json"),
            symbol_set_scripts: sources("symbolsets", "rhai"),
            text: sources("content", "txt"),
            markdown: sources("content", "md"),
            symbols: sources("content", "json"),
            graphs: sources("content", "graph"),
            png_images: sources("images", "png"),
            jpg_images: sources("images", "jpg"),
            palette: Default::default(),
            paper: None,
        }
    }

    /// These resources in front of `under`'s, kind by kind.
    pub fn over(self, under: Resources) -> Self {
        Resources {
            locks: self.locks.over(under.locks),
            helpers: self.helpers.over(under.helpers),
            layouts: self.layouts.over(under.layouts),
            illustrations: self.illustrations.over(under.illustrations),
            chains: self.chains.over(under.chains),
            styles: self.styles.over(under.styles),
            brushes: self.brushes.over(under.brushes),
            lib: self.lib.over(under.lib),
            glyphsets: self.glyphsets.over(under.glyphsets),
            symbol_set_data: self.symbol_set_data.over(under.symbol_set_data),
            symbol_set_scripts: self.symbol_set_scripts.over(under.symbol_set_scripts),
            text: self.text.over(under.text),
            markdown: self.markdown.over(under.markdown),
            symbols: self.symbols.over(under.symbols),
            graphs: self.graphs.over(under.graphs),
            png_images: self.png_images.over(under.png_images),
            jpg_images: self.jpg_images.over(under.jpg_images),
            palette: {
                let mut palette = (*under.palette).clone();
                palette.extend(self.palette.iter().map(|(k, v)| (k.clone(), v.clone())));
                std::rc::Rc::new(palette)
            },
            paper: self.paper.or(under.paper),
        }
    }

    /// These resources with the journal's pages on `paper`, those that
    /// don't say.
    pub fn with_paper(mut self, paper: Option<crate::journal::parchment::Paper>) -> Self {
        self.paper = paper;
        self
    }

    /// These resources with `palette`'s colours.
    pub fn with_palette(mut self, palette: &std::collections::BTreeMap<String, String>) -> Self {
        self.palette = std::rc::Rc::new(palette.clone());
        self
    }

    /// These resources with linked content in front of their content: each
    /// of `links` a folder, whose content files (`.txt`, `.md`, `.json`,
    /// `.graph`) directly inside it are content, or one content file, named
    /// by its stem; earlier links in front of later ones. They're read when
    /// asked for, as the rest are, so a change to one is seen at the next
    /// read. A link that isn't there has none.
    pub fn with_linked_content(mut self, links: &[PathBuf]) -> Self {
        for link in links.iter().rev() {
            for (sources, ext) in [(&mut self.text, "txt"), (&mut self.markdown, "md"), (&mut self.symbols, "json"), (&mut self.graphs, "graph")] {
                if let Some(linked) = linked_sources(link, ext) {
                    let under = std::mem::replace(sources, Sources::none("content"));
                    *sources = linked.over(under);
                }
            }
        }
        self
    }

    /// These resources, noting each file of theirs read (not those they're
    /// in front of): see `Used`.
    pub fn recording(self) -> (Resources, Used) {
        let mut used = Used::default();
        let mut record = |sources: Sources| {
            let names: Rc<RefCell<BTreeSet<String>>> = Rc::default();
            let (kind, ext) = (sources.root().display().to_string(), sources.ext());
            used.0.push((kind, ext, names.clone()));
            sources.recording(names)
        };
        let resources = Resources {
            locks: record(self.locks),
            helpers: record(self.helpers),
            layouts: record(self.layouts),
            illustrations: record(self.illustrations),
            chains: record(self.chains),
            styles: record(self.styles),
            brushes: record(self.brushes),
            lib: record(self.lib),
            glyphsets: record(self.glyphsets),
            symbol_set_data: record(self.symbol_set_data),
            symbol_set_scripts: record(self.symbol_set_scripts),
            text: record(self.text),
            markdown: record(self.markdown),
            symbols: record(self.symbols),
            graphs: record(self.graphs),
            png_images: record(self.png_images),
            jpg_images: record(self.jpg_images),
            palette: self.palette,
            paper: self.paper,
        };
        (resources, used)
    }

    /// Every kind's files, in `KINDS`' order, with their directory's name.
    pub fn kinds(&self) -> [(&'static str, &Sources); 17] {
        [
            ("locks", &self.locks),
            ("helpers", &self.helpers),
            ("layouts", &self.layouts),
            ("illustrations", &self.illustrations),
            ("chains", &self.chains),
            ("styles", &self.styles),
            ("brushes", &self.brushes),
            ("lib", &self.lib),
            ("glyphsets", &self.glyphsets),
            ("symbolsets", &self.symbol_set_data),
            ("symbolsets", &self.symbol_set_scripts),
            ("content", &self.text),
            ("content", &self.markdown),
            ("content", &self.symbols),
            ("content", &self.graphs),
            ("images", &self.png_images),
            ("images", &self.jpg_images),
        ]
    }

    /// The files of these' own that stand in for library files of the
    /// same name, as paths from the journal: `illustrations/eye.rhai`.
    pub fn overrides(&self) -> Vec<String> {
        let mut found = Vec::new();
        for (kind, sources) in self.kinds() {
            for name in sources.own_names().unwrap_or_default() {
                if sources.overrides(&name) {
                    found.push(format!("{}/{}.{}", kind, name, sources.ext()));
                }
            }
        }
        found
    }

    /// The content called `name`'s files: where there's more than one
    /// (`lorem.txt` and `lorem.md`), content(name) is ambiguous.
    pub fn content_kinds(&self, name: &str) -> Vec<&'static str> {
        [(&self.text, "txt"), (&self.markdown, "md"), (&self.symbols, "json"), (&self.graphs, "graph")].into_iter()
            .filter(|(sources, _)| sources.has(name))
            .map(|(_, ext)| ext)
            .collect()
    }

    /// The picture called `name`'s files, by extension: where there's
    /// more than one (`sky.png` and `sky.jpg`), image(name) is ambiguous.
    pub fn image_files(&self, name: &str) -> Vec<&Sources> {
        [&self.png_images, &self.jpg_images].into_iter().filter(|sources| sources.has(name)).collect()
    }

    /// Every content name, sorted.
    pub fn content_names(&self) -> Vec<String> {
        let mut names: Vec<String> = [&self.text, &self.markdown, &self.symbols, &self.graphs].into_iter()
            .flat_map(|sources| sources.names().unwrap_or_default())
            .collect();
        names.sort();
        names.dedup();
        names
    }

    /// Every glyphset, the library's and these' own, as one glyphset file:
    /// `{ "NAME": <that file's glyphset>, ... }`.
    pub fn glyphsets_json(&self) -> Result<String, String> {
        let names = self.glyphsets.names()
            .map_err(|e| format!("couldn't read the glyphsets directory {}: {}", self.glyphsets.root().display(), e))?;
        let mut merged = String::from("{");
        for (i, name) in names.iter().enumerate() {
            let text = self.glyphsets.read(name)
                .map_err(|e| format!("{}: {}", self.glyphsets.path(name).display(), e))?;
            merged.push_str(if i == 0 { "\n" } else { ",\n" });
            merged.push_str(&format!("{:?}: {}", name, text.trim()));
        }
        merged.push_str("\n}\n");
        Ok(merged)
    }

    /// Every glyphset, loaded.
    pub fn glyphset_book(&self) -> Result<FontBook, String> {
        // Every glyphset is loaded, so reading them says nothing of which a
        // journal uses: the book notes that as they're looked up.
        let glyphsets = self.glyphsets.unrecorded();
        let names = glyphsets.names()
            .map_err(|e| format!("couldn't read the glyphsets directory {}: {}", glyphsets.root().display(), e))?;
        let files = names.into_iter().map(|name| {
            let path = glyphsets.path(&name);
            let text = glyphsets.read(&name).map_err(|e| format!("{}: {}", path.display(), e))?;
            Ok((name, path.display().to_string(), text))
        }).collect::<Result<Vec<_>, String>>()?;
        FontBook::from_files(files)
    }
}

/// The content extensions a link can name a file of.
pub const CONTENT_EXTS: [&str; 4] = ["txt", "md", "json", "graph"];

/// Whether `link` names one content file (by its extension) rather than a
/// folder of them.
pub fn links_a_file(link: &Path) -> bool {
    !link.is_dir() && link.extension().is_some_and(|ext| CONTENT_EXTS.iter().any(|e| ext == *e))
}

/// A link's content files with extension `ext`: a folder's, or the one
/// file it names, if it's of that extension.
fn linked_sources(link: &Path, ext: &'static str) -> Option<Sources> {
    if !links_a_file(link) {
        return Some(Sources::dir(link).with_ext(ext));
    }
    if link.extension().is_some_and(|e| e == ext) {
        let stem = link.file_stem()?.to_string_lossy().into_owned();
        return Some(Sources::dir(link.parent().unwrap_or(Path::new("."))).with_ext(ext).only(&stem));
    }
    None
}

/// The files of resources read since `Resources::recording` made them,
/// kind by kind, for an export to bundle the library files a journal uses.
#[derive(Default)]
pub struct Used(Vec<(String, &'static str, Rc<RefCell<BTreeSet<String>>>)>);

impl Used {
    /// Every file read, as paths from the resources' root
    /// (`locks/shift_cipher.rhai`), and the glyphsets `book` looked up that
    /// `glyphsets` has of its own.
    pub fn paths(&self, book: Option<(&FontBook, &Sources)>) -> BTreeSet<String> {
        let mut paths: BTreeSet<String> = self.0.iter()
            .flat_map(|(kind, ext, names)| {
                let kind = Path::new(kind).file_name().map_or(kind.clone(), |k| k.to_string_lossy().into_owned());
                names.borrow().iter().map(|name| format!("{}/{}.{}", kind, name, ext)).collect::<Vec<_>>()
            })
            .collect();
        if let Some((book, glyphsets)) = book {
            paths.extend(book.used().into_iter().filter(|name| glyphsets.has_own(name)).map(|name| format!("glyphsets/{}.json", name)));
        }
        paths
    }
}

/// The library's files, compiled in.
#[cfg(feature = "embedded-assets")]
pub mod embedded {
    use super::Sources;

    include!(concat!(env!("OUT_DIR"), "/embedded_library.rs"));

    /// The library's files of kind `kind` with extension `ext`, as if in
    /// `kind/`.
    pub fn sources(kind: &str, ext: &'static str) -> Sources {
        let files = LIBRARY.iter().find(|(k, e, _)| *k == kind && *e == ext).map_or(&[][..], |(_, _, files)| *files);
        Sources::embedded(kind.to_string(), files).with_ext(ext)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_journal_stands_in_front_of_the_library() {
        let dir = std::env::temp_dir().join(format!("scribe-resources-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(dir.join("illustrations")).unwrap();
        std::fs::create_dir_all(dir.join("content")).unwrap();
        std::fs::write(dir.join("illustrations/eye.rhai"), "// mine").unwrap();
        std::fs::write(dir.join("content/note.txt"), "a note").unwrap();
        std::fs::write(dir.join("content/note.md"), "a *note*").unwrap();
        let resources = Resources::dir(&dir).over(Resources::library());
        assert_eq!(resources.overrides(), ["illustrations/eye.rhai"]);
        assert_eq!(resources.illustrations.read("eye").unwrap(), "// mine");
        assert!(resources.locks.has("shift_cipher"));
        assert!(resources.lib.has("permutations"));
        assert_eq!(resources.content_kinds("note"), ["txt", "md"]);
        assert!(resources.content_names().contains(&"note".to_string()));
        let book = resources.glyphset_book().unwrap();
        assert!(book.names().contains(&"plain".to_string()));
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn reads_of_the_library_are_noted() {
        let (library, used) = Resources::library().recording();
        let mut journal = Resources::none();
        journal.illustrations = journal.illustrations.with_overlay([("eye".to_string(), "// mine".to_string())]);
        let resources = journal.over(library);
        let book = resources.glyphset_book().unwrap();
        resources.locks.read("shift_cipher").unwrap();
        resources.illustrations.read("eye").unwrap();
        book.font("copper");
        let paths = used.paths(Some((&book, &Resources::library().glyphsets)));
        let paths: Vec<&str> = paths.iter().map(String::as_str).collect();
        assert_eq!(paths, ["glyphsets/copper.json", "glyphsets/loche_upper.json", "locks/shift_cipher.rhai"]);
    }

    /// The compiled-in library is the library on disk.
    #[cfg(feature = "embedded-assets")]
    #[test]
    fn the_embedded_library_is_the_library() {
        let (disk, compiled) = (Resources::library(), Resources::embedded());
        for ((kind, disk), (_, compiled)) in disk.kinds().into_iter().zip(compiled.kinds()) {
            let names = disk.names().unwrap();
            assert_eq!(names, compiled.names().unwrap(), "{}", kind);
            for name in names {
                assert_eq!(disk.read(&name).unwrap(), compiled.read(&name).unwrap(), "{}/{}", kind, name);
            }
        }
        assert!(compiled.lib.has("permutations"));
    }
}
