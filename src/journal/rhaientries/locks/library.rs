//! Lock types written in rhai, one file per type: `locks/<type>.rhai`, a
//! journal's over the library's (see resources.rs). Lock files run in an
//! engine of their own and work with plain rhai values;
//! webapp/library/locks/README.md describes what a lock file defines.
//! Helpers they share live in `lib/`, for `import "lib/<name>"`. A
//! composite lock file wires other lock types together instead (`chain`).
//! Chain files, `chains/<name>.rhai`, wire lock types together for
//! journals to use with `chain(name)` (`chain_file`).

mod chain;
mod chain_file;
mod inspect;
mod sources;

pub use sources::{parse_sources, SourceKind, SourceSpec, SOURCE_PORT};

pub use inspect::{from_json, to_json, value_from_test, value_view, OptionInfo, Ports, RunResult, TypeInfo, ValueView};

use super::parse_type;
use crate::lockbuilder::{base_n_symbols, symbols_to_string, InfoVar, InfoVarSet, InfoVarType, InfoVarTypeSet, Lock};
use super::super::resources::Resources;
use super::super::sources::Sources;
use rhai::{Array, Dynamic, Engine, EvalAltResult, FuncArgs, Map, Scope, AST};
use std::cell::RefCell;
use std::collections::{BTreeMap, HashMap};
use std::error::Error;
use std::path::Path;
use std::rc::Rc;
use chain::Chain;

type RhaiResult<T> = Result<T, Box<EvalAltResult>>;

/// The functions every lock file defines: name, parameter count, and how
/// errors show it.
const REQUIRED_FNS: &[(&str, usize, &str)] = &[
    ("options", 0, "options()"),
    ("inputs", 1, "inputs(o)"),
    ("outputs", 1, "outputs(o)"),
    ("lock", 2, "lock(o, inputs)"),
    ("unlock", 2, "unlock(o, outputs)"),
];

/// The functions a composite lock file defines in their place.
const CHAIN_FNS: &[(&str, usize, &str)] = &[
    ("options", 0, "options()"),
    ("chain", 1, "chain(o)"),
];

/// What a deduction lock file may define besides: the answers its outputs
/// leave open, and how a reader finds the one.
const DEDUCTION_FNS: &[(&str, usize, &str)] = &[
    ("candidates", 2, "candidates(o, outputs)"),
    ("solution", 3, "solution(o, inputs, outputs)"),
];

/// Each lock type's name, with its example count or its first failure.
pub type ExampleResults = Vec<(String, Result<usize, String>)>;

/// The lock types in a directory of lock files, and the helper types in a
/// directory of their own, each loaded when first used.
pub struct LockLibrary {
    sources: Sources,
    /// Helper types: lock files that transform data (`split_symbols`),
    /// found by name as lock types are, after them.
    helpers: Sources,
    /// The chain files, run in the same engine.
    chains: Sources,
    /// The content, styles, glyphsets and layouts chain files' sources
    /// draw on; none without `new`'s resources.
    resources: Option<Resources>,
    engine: Engine,
    types: RefCell<HashMap<String, Rc<LockType>>>,
    chain_files: RefCell<HashMap<String, Rc<LockType>>>,
    /// The composite types being built, outermost first, to catch one
    /// that includes itself.
    building: RefCell<Vec<String>>,
}

/// A loaded lock file.
struct LockType {
    name: String,
    file: String,
    ast: AST,
    /// The options it declares, by name.
    options: BTreeMap<String, OptionSpec>,
    /// Whether it's a composite lock file, defining `chain(o)`.
    composite: bool,
}

/// An option as options() declares it, with `integer()`, `string("x")`,
/// `one_of([...])` and so on: its type, and its default if it has one.
#[derive(Clone, Debug)]
pub struct OptionSpec {
    kind: OptionKind,
    default: Option<Dynamic>,
}

#[derive(Clone, Debug)]
enum OptionKind {
    Int,
    Number,
    String,
    Bool,
    Array,
    OneOf(Array),
}

impl OptionKind {
    fn describe(&self) -> String {
        match self {
            OptionKind::Int => "an integer".to_string(),
            OptionKind::Number => "a number".to_string(),
            OptionKind::String => "a string".to_string(),
            OptionKind::Bool => "a bool".to_string(),
            OptionKind::Array => "an array".to_string(),
            OptionKind::OneOf(choices) => {
                let choices: Vec<String> = choices.iter().map(|choice| format!("{:?}", choice)).collect();
                format!("one of {}", choices.join(", "))
            }
        }
    }

    /// `value` as an option of this kind (an integer is fine for a number),
    /// or None if it isn't one.
    fn accept(&self, value: Dynamic) -> Option<Dynamic> {
        let ok = match self {
            OptionKind::Int => value.is_int(),
            OptionKind::Number if value.is_int() => return Some(Dynamic::from_float(value.as_int().ok()? as rhai::FLOAT)),
            OptionKind::Number => value.is_float(),
            OptionKind::String => value.is_string(),
            OptionKind::Bool => value.is_bool(),
            OptionKind::Array => value.is_array(),
            OptionKind::OneOf(choices) => choices.iter().any(|choice| same_value(choice, &value)),
        };
        ok.then_some(value)
    }

    /// What was given instead, for error messages.
    fn describe_value(&self, value: &Dynamic) -> String {
        match self {
            OptionKind::OneOf(_) => format!("{:?}", value),
            _ => describe(value.type_name()),
        }
    }
}

/// The `given` options, each `declared` and of its declared type, with
/// defaults for those not given.
fn check_options(declared: &BTreeMap<String, OptionSpec>, given: Map) -> Result<Map, String> {
    if let Some(unknown) = given.keys().find(|name| !declared.contains_key(name.as_str())) {
        let known = match declared.len() {
            0 => "it takes no options".to_string(),
            _ => {
                let options: Vec<String> = declared.iter()
                    .map(|(name, spec)| format!("{} ({})", name, spec.kind.describe()))
                    .collect();
                format!("options are {}", options.join(", "))
            }
        };
        return Err(format!("unknown option '{}'; {}", unknown, known));
    }
    let mut options = Map::new();
    for (name, spec) in declared {
        let value = match given.get(name.as_str()) {
            None => spec.default.clone()
                .ok_or_else(|| format!("missing option '{}' ({})", name, spec.kind.describe()))?,
            Some(value) => spec.kind.accept(value.clone()).ok_or_else(|| format!(
                "option '{}' should be {}, got {}", name, spec.kind.describe(), spec.kind.describe_value(value),
            ))?,
        };
        options.insert(name.into(), value);
    }
    Ok(options)
}

fn option_spec(function: &str, kind: OptionKind, default: Option<Dynamic>) -> RhaiResult<OptionSpec> {
    let default = match default {
        None => None,
        Some(value) => Some(kind.accept(value.clone()).ok_or_else(|| {
            format!("{}(): the default should be {}, got {}", function, kind.describe(), kind.describe_value(&value))
        })?),
    };
    Ok(OptionSpec { kind, default })
}

impl LockType {
    fn defines(&self, function: &str, params: usize) -> bool {
        self.ast.iter_functions().any(|f| f.name == function && f.params.len() == params)
    }
}

/// An error from a lock file's function, with where it happened: in the
/// lock file, or in a helper it imported.
struct ScriptError {
    message: String,
    file: Option<String>,
    line: Option<usize>,
}

impl ScriptError {
    /// "file, line N", the file being `lock_file` unless the error happened
    /// elsewhere.
    fn place(&self, lock_file: &str) -> String {
        let file = self.file.as_deref().unwrap_or(lock_file);
        match self.line {
            Some(line) => format!("{}, line {}", file, line),
            None => file.to_string(),
        }
    }

    /// "file, line N: message".
    fn located(&self, lock_file: &str) -> String {
        format!("{}: {}", self.place(lock_file), self.message)
    }
}

impl LockLibrary {
    /// The lock types, helper types and chain files in `resources`, with
    /// the functions they import from its `lib`.
    pub fn new(resources: &Resources) -> Self {
        let mut library = Self::with_sources(resources.locks.clone(), resources.lib.clone())
            .with_helpers(resources.helpers.clone())
            .with_chains(resources.chains.clone());
        library.resources = Some(resources.clone());
        library
    }

    /// The lock types in `sources`, with the functions they import from
    /// `lib`, and no helper types or chain files.
    pub fn with_sources(sources: Sources, lib: Sources) -> Self {
        LockLibrary {
            engine: lock_engine(&lib),
            sources,
            helpers: Sources::none("helpers"),
            chains: Sources::embedded("chains", &[]),
            resources: None,
            types: RefCell::default(),
            chain_files: RefCell::default(),
            building: RefCell::default(),
        }
    }

    /// The library with the helper types in `helpers`.
    pub fn with_helpers(mut self, helpers: Sources) -> Self {
        self.helpers = helpers;
        self.types = RefCell::default();
        self
    }

    /// The library with the chain files in `chains`.
    pub fn with_chains(mut self, chains: Sources) -> Self {
        self.chains = chains;
        self.chain_files = RefCell::default();
        self
    }

    /// The lock and helper types, sorted.
    pub fn available(&self) -> Result<Vec<String>, String> {
        let mut names = Vec::new();
        for sources in [&self.sources, &self.helpers] {
            names.extend(sources.names()
                .map_err(|e| format!("couldn't read the lock directory {}: {}", sources.root().display(), e))?);
        }
        names.sort();
        names.dedup();
        Ok(names.into_iter().filter(|name| valid_type_name(name)).collect())
    }

    /// Whether there's a lock or helper file for `type_name`.
    pub fn has(&self, type_name: &str) -> bool {
        valid_type_name(type_name) && (self.sources.has(type_name) || self.helpers.has(type_name))
    }

    /// Whether `type_name` is a helper type: one in the helpers' directory
    /// and not the locks'.
    pub fn is_helper(&self, type_name: &str) -> bool {
        !self.sources.has(type_name) && self.helpers.has(type_name)
    }

    /// The directory `type_name`'s file is in: the locks', or else the
    /// helpers'.
    fn sources_of(&self, type_name: &str) -> &Sources {
        if self.is_helper(type_name) { &self.helpers } else { &self.sources }
    }

    /// A lock of type `type_name`, called `name` in error messages, with
    /// `options` checked against the ones the type declares.
    pub fn build(self: &Rc<Self>, name: &str, type_name: &str, options: Map) -> Result<RhaiLock, String> {
        let lock_type = self.lock_type(type_name)?;
        let mut lock = RhaiLock {
            library: self.clone(),
            lock_type,
            name: name.to_string(),
            options: Map::new(),
            inputs: InfoVarTypeSet::new(),
            outputs: InfoVarTypeSet::new(),
            chain: None,
        };
        lock.options = lock.checked_options(options)?;
        if lock.lock_type.defines("check", 1) {
            let _ = lock.call("check", (lock.options.clone(),))?;
        }
        if lock.lock_type.composite {
            let (chain, inputs, outputs) = self.build_chain(&lock)?;
            lock.chain = Some(chain);
            lock.inputs = inputs;
            lock.outputs = outputs;
        } else {
            lock.inputs = lock.types("inputs")?;
            lock.outputs = lock.types("outputs")?;
        }
        Ok(lock)
    }

    /// The chain a composite lock's `chain(o)` describes, with its inputs
    /// and outputs.
    fn build_chain(self: &Rc<Self>, lock: &RhaiLock) -> Result<(Chain, InfoVarTypeSet, InfoVarTypeSet), String> {
        let type_name = &lock.lock_type.name;
        if let Some(start) = self.building.borrow().iter().position(|t| t == type_name) {
            let mut path: Vec<String> = self.building.borrow()[start..].to_vec();
            path.push(type_name.clone());
            return Err(lock.error(format!("lock type '{}' includes itself: {}", type_name, path.join(" → "))));
        }
        self.building.borrow_mut().push(type_name.clone());
        let built = lock.call("chain", (lock.options.clone(),))
            .and_then(|spec| Chain::build(self, &lock.name, spec).map_err(|e| lock.error(format!("chain(o): {}", e))));
        self.building.borrow_mut().pop();
        built
    }

    /// Run every lock file's examples (see `check_examples`).
    pub fn check_all(self: &Rc<Self>) -> Result<ExampleResults, String> {
        Ok(self.available()?.into_iter()
            .map(|name| {
                let result = self.check_examples(&name);
                (name, result)
            })
            .collect())
    }

    /// Run a lock type's examples through lock and then unlock, returning
    /// how many there are. Each must give its inputs back and produce any
    /// `outputs` it pins, or, if it names an `error`, fail with that.
    pub fn check_examples(self: &Rc<Self>, type_name: &str) -> Result<usize, String> {
        let lock_type = self.lock_type(type_name)?;
        if !lock_type.defines("examples", 0) {
            return Ok(0);
        }
        let examples = self.call(&lock_type, "examples", ())
            .map_err(|e| e.located(&lock_type.file))?
            .try_cast::<Array>()
            .ok_or_else(|| format!("{}: examples() must return an array of examples", lock_type.file))?;
        for (n, example) in examples.iter().enumerate() {
            let example = example.clone().try_cast::<Map>()
                .ok_or_else(|| format!("example {}: must be a map, #{{ options, inputs, outputs, error }}", n))?;
            let expected_error = match example.get("error") {
                None => None,
                Some(error) => Some(error.clone().into_string().map_err(|_| format!("example {}: error must be a string", n))?),
            };
            match (self.run_example(type_name, &example), expected_error) {
                (Ok(()), None) => {}
                (Err(e), Some(expected)) if e.contains(&expected) => {}
                (Err(e), None) => return Err(format!("example {}: {}", n, e)),
                (Err(e), Some(expected)) => {
                    return Err(format!("example {}: expected an error containing '{}', got: {}", n, expected, e));
                }
                (Ok(()), Some(expected)) => {
                    return Err(format!("example {}: expected an error containing '{}', but it worked", n, expected));
                }
            }
        }
        Ok(examples.len())
    }

    fn run_example(self: &Rc<Self>, type_name: &str, example: &Map) -> Result<(), String> {
        const KEYS: [&str; 4] = ["options", "inputs", "outputs", "error"];
        if let Some(unknown) = example.keys().find(|key| !KEYS.contains(&key.as_str())) {
            return Err(format!("unknown key '{}'; examples take {}", unknown, KEYS.join(", ")));
        }
        let map = |key: &str| -> Result<Map, String> {
            match example.get(key) {
                None => Ok(Map::new()),
                Some(value) => value.clone().try_cast::<Map>().ok_or_else(|| format!("{} must be a map", key)),
            }
        };
        let lock = self.build(type_name, type_name, map("options")?)?;

        let given = map("inputs")?;
        if let Some(unknown) = given.keys().find(|name| !lock.inputs.contains_key(name.as_str())) {
            return Err(format!("inputs has '{}', which isn't an input of {}", unknown, type_name));
        }
        let mut inputs = InfoVarSet::new();
        for name in sorted(lock.inputs.keys()) {
            let value = given.get(name.as_str()).ok_or_else(|| format!("inputs lacks '{}'", name))?;
            let var = from_script(value.clone(), &lock.inputs[name])
                .map_err(|e| format!("input '{}': {}", name, e))?;
            inputs.insert(name.clone(), var);
        }

        let outputs = lock.lock_info(&inputs).map_err(|e| e.to_string())?;
        if let Some(solution) = lock.solution(&inputs, &outputs) {
            solution.map_err(|e| e.to_string())?;
        }
        for (name, expected) in map("outputs")? {
            let var = outputs.get(name.as_str())
                .ok_or_else(|| format!("outputs has '{}', which isn't an output of {}", name, type_name))?;
            if !same_value(&var.data, &expected) {
                return Err(format!("output '{}' is {}, not {}", name, show(&var.data, &var.var_type), show(&expected, &var.var_type)));
            }
        }

        let recovered = lock.unlock_info(&outputs).map_err(|e| e.to_string())?;
        for name in sorted(inputs.keys()) {
            let (given, back) = (&inputs[name], &recovered[name]);
            if !same_value(&back.data, &given.data) {
                let var_type = &given.var_type;
                return Err(format!("unlocking gave back '{}' as {}, not {}", name, show(&back.data, var_type), show(&given.data, var_type)));
            }
        }
        Ok(())
    }

    fn lock_type(&self, type_name: &str) -> Result<Rc<LockType>, String> {
        if let Some(lock_type) = self.types.borrow().get(type_name) {
            return Ok(lock_type.clone());
        }
        if !self.has(type_name) {
            return Err(format!("unknown lock type '{}'; available: {}", type_name, self.available()?.join(", ")));
        }
        let lock_type = Rc::new(self.load(type_name)?);
        self.types.borrow_mut().insert(type_name.to_string(), lock_type.clone());
        Ok(lock_type)
    }

    fn load(&self, type_name: &str) -> Result<LockType, String> {
        let file = format!("{}.rhai", type_name);
        let ast = self.sources_of(type_name).compile(&self.engine, type_name).map_err(|e| format!("{}: {}", file, e))?;
        let mut lock_type = LockType { name: type_name.to_string(), file, ast, options: BTreeMap::new(), composite: false };
        lock_type.composite = lock_type.defines("chain", 1);
        let defined = |fns: &[(&str, usize, &'static str)], wanted: bool| -> Vec<&'static str> {
            fns.iter()
                .filter(|(function, params, _)| lock_type.defines(function, *params) == wanted)
                .map(|(_, _, shown)| *shown)
                .collect()
        };
        if lock_type.composite {
            let missing = defined(CHAIN_FNS, false);
            if !missing.is_empty() {
                return Err(format!("{} doesn't define {}", lock_type.file, missing.join(", ")));
            }
            let mut extra: Vec<&str> = defined(&REQUIRED_FNS[1..], true);
            extra.extend(defined(DEDUCTION_FNS, true));
            if !extra.is_empty() {
                return Err(format!("{} defines chain(o), so it can't also define {}", lock_type.file, extra.join(", ")));
            }
        } else {
            let missing = defined(REQUIRED_FNS, false);
            if !missing.is_empty() {
                return Err(format!("{} doesn't define {}", lock_type.file, missing.join(", ")));
            }
        }
        lock_type.options = self.declared_options(&lock_type)?;
        Ok(lock_type)
    }

    /// The options a file's options() declares.
    fn declared_options(&self, lock_type: &LockType) -> Result<BTreeMap<String, OptionSpec>, String> {
        let declared = self.call(lock_type, "options", ())
            .map_err(|e| e.located(&lock_type.file))?
            .try_cast::<Map>()
            .ok_or_else(|| format!("{}: options() must return a map of option names to types, e.g. #{{ base: integer() }}", lock_type.file))?;
        declared.into_iter().map(|(name, spec)| {
            let got = describe(spec.type_name());
            let spec = spec.try_cast::<OptionSpec>().ok_or_else(|| format!(
                "{}: options() should declare '{}' with its type, e.g. integer(), string(\"default\") or one_of([...]), got {}",
                lock_type.file, name, got,
            ))?;
            Ok((name.to_string(), spec))
        }).collect()
    }

    fn call(&self, lock_type: &LockType, function: &str, args: impl FuncArgs) -> Result<Dynamic, ScriptError> {
        self.engine.call_fn::<Dynamic>(&mut Scope::new(), &lock_type.ast, function, args)
            .map_err(|err| self.script_error(&err))
    }

    /// The error itself, not the calls it came through, with the file and
    /// line it happened at.
    fn script_error(&self, err: &EvalAltResult) -> ScriptError {
        let mut inner = err;
        let mut source = None;
        while let EvalAltResult::ErrorInFunctionCall(_, from, next, _) | EvalAltResult::ErrorInModule(from, next, _) = inner {
            if !from.is_empty() {
                source = Some(from.as_str());
            }
            inner = next;
        }
        let position = inner.position();
        let message = match inner {
            EvalAltResult::ErrorRuntime(thrown, _) => thrown.to_string(),
            other => {
                let text = other.to_string();
                text.strip_suffix(&format!(" ({})", position)).unwrap_or(&text).to_string()
            }
        };
        ScriptError { message, file: source.map(|source| self.shown_path(source)), line: position.line() }
    }

    /// A script's path as errors show it: relative to the lock directory,
    /// with its extension. Lock files are known by their full path, and
    /// imported helpers by their import path.
    fn shown_path(&self, source: &str) -> String {
        let path = Path::new(source);
        let in_chains = self.chains.relative(path);
        if in_chains != path {
            return format!("chains/{}", in_chains.to_string_lossy());
        }
        let in_helpers = self.helpers.relative(path);
        let relative = if in_helpers != path { in_helpers } else { self.sources.relative(path) };
        let mut shown = relative.to_string_lossy().into_owned();
        if relative.extension().is_none() {
            shown.push_str(".rhai");
        }
        shown
    }
}

/// A lock whose type is a lock file.
pub struct RhaiLock {
    library: Rc<LockLibrary>,
    lock_type: Rc<LockType>,
    name: String,
    options: Map,
    inputs: InfoVarTypeSet,
    outputs: InfoVarTypeSet,
    /// A composite lock's chain.
    chain: Option<Chain>,
}

impl RhaiLock {
    fn error(&self, message: impl std::fmt::Display) -> String {
        format!("lock '{}' ({}): {}", self.name, self.lock_type.file, message)
    }

    fn call(&self, function: &str, args: impl FuncArgs) -> Result<Dynamic, String> {
        self.library.call(&self.lock_type, function, args)
            .map_err(|e| format!("lock '{}' ({}): {}", self.name, e.place(&self.lock_type.file), e.message))
    }

    /// The given options, each declared and of its declared type, with
    /// defaults for those not given.
    fn checked_options(&self, given: Map) -> Result<Map, String> {
        check_options(&self.lock_type.options, given).map_err(|e| self.error(e))
    }

    /// `inputs(o)` or `outputs(o)`: value names and their types.
    fn types(&self, function: &str) -> Result<InfoVarTypeSet, String> {
        let types = self.call(function, (self.options.clone(),))?.try_cast::<Map>().ok_or_else(|| {
            self.error(format!("{}() must return a map of names to types, e.g. #{{ plain_text: symbol_type(27) }}", function))
        })?;
        types.into_iter()
            .map(|(name, var_type)| {
                if name.is_empty() || name.contains('.') {
                    return Err(self.error(format!("{}(): '{}' can't be a name; names must be non-empty, without '.'", function, name)));
                }
                let var_type = var_type.into_immutable_string().map_err(|got| {
                    self.error(format!("{}(): the type of '{}' should be a string, e.g. symbol_type(27), got {}", function, name, describe(got)))
                })?;
                Ok((name.to_string(), parse_type(&var_type)))
            })
            .collect()
    }

    /// The named values, for a lock file's function.
    fn script_values(&self, values: &InfoVarSet, names: &InfoVarTypeSet) -> Result<Map, String> {
        names.keys()
            .map(|name| {
                let var = values.get(name).ok_or_else(|| self.error(format!("no value for '{}'", name)))?;
                Ok((name.into(), var.data.clone()))
            })
            .collect()
    }

    /// What `function` returned, each value checked against its declared
    /// type. Missing values are left to the caller.
    fn returned_values(&self, function: &str, returned: Dynamic, declared: &InfoVarTypeSet, what: &str) -> Result<InfoVarSet, String> {
        let returned = returned.try_cast::<Map>()
            .ok_or_else(|| self.error(format!("{}() must return a map of its {}s", function, what)))?;
        returned.into_iter()
            .map(|(name, value)| {
                let var_type = declared.get(name.as_str()).ok_or_else(|| {
                    let names: Vec<&str> = sorted(declared.keys()).into_iter().map(String::as_str).collect();
                    self.error(format!("{}() returned '{}', which isn't one of its {}s ({})", function, name, what, names.join(", ")))
                })?;
                let var = from_script(value, var_type)
                    .map_err(|e| self.error(format!("{}() returned a bad '{}': {}", function, name, e)))?;
                Ok((name.to_string(), var))
            })
            .collect()
    }
}

impl Lock for RhaiLock {
    fn description(&self) -> String {
        self.lock_type.name.clone()
    }
    fn inputs(&self) -> InfoVarTypeSet {
        self.inputs.clone()
    }
    fn outputs(&self) -> InfoVarTypeSet {
        self.outputs.clone()
    }
    fn lock_info(&self, inputs: &InfoVarSet) -> Result<InfoVarSet, Box<dyn Error>> {
        if let Some(chain) = &self.chain {
            return chain.lock(inputs).map(|(outputs, _)| outputs).map_err(|e| self.error(e).into());
        }
        let args = self.script_values(inputs, &self.inputs)?;
        let returned = self.call("lock", (self.options.clone(), args))?;
        let outputs = self.returned_values("lock", returned, &self.outputs, "output")?;
        if let Some(missing) = sorted(self.outputs.keys()).into_iter().find(|name| !outputs.contains_key(*name)) {
            return Err(self.error(format!("lock() didn't return '{}'", missing)).into());
        }
        self.check_unique(&outputs)?;
        Ok(outputs)
    }
    fn unlock_info(&self, outputs: &InfoVarSet) -> Result<InfoVarSet, Box<dyn Error>> {
        if let Some(chain) = &self.chain {
            return chain.unlock(outputs).map(|(inputs, _)| inputs).map_err(|e| self.error(e).into());
        }
        let args = self.script_values(outputs, &self.outputs)?;
        let returned = self.call("unlock", (self.options.clone(), args))?;
        let mut inputs = self.returned_values("unlock", returned, &self.inputs, "input")?;
        for name in sorted(self.inputs.keys()) {
            if inputs.contains_key(name) {
                continue;
            }
            // An input that's also an output, like a key, is passed through,
            // so unlocking needn't return it.
            match outputs.get(name) {
                Some(value) if self.outputs.get(name) == self.inputs.get(name) => {
                    inputs.insert(name.clone(), value.clone());
                }
                _ => return Err(self.error(format!("unlock() didn't return '{}'", name)).into()),
            }
        }
        Ok(inputs)
    }
    fn solution(&self, inputs: &InfoVarSet, outputs: &InfoVarSet) -> Option<Result<Map, Box<dyn Error>>> {
        if self.chain.is_some() || !self.lock_type.defines("solution", 3) {
            return None;
        }
        Some(self.checked_solution(inputs, outputs).map_err(|e| e.into()))
    }
    fn candidates(&self, outputs: &InfoVarSet) -> Option<Result<Array, Box<dyn Error>>> {
        if self.chain.is_some() || !self.lock_type.defines("candidates", 2) {
            return None;
        }
        let found = self.script_values(outputs, &self.outputs)
            .and_then(|args| self.call("candidates", (self.options.clone(), args)))
            .and_then(|returned| returned.try_cast::<Array>().ok_or_else(|| self.error("candidates() must return an array of the answers that fit")));
        Some(found.map_err(|e| e.into()))
    }
}

/// What a solution's effort must count.
const EFFORT_KEYS: [&str; 4] = ["candidates", "facts", "largest_number", "tables"];

impl RhaiLock {
    /// A deduction lock's outputs must leave exactly one answer: its
    /// `candidates(o, outputs)`, when it defines one, must give one.
    fn check_unique(&self, outputs: &InfoVarSet) -> Result<(), String> {
        if !self.lock_type.defines("candidates", 2) {
            return Ok(());
        }
        let args = self.script_values(outputs, &self.outputs)?;
        let returned = self.call("candidates", (self.options.clone(), args))?;
        let found = returned.try_cast::<Array>()
            .ok_or_else(|| self.error("candidates() must return an array of the answers that fit"))?;
        match found.len() {
            1 => Ok(()),
            0 => Err(self.error("no answer fits what its page shows: candidates() and lock() disagree")),
            n => {
                let shown: Vec<String> = found.iter().take(5).map(|c| c.to_string()).collect();
                let more = if n > 5 { ", ..." } else { "" };
                Err(self.error(format!("{} answers fit what its page shows: {}{}; change its seed or allow more evidence", n, shown.join(", "), more)))
            }
        }
    }

    /// `solution(o, inputs, outputs)`, checked: `steps` of rule and text,
    /// `hints` vaguest first, and `effort` counted in whole numbers.
    fn checked_solution(&self, inputs: &InfoVarSet, outputs: &InfoVarSet) -> Result<Map, String> {
        let given_inputs = self.script_values(inputs, &self.inputs)?;
        let given_outputs = self.script_values(outputs, &self.outputs)?;
        let returned = self.call("solution", (self.options.clone(), given_inputs, given_outputs))?;
        let wrong = |message: String| self.error(format!("solution(): {}", message));
        let map = returned.try_cast::<Map>().ok_or_else(|| wrong("must return a map of steps, hints, effort".into()))?;
        if let Some(unknown) = map.keys().find(|k| !["steps", "hints", "effort"].contains(&k.as_str())) {
            return Err(wrong(format!("'{}' isn't one of steps, hints, effort", unknown)));
        }
        let field = |name: &str| map.get(name).cloned().ok_or_else(|| wrong(format!("{} is missing", name)));
        use crate::journal::kinds::schema::{list, record, Schema};
        let shape = record(&[("steps", list(record(&[("rule", Schema::Text), ("text", Schema::Text)]))), ("hints", list(Schema::Text))]);
        let mut written = Map::new();
        written.insert("steps".into(), field("steps")?);
        written.insert("hints".into(), field("hints")?);
        shape.check(&Dynamic::from_map(written)).map_err(wrong)?;
        let effort = field("effort")?.try_cast::<Map>().ok_or_else(|| wrong("effort should be a map of whole numbers".into()))?;
        if let Some((name, _)) = effort.iter().find(|(_, v)| !v.is_int()) {
            return Err(wrong(format!("effort.{} should be a whole number", name)));
        }
        if let Some(missing) = EFFORT_KEYS.iter().find(|k| !effort.contains_key(**k)) {
            return Err(wrong(format!("effort lacks '{}'; it counts {}", missing, EFFORT_KEYS.join(", "))));
        }
        Ok(map)
    }
}

/// The engine lock files run in: rhai's standard library, option types,
/// symbol helpers, value kinds' kernels and seeded generators. Nothing
/// unseeded and nothing drawn, so a lock is a pure function of its options
/// and values.
fn lock_engine(lib: &Sources) -> Engine {
    let mut engine = crate::journal::rhaientries::rhai_engine();
    // `import "lib/permutations" as perm;` loads lib/permutations.rhai.
    engine.set_module_resolver(lib.module_resolver());
    // Every value kind's kernels, as their modules (stars::layout(code)),
    // and new_maze, maze.cells() and maze.fill(symbols).
    crate::journal::kinds::register(&mut engine, |_, _| {});
    // letters(text), map/filter/reduce on ranges, to_int, replaced.
    crate::journal::rhaientries::functional::register(&mut engine);
    // modular::inverse(a, n), modular::units(n) and the rest.
    crate::journal::rhaientries::modular::register(&mut engine);
    crate::journal::rhaientries::permutation::register(&mut engine);
    // new_random(seed): the only randomness a lock file has, the same
    // every run for the same seed.
    engine.register_type_with_name::<Random>("Random")
        .register_fn("new_random", |seed: rhai::INT| Random::new(seed))
        .register_fn("next", |r: &mut Random| r.next())
        .register_fn("range", |r: &mut Random, low: Dynamic, high: Dynamic| -> RhaiResult<f64> { r.range(&low, &high) })
        .register_fn("pick", |r: &mut Random, items: Array| -> RhaiResult<Dynamic> { r.pick(&items) });
    // Option types for options(): integer() is a required integer,
    // integer(3) one that defaults to 3, and so on.
    engine.register_type_with_name::<OptionSpec>("OptionSpec");
    // What chain(o) sees in place of each option when the editor reads a
    // composite lock file back (LockLibrary::read_chain).
    engine.register_type_with_name::<inspect::OptionRef>("OptionRef");
    let kinds = [
        // Not int(): rhai's int(x) is the integral part of a float.
        ("integer", OptionKind::Int),
        ("number", OptionKind::Number),
        ("string", OptionKind::String),
        ("bool", OptionKind::Bool),
        ("array", OptionKind::Array),
    ];
    for (function, kind) in kinds {
        let required = kind.clone();
        engine
            .register_fn(function, move || option_spec(function, required.clone(), None))
            .register_fn(function, move |default: Dynamic| option_spec(function, kind.clone(), Some(default)));
    }
    let one_of = |choices: Array, default: Option<Dynamic>| -> RhaiResult<OptionSpec> {
        if choices.is_empty() {
            return Err("one_of(): there must be at least one choice".into());
        }
        option_spec("one_of", OptionKind::OneOf(choices), default)
    };
    engine
        .register_fn("one_of", move |choices: Array| one_of(choices, None))
        .register_fn("one_of", move |choices: Array, default: Dynamic| one_of(choices, Some(default)));
    engine
        // symbol_type(27) is "Base27Symbol".
        .register_fn("symbol_type", |base: Dynamic| -> RhaiResult<String> {
            Ok(format!("Base{}Symbol", check_base("symbol_type", base)?))
        })
        // symbols(27, "HI") is [8, 9]: see crate::lockbuilder::base_n_symbols.
        .register_fn("symbols", |base: Dynamic, text: &str| lock_file_symbols(base, text, Map::new()))
        .register_fn("symbols", lock_file_symbols)
        // symbol_text(27, [8, 9]) is "HI".
        .register_fn("symbol_text", |base: Dynamic, symbols: Array| -> RhaiResult<String> {
            let base = check_base("symbol_text", base)?;
            let symbols = check_symbols(Dynamic::from_array(symbols), base)
                .map_err(|e| format!("symbol_text: {}", e))?;
            Ok(symbols_to_string(&symbols, base))
        });
    crate::journal::rhaientries::prep::setup(&mut engine);
    engine
}

/// A seeded generator for lock files: `next()` from 0 up to 1, `range(low,
/// high)` and `pick(items)`. Copies share it, so a helper handed one moves
/// it on for its caller too.
#[derive(Clone)]
pub struct Random(std::rc::Rc<std::cell::RefCell<rand::rngs::StdRng>>);

impl Random {
    fn new(seed: rhai::INT) -> Random {
        use rand::SeedableRng;
        Random(std::rc::Rc::new(std::cell::RefCell::new(rand::rngs::StdRng::seed_from_u64(seed as u64))))
    }
    fn next(&mut self) -> f64 {
        use rand::Rng;
        self.0.borrow_mut().random_range(0.0..1.0)
    }
    fn range(&mut self, low: &Dynamic, high: &Dynamic) -> RhaiResult<f64> {
        let n = |v: &Dynamic| v.as_float().or_else(|_| v.as_int().map(|i| i as f64)).map_err(|_| -> Box<EvalAltResult> { "range: low and high should be numbers".into() });
        let (low, high) = (n(low)?, n(high)?);
        Ok(low + (high - low) * self.next())
    }
    fn pick(&mut self, items: &Array) -> RhaiResult<Dynamic> {
        if items.is_empty() {
            return Err("pick: there's nothing to pick from".into());
        }
        let i = ((self.next() * items.len() as f64) as usize).min(items.len() - 1);
        Ok(items[i].clone())
    }
}

/// `symbols(base, text[, #{ lenient }])` in lock files: the symbols as an
/// array of whole numbers.
fn lock_file_symbols(base: Dynamic, text: &str, options: Map) -> RhaiResult<Array> {
    super::super::options::check_keys("symbols", &options, &["lenient"])?;
    let base = check_base("symbols", base)?;
    let text = if super::lenient("symbols", &options)? { super::lenient_text(base, text) } else { text.to_string() };
    let symbols = base_n_symbols(base, &text).map_err(|e| format!("symbols: {}", e))?;
    Ok(symbols.into_iter().map(|s| Dynamic::from_int(s as rhai::INT)).collect())
}

fn check_base(caller: &str, base: Dynamic) -> RhaiResult<u32> {
    base.as_int().ok()
        .and_then(|b| u32::try_from(b).ok())
        .filter(|b| (2..=27).contains(b))
        .ok_or_else(|| format!("{}: base must be an integer from 2 to 27, got {:?}", caller, base).into())
}

/// Lock type names are file names, so letters, digits and `_` only.
fn valid_type_name(name: &str) -> bool {
    !name.is_empty() && name.chars().all(|c| c.is_ascii_alphanumeric() || c == '_')
}

/// A value a lock file returned, checked against its declared type.
/// A value as lock files write it (symbols as arrays), as a value of
/// `var_type`: how a chain file's fixed values go in.
pub(super) fn value_from_script(value: Dynamic, var_type: &InfoVarType) -> Result<InfoVar, String> {
    from_script(value, var_type)
}

fn from_script(value: Dynamic, var_type: &InfoVarType) -> Result<InfoVar, String> {
    let expected = match var_type {
        InfoVarType::BaseNSymbol(base) => {
            check_symbols(value.clone(), *base)?;
            None
        }
        InfoVarType::Named(name) if name == "String" => Some((value.is_string(), "a string")),
        InfoVarType::Named(name) => match crate::journal::kinds::get(name) {
            // A value kind's values are checked against its schema.
            Some(_) if !value.is_map() => return Err(format!("expected a {}, got {}", name, describe(value.type_name()))),
            Some(kind) => {
                crate::journal::kinds::check(kind, &value).map_err(|err| format!("a bad {}: {}", name, err))?;
                None
            }
            None => None,
        },
        _ => None,
    };
    if let Some((false, expected)) = expected {
        return Err(format!("expected {}, got {}", expected, describe(value.type_name())));
    }
    Ok(InfoVar::new(var_type.clone(), value))
}

/// `value` as symbols in `base`: an array of integers from 0 to base - 1.
fn check_symbols(value: Dynamic, base: u32) -> Result<Vec<u32>, String> {
    let items = value.into_array()
        .map_err(|got| format!("expected an array of Base{} symbols, got {}", base, describe(got)))?;
    items.iter().enumerate()
        .map(|(i, item)| {
            let symbol = item.as_int().map_err(|got| format!("item {} is {}, not a symbol", i, describe(got)))?;
            u32::try_from(symbol).ok().filter(|&s| s < base)
                .ok_or_else(|| format!("symbol {} (item {}) is outside Base{}'s 0-{}", symbol, i, base, base - 1))
        })
        .collect()
}

/// A rhai type name for error messages: "an integer", "a Maze".
fn describe(type_name: &str) -> String {
    match type_name {
        "i64" | "i32" => "an integer".to_string(),
        "f64" | "f32" => "a number".to_string(),
        "string" | "ImmutableString" | "&str" => "a string".to_string(),
        "bool" => "a bool".to_string(),
        "char" => "a character".to_string(),
        "array" => "an array".to_string(),
        "map" => "a map".to_string(),
        "()" => "()".to_string(),
        // A custom type, by its name without the module path.
        other => format!("a {}", other.rsplit("::").next().unwrap_or(other)),
    }
}

/// Whether two plain values are equal: integers, numbers, strings, bools,
/// characters and `()`, and arrays and maps of them.
fn same_value(a: &Dynamic, b: &Dynamic) -> bool {
    if let (Some(a), Some(b)) = (a.read_lock::<Array>(), b.read_lock::<Array>()) {
        return a.len() == b.len() && a.iter().zip(b.iter()).all(|(x, y)| same_value(x, y));
    }
    if let (Some(a), Some(b)) = (a.read_lock::<Map>(), b.read_lock::<Map>()) {
        return a.len() == b.len() && a.iter().all(|(key, x)| b.get(key).is_some_and(|y| same_value(x, y)));
    }
    if let (Ok(a), Ok(b)) = (a.as_int(), b.as_int()) {
        return a == b;
    }
    if let (Ok(a), Ok(b)) = (a.as_float(), b.as_float()) {
        return a == b;
    }
    if let (Ok(a), Ok(b)) = (a.as_bool(), b.as_bool()) {
        return a == b;
    }
    if let (Ok(a), Ok(b)) = (a.as_char(), b.as_char()) {
        return a == b;
    }
    if let (Some(a), Some(b)) = (a.read_lock::<rhai::ImmutableString>(), b.read_lock::<rhai::ImmutableString>()) {
        return *a == *b;
    }
    a.is_unit() && b.is_unit()
}

/// A value for error messages: symbols as their text when they have one.
fn show(value: &Dynamic, var_type: &InfoVarType) -> String {
    if let InfoVarType::BaseNSymbol(base) = var_type
        && *base <= 27
        && let Ok(symbols) = check_symbols(value.clone(), *base)
    {
        return format!("\"{}\"", symbols_to_string(&symbols, *base));
    }
    format!("{:?}", value)
}

fn sorted<'a>(names: impl Iterator<Item = &'a String>) -> Vec<&'a String> {
    let mut names: Vec<&String> = names.collect();
    names.sort();
    names
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A lock directory holding `files` (type name, source), removed again
    /// when dropped.
    struct TempLocks {
        dir: std::path::PathBuf,
    }

    impl TempLocks {
        fn new(test: &str, files: &[(&str, &str)]) -> Self {
            let dir = std::env::temp_dir().join(format!("scribe-locks-{}-{}", std::process::id(), test));
            let _ = std::fs::remove_dir_all(&dir);
            std::fs::create_dir_all(&dir).unwrap();
            for (name, source) in files {
                let path = dir.join(format!("{}.rhai", name));
                std::fs::create_dir_all(path.parent().unwrap()).unwrap();
                std::fs::write(path, source).unwrap();
            }
            TempLocks { dir }
        }
        fn library(&self) -> Rc<LockLibrary> {
            Rc::new(LockLibrary::with_sources(Sources::dir(&self.dir), Sources::dir(self.dir.join("lib"))))
        }
    }

    impl Drop for TempLocks {
        fn drop(&mut self) {
            let _ = std::fs::remove_dir_all(&self.dir);
        }
    }

    /// Passes `text` through as `out`, and `key` through as itself.
    const ECHO: &str = r#"
        fn options() { #{ base: integer(), label: string("x"), scale: number(1.0) } }
        fn inputs(o) { #{ text: symbol_type(o.base), key: symbol_type(o.base) } }
        fn outputs(o) { #{ out: symbol_type(o.base), key: symbol_type(o.base) } }
        fn lock(o, i) { #{ out: i.text, key: i.key } }
        fn unlock(o, out) { #{ text: out.out } }
    "#;

    fn options(pairs: &[(&str, Dynamic)]) -> Map {
        pairs.iter().map(|(k, v)| ((*k).into(), v.clone())).collect()
    }

    fn base(n: i64) -> Map {
        options(&[("base", Dynamic::from_int(n))])
    }

    fn syms(base: u32, text: &str) -> InfoVar {
        let symbols: Array = base_n_symbols(base, text).unwrap().into_iter().map(|s| Dynamic::from_int(s as i64)).collect();
        InfoVar::new(InfoVarType::BaseNSymbol(base), symbols.into())
    }

    fn text(var: &InfoVar) -> String {
        match var.var_type {
            InfoVarType::BaseNSymbol(base) => symbols_to_string(&check_symbols(var.data.clone(), base).unwrap(), base),
            _ => panic!("not symbols: {:?}", var),
        }
    }

    fn values(pairs: &[(&str, InfoVar)]) -> InfoVarSet {
        pairs.iter().map(|(k, v)| (k.to_string(), v.clone())).collect()
    }

    /// A lock file whose lock() is `body`, with the given inputs and outputs.
    fn lock_file(body: &str) -> String {
        format!(r#"
fn options() {{ #{{}} }}
fn inputs(o) {{ #{{ text: symbol_type(27) }} }}
fn outputs(o) {{ #{{ out: symbol_type(27), extra: symbol_type(27) }} }}
fn lock(o, i) {{
    {}
}}
fn unlock(o, out) {{ #{{ text: out.out }} }}
"#, body)
    }

    #[test]
    fn any_connects_to_every_type() {
        const ANY: &str = r#"
            fn options() { #{} }
            fn inputs(o) { #{ value: "Any" } }
            fn outputs(o) { #{ value: "Any" } }
            fn lock(o, i) { #{ value: i.value } }
            fn unlock(o, out) { #{ value: out.value } }
        "#;
        let dir = TempLocks::new("any", &[("echo", ECHO), ("any", ANY)]);
        let library = dir.library();
        let mut locks: HashMap<String, Rc<dyn Lock>> = HashMap::new();
        locks.insert("e".into(), Rc::new(library.build("e", "echo", base(27)).unwrap()));
        locks.insert("a".into(), Rc::new(library.build("a", "any", Map::new()).unwrap()));
        locks.insert("b".into(), Rc::new(library.build("b", "echo", base(10)).unwrap()));
        let wires = vec![("e.out".to_string(), "a.value".to_string()), ("a.value".to_string(), "b.text".to_string())];
        let chain = crate::lockbuilder::CompositeLock::new("c".into(), locks.clone(), wires).expect("Any fits every type");
        let given = values(&[("e.text", syms(27, "HI")), ("e.key", syms(27, "K")), ("b.key", syms(10, "1"))]);
        assert!(chain.lock_info(&given).is_ok());
        let mismatched = vec![("e.out".to_string(), "b.text".to_string())];
        let err = crate::lockbuilder::CompositeLock::new("c".into(), locks, mismatched).err().unwrap().to_string();
        assert_eq!(err, "can't connect e.out (Base27Symbol) to b.text (Base10Symbol)");
    }

    const SHIFT: &str = include_str!("../../../../webapp/library/locks/shift_cipher.rhai");
    const VIGENERE: &str = include_str!("../../../../webapp/library/locks/vigenere_cipher.rhai");

    /// A composite lock file: `options` and `chain`, with `chain`'s body.
    fn chain_file(options: &str, body: &str) -> String {
        format!("fn options() {{ #{{ {} }} }}\nfn chain(o) {{\n{}\n}}\n", options, body)
    }

    const KEYED: &str = r#"
        #{
            locks: #{
                shift: #{ type: "shift_cipher", options: #{ base: 27, shift: o.shift } },
                vig: #{ type: "vigenere_cipher", options: #{ cipher_base: 27, key_base: 27, plain_base: 27 } },
            },
            connect: [["shift.cipher_text", "vig.key"]],
            inputs: #{ key: "shift.plain_text", text: "vig.plain_text" },
            outputs: #{ cipher: "vig.cipher_text", shifted: "vig.key" },
        }
    "#;

    fn chain_dir(test: &str, extra: &[(&str, &str)]) -> TempLocks {
        let keyed = chain_file("shift: integer(1)", KEYED);
        let mut files = vec![("shift_cipher", SHIFT), ("vigenere_cipher", VIGENERE), ("keyed", keyed.as_str())];
        files.extend_from_slice(extra);
        TempLocks::new(test, &files)
    }

    #[test]
    fn composite_lock_files_lock_and_unlock() {
        let dir = chain_dir("chain", &[]);
        let library = dir.library();
        let lock = library.build("k", "keyed", options(&[("shift", Dynamic::from_int(2))])).unwrap();
        let mut inputs: Vec<(&String, String)> = lock.inputs.iter().map(|(k, t)| (k, t.to_string())).collect();
        inputs.sort();
        assert_eq!(format!("{:?}", inputs), r#"[("key", "Base27Symbol"), ("text", "Base27Symbol")]"#);
        let mut outputs: Vec<&String> = lock.outputs.keys().collect();
        outputs.sort();
        assert_eq!(outputs, ["cipher", "shifted"]);

        let given = values(&[("key", syms(27, "AB")), ("text", syms(27, "HELLO"))]);
        let locked = lock.lock_info(&given).unwrap();
        assert_eq!(text(&locked["shifted"]), "CD");
        assert_eq!(text(&locked["cipher"]), "KIOPR");
        let back = lock.unlock_info(&locked).unwrap();
        assert_eq!((text(&back["key"]), text(&back["text"])), ("AB".to_string(), "HELLO".to_string()));
    }

    #[test]
    fn composite_lock_files_nest_and_fix_values() {
        let outer = chain_file("", r#"
            #{
                locks: #{
                    inner: #{ type: "keyed", options: #{ shift: 1 } },
                    again: #{ type: "vigenere_cipher", options: #{ cipher_base: 27, key_base: 27, plain_base: 27 } },
                },
                connect: [["inner.cipher", "again.plain_text"]],
                fixed: #{ "again.key": symbols(27, "Z") },
                inputs: #{ key: "inner.key", text: "inner.text" },
                outputs: #{ cipher: "again.cipher_text", shifted: "inner.shifted" },
            }
        "#);
        let dir = chain_dir("nest", &[("outer", outer.as_str())]);
        let library = dir.library();
        let lock = library.build("o", "outer", Map::new()).unwrap();
        let given = values(&[("key", syms(27, "A")), ("text", syms(27, "HI"))]);
        let locked = lock.lock_info(&given).unwrap();
        // again.key passes the fixed Z through, unshown; unlocking puts it back.
        assert_eq!(locked.len(), 2);
        let back = lock.unlock_info(&locked).unwrap();
        assert_eq!(text(&back["text"]), "HI");
    }

    #[test]
    fn composite_lock_files_reject_mistakes() {
        let cases = [
            ("loops", r#"#{ locks: #{ a: #{ type: "loops" } }, inputs: #{}, outputs: #{} }"#, "lock type 'loops' includes itself: loops → loops"),
            ("extra_key", r#"#{ locks: #{}, inputs: #{}, outputs: #{}, wires: [] }"#, "chain(o) returned 'wires'; it returns locks, connect, fixed, inputs, outputs"),
            ("no_type", r#"#{ locks: #{ a: #{} }, inputs: #{}, outputs: #{} }"#, "locks: 'a' needs its type"),
            ("unshown", r#"#{ locks: #{ a: #{ type: "shift_cipher", options: #{ base: 27, shift: 1 } } }, inputs: #{}, outputs: #{ c: "a.cipher_text" } }"#, "inputs: the chain's open input a.plain_text needs a name here"),
            ("not_open", r#"#{ locks: #{ a: #{ type: "shift_cipher", options: #{ base: 27, shift: 1 } } }, inputs: #{ p: "a.plain_text", q: "a.nope" }, outputs: #{ c: "a.cipher_text" } }"#, "inputs: 'q' is a.nope, which isn't an open input of the chain; open: a.plain_text"),
            ("twice", r#"#{ locks: #{ a: #{ type: "shift_cipher", options: #{ base: 27, shift: 1 } } }, inputs: #{ p: "a.plain_text" }, outputs: #{ c: "a.cipher_text", d: "a.cipher_text" } }"#, "outputs: a.cipher_text is shown twice, as 'c' and 'd'"),
            ("bad_fixed", r#"#{ locks: #{ a: #{ type: "shift_cipher", options: #{ base: 27, shift: 1 } } }, fixed: #{ "a.plain_text": [99] }, inputs: #{}, outputs: #{ c: "a.cipher_text" } }"#, "fixed: 'a.plain_text': symbol 99 (item 0) is outside Base27's 0-26"),
            ("clash", r#"#{ locks: #{ a: #{ type: "shift_cipher", options: #{ base: 27, shift: 1 } } }, inputs: #{ x: "a.plain_text" }, outputs: #{ x: "a.cipher_text" } }"#, "'x' is both an input (a.plain_text) and an output (a.cipher_text)"),
            ("bad_option", r#"#{ locks: #{ a: #{ type: "shift_cipher", options: #{ base: 27 } } }, inputs: #{}, outputs: #{} }"#, "lock 'c.a' (shift_cipher.rhai): missing option 'shift' (an integer)"),
        ];
        let files: Vec<(String, String)> = cases.iter().map(|(name, body, _)| (name.to_string(), chain_file("", body))).collect();
        let extra: Vec<(&str, &str)> = files.iter().map(|(name, source)| (name.as_str(), source.as_str())).collect();
        let dir = chain_dir("chain_mistakes", &extra);
        let library = dir.library();
        for (name, _, expected) in cases {
            let err = library.build("c", name, Map::new()).err().unwrap_or_else(|| panic!("{} should fail", name));
            assert!(err.contains(expected), "{}: expected {:?} in: {}", name, expected, err);
            assert!(err.starts_with(&format!("lock 'c' ({}.rhai): chain(o): ", name)), "{}: {}", name, err);
        }

        let both = format!("{}\nfn lock(o, i) {{ i }}", chain_file("", KEYED));
        let dir = chain_dir("chain_and_lock", &[("both", both.as_str())]);
        let err = dir.library().build("b", "both", Map::new()).err().unwrap();
        assert_eq!(err, "both.rhai defines chain(o), so it can't also define lock(o, inputs)");
    }

    #[test]
    fn checks_options_and_fills_defaults() {
        let dir = TempLocks::new("options", &[("echo", ECHO)]);
        let library = dir.library();
        let error = |o: Map| library.build("e", "echo", o).err().expect("should fail");
        assert_eq!(
            error(options(&[("bse", Dynamic::from_int(3))])),
            "lock 'e' (echo.rhai): unknown option 'bse'; options are base (an integer), label (a string), scale (a number)",
        );
        assert_eq!(error(Map::new()), "lock 'e' (echo.rhai): missing option 'base' (an integer)");
        let mut bad = base(27);
        bad.insert("label".into(), Dynamic::from_int(3));
        assert_eq!(error(bad), "lock 'e' (echo.rhai): option 'label' should be a string, got an integer");
        assert_eq!(
            error(options(&[("base", "lots".into())])),
            "lock 'e' (echo.rhai): option 'base' should be an integer, got a string",
        );
        let mut out_of_range = base(40);
        out_of_range.insert("label".into(), "y".into());
        assert!(error(out_of_range).contains("symbol_type: base must be an integer from 2 to 27, got 40"));

        let mut whole = base(27);
        whole.insert("scale".into(), Dynamic::from_int(2));
        let lock = library.build("e", "echo", whole).expect("an integer is fine for a number");
        assert_eq!(lock.options["label"].clone().into_string().unwrap(), "x");
        assert_eq!(lock.options["scale"].as_float().unwrap(), 2.0);
        assert_eq!(lock.inputs["text"], InfoVarType::BaseNSymbol(27));
    }

    #[test]
    fn options_declare_their_types() {
        let declaring = |options: &str| format!(
            "fn options() {{ {} }}\nfn inputs(o) {{ #{{}} }}\nfn outputs(o) {{ #{{}} }}\nfn lock(o, i) {{ #{{}} }}\nfn unlock(o, out) {{ #{{}} }}",
            options,
        );
        let dir = TempLocks::new("option_types", &[
            ("kinds", &declaring(r#"#{ n: integer(3), x: number(), flag: bool(false), list: array([1]), way: one_of(["up", "down"], "up") }"#)),
            ("untyped", &declaring("#{ base: () }")),
            ("bad_default", &declaring("#{ n: integer(3.5) }")),
            ("bad_choice", &declaring(r#"#{ way: one_of(["up", "down"], "sideways") }"#)),
            ("no_choices", &declaring("#{ way: one_of([]) }")),
        ]);
        let library = dir.library();
        let build = |type_name: &str, options: Map| library.build("l", type_name, options);

        let lock = build("kinds", options(&[("x", Dynamic::from_int(2))])).unwrap();
        assert_eq!(lock.options["n"].as_int().unwrap(), 3);
        assert_eq!(lock.options["x"].as_float().unwrap(), 2.0);
        assert_eq!(lock.options["way"].clone().into_string().unwrap(), "up");
        let way = |way: &str| build("kinds", options(&[("x", Dynamic::from_float(1.0)), ("way", way.into())]));
        assert!(way("down").is_ok());
        assert_eq!(
            way("left").err().unwrap(),
            "lock 'l' (kinds.rhai): option 'way' should be one of \"up\", \"down\", got \"left\"",
        );
        let error = |type_name: &str| build(type_name, Map::new()).err().expect("should fail");
        assert_eq!(
            error("untyped"),
            "untyped.rhai: options() should declare 'base' with its type, e.g. integer(), string(\"default\") or one_of([...]), got ()",
        );
        let bad_default = error("bad_default");
        assert!(bad_default.contains("integer(): the default should be an integer, got a number"), "{}", bad_default);
        assert!(error("bad_choice").contains("one_of(): the default should be one of \"up\", \"down\", got \"sideways\""));
        assert!(error("no_choices").contains("one_of(): there must be at least one choice"));
    }

    #[test]
    fn passes_values_through_and_fills_pass_throughs_on_unlock() {
        let dir = TempLocks::new("echo", &[("echo", ECHO)]);
        let lock = dir.library().build("e", "echo", base(27)).unwrap();
        let outputs = lock.lock_info(&values(&[("text", syms(27, "HELLO")), ("key", syms(27, "KEY"))])).unwrap();
        assert_eq!(text(&outputs["out"]), "HELLO");
        // unlock() returns only text; key is both an input and an output.
        let inputs = lock.unlock_info(&outputs).unwrap();
        assert_eq!((text(&inputs["text"]), text(&inputs["key"])), ("HELLO".to_string(), "KEY".to_string()));
    }

    #[test]
    fn reports_script_errors_with_file_and_line() {
        let dir = TempLocks::new("errors", &[
            ("thrower", &lock_file("throw \"boom\";")),
            ("indexer", &lock_file("let a = [];\n    a[3]")),
        ]);
        let library = dir.library();
        let run = |type_name: &str| -> String {
            let lock = library.build("l", type_name, Map::new()).unwrap();
            lock.lock_info(&values(&[("text", syms(27, "HI"))])).expect_err("should fail").to_string()
        };
        assert_eq!(run("thrower"), "lock 'l' (thrower.rhai, line 6): boom");
        let indexed = run("indexer");
        assert!(indexed.starts_with("lock 'l' (indexer.rhai, line 7): "), "{}", indexed);
        assert!(!indexed.contains("position"), "the position should only appear once: {}", indexed);
    }

    #[test]
    fn checks_returned_values() {
        let dir = TempLocks::new("returns", &[
            ("out_of_range", &lock_file("#{ out: [30], extra: [] }")),
            ("not_symbols", &lock_file("#{ out: \"HI\", extra: [] }")),
            ("missing", &lock_file("#{ out: [] }")),
            ("unknown", &lock_file("#{ out: [], extra: [], bogus: [] }")),
            ("no_map", &lock_file("[]")),
            ("not_a_maze", "fn options() { #{} }\nfn inputs(o) { #{} }\nfn outputs(o) { #{ maze: \"Maze\" } }\nfn lock(o, i) { #{ maze: 3 } }\nfn unlock(o, out) { #{} }"),
            ("missing_input", "fn options() { #{} }\nfn inputs(o) { #{ text: symbol_type(27) } }\nfn outputs(o) { #{ out: symbol_type(27) } }\nfn lock(o, i) { #{ out: i.text } }\nfn unlock(o, out) { #{} }"),
        ]);
        let library = dir.library();
        let run = |type_name: &str| -> String {
            let lock = library.build("l", type_name, Map::new()).unwrap();
            let result = lock.lock_info(&values(&[("text", syms(27, "HI"))]))
                .and_then(|outputs| lock.unlock_info(&outputs));
            result.expect_err("should fail").to_string()
        };
        assert_eq!(run("out_of_range"), "lock 'l' (out_of_range.rhai): lock() returned a bad 'out': symbol 30 (item 0) is outside Base27's 0-26");
        assert_eq!(run("not_symbols"), "lock 'l' (not_symbols.rhai): lock() returned a bad 'out': expected an array of Base27 symbols, got a string");
        assert_eq!(run("missing"), "lock 'l' (missing.rhai): lock() didn't return 'extra'");
        assert_eq!(run("unknown"), "lock 'l' (unknown.rhai): lock() returned 'bogus', which isn't one of its outputs (extra, out)");
        assert_eq!(run("no_map"), "lock 'l' (no_map.rhai): lock() must return a map of its outputs");
        assert_eq!(run("not_a_maze"), "lock 'l' (not_a_maze.rhai): lock() returned a bad 'maze': expected a Maze, got an integer");
        assert_eq!(run("missing_input"), "lock 'l' (missing_input.rhai): unlock() didn't return 'text'");
    }

    #[test]
    fn rejects_unknown_incomplete_and_broken_files() {
        let dir = TempLocks::new("files", &[
            ("echo", ECHO),
            ("partial", "fn options() { #{} }\nfn inputs(o) { #{} }\nfn outputs(o) { #{} }"),
            ("broken", "fn options() {\n  #{ base: ( }\n}"),
        ]);
        let library = dir.library();
        let error = |type_name: &str| library.build("l", type_name, Map::new()).err().expect("should fail");
        assert_eq!(error("nope"), "unknown lock type 'nope'; available: broken, echo, partial");
        assert_eq!(error("../echo"), "unknown lock type '../echo'; available: broken, echo, partial");
        assert_eq!(error("partial"), "partial.rhai doesn't define lock(o, inputs), unlock(o, outputs)");
        let broken = error("broken");
        assert!(broken.starts_with("broken.rhai: ") && broken.contains("line 2"), "{}", broken);
    }

    #[test]
    fn lock_files_import_shared_helpers() {
        // A lock file whose lock() runs `body` with `import_line` above it.
        let importing = |import_line: &str, body: &str| format!(
            "{}\nfn options() {{ #{{}} }}\nfn inputs(o) {{ #{{ text: symbol_type(27) }} }}\nfn outputs(o) {{ #{{ out: symbol_type(27) }} }}\nfn lock(o, i) {{ {} }}\nfn unlock(o, out) {{ #{{ text: out.out }} }}",
            import_line, body,
        );
        let dir = TempLocks::new("imports", &[
            ("lib/helpers", "fn doubled(text) { inner(text) + inner(text) }\nfn inner(text) { text }\nfn fail() {\n  throw \"from the helper\";\n}"),
            ("lib/broken", "fn oops( {"),
            ("doubler", &importing("import \"lib/helpers\" as h;", "#{ out: h::doubled(i.text) }")),
            ("failing", &importing("import \"lib/helpers\" as h;", "h::fail()")),
            ("broken_import", &importing("import \"lib/broken\" as b;", "#{ out: [] }")),
            ("missing_import", &importing("import \"lib/nope\" as n;", "#{ out: [] }")),
        ]);
        let library = dir.library();
        assert_eq!(library.available().unwrap(), vec!["broken_import", "doubler", "failing", "missing_import"]);

        let lock = library.build("d", "doubler", Map::new()).unwrap();
        let outputs = lock.lock_info(&values(&[("text", syms(27, "HI"))])).unwrap();
        assert_eq!(text(&outputs["out"]), "HIHI");

        let lock = library.build("f", "failing", Map::new()).unwrap();
        let err = lock.lock_info(&values(&[("text", syms(27, "HI"))])).expect_err("should fail").to_string();
        assert_eq!(err, "lock 'f' (lib/helpers.rhai, line 4): from the helper");

        let error = |type_name: &str| library.build("l", type_name, Map::new()).err().expect("should fail");
        let broken = error("broken_import");
        assert!(broken.starts_with("lib/broken.rhai, line 1: ") && broken.contains("Syntax error"), "{}", broken);
        let missing = error("missing_import");
        assert!(missing.starts_with("missing_import.rhai, line 1: ") && missing.contains("lib/nope"), "{}", missing);
    }

    #[test]
    fn examples_check_round_trips_pins_and_errors() {
        let with_examples = |examples: &str| format!("{}\nfn examples() {{ {} }}", ECHO, examples);
        let good = with_examples(r#"[
            #{ options: #{ base: 27 }, inputs: #{ text: symbols(27, "HI"), key: symbols(27, "K") }, outputs: #{ out: symbols(27, "HI") } },
            #{ options: #{}, inputs: #{}, error: "missing option 'base'" },
        ]"#);
        let wrong_pin = with_examples(r#"[#{ options: #{ base: 27 }, inputs: #{ text: symbols(27, "HI"), key: [] }, outputs: #{ out: symbols(27, "HO") } }]"#);
        let wrong_error = with_examples(r#"[#{ options: #{ base: 27 }, inputs: #{ text: [], key: [] }, error: "nope" }]"#);
        let bad_input = with_examples(r#"[#{ options: #{ base: 27 }, inputs: #{ text: [27], key: [] } }]"#);
        let dir = TempLocks::new("examples", &[
            ("good", &good), ("wrong_pin", &wrong_pin), ("wrong_error", &wrong_error), ("bad_input", &bad_input), ("none", ECHO),
        ]);
        let library = dir.library();
        assert_eq!(library.check_examples("good"), Ok(2));
        assert_eq!(library.check_examples("none"), Ok(0));
        assert_eq!(library.check_examples("wrong_pin"), Err("example 0: output 'out' is \"HI\", not \"HO\"".to_string()));
        assert_eq!(library.check_examples("wrong_error"), Err("example 0: expected an error containing 'nope', but it worked".to_string()));
        assert_eq!(library.check_examples("bad_input"), Err("example 0: input 'text': symbol 27 (item 0) is outside Base27's 0-26".to_string()));
        let all = library.check_all().unwrap();
        let names: Vec<&str> = all.iter().map(|(name, _)| name.as_str()).collect();
        assert_eq!(names, vec!["bad_input", "good", "none", "wrong_error", "wrong_pin"]);
    }

    /// ECHO, as a deduction lock: `o.fits` answers fit its outputs, and
    /// its solution is `o.shape`'s.
    const DEDUCING: &str = r#"
        fn options() { #{ base: integer(27), fits: integer(1), shape: string("good") } }
        fn inputs(o) { #{ text: symbol_type(o.base) } }
        fn outputs(o) { #{ out: symbol_type(o.base) } }
        fn lock(o, i) { #{ out: i.text } }
        fn unlock(o, out) { #{ text: out.out } }
        fn candidates(o, out) {
            if o.fits < 0 { return "all of them"; }
            let found = [];
            for k in 0..o.fits { found.push([k, k + 1]); }
            found
        }
        fn solution(o, i, out) {
            let effort = #{ candidates: 3, facts: 1, largest_number: 9, tables: 0 };
            let good = #{ steps: [#{ rule: "read", text: "read it" }], hints: ["look"], effort: effort };
            switch o.shape {
                "good" => good,
                "list" => [],
                "step" => { good.steps = [#{ rule: "read" }]; good }
                "hint" => { good.hints = [3]; good }
                "effort" => { effort.remove("tables"); good.effort = effort; good }
                "count" => { effort.facts = 1.5; good.effort = effort; good }
                "extra" => { good.notes = "x"; good }
            }
        }
    "#;

    #[test]
    fn deduction_locks_must_leave_one_answer() {
        let with_examples = |o: &str| format!("{}\nfn examples() {{ [#{{ options: #{{ {} }}, inputs: #{{ text: symbols(27, \"HI\") }} }}] }}", DEDUCING, o);
        let composite = "fn options() { #{} }\nfn chain(o) { #{ locks: #{}, inputs: #{}, outputs: #{} } }\nfn candidates(o, out) { [] }";
        let dir = TempLocks::new("deducing", &[
            ("one", &with_examples("fits: 1")),
            ("two", &with_examples("fits: 2")),
            ("seven", &with_examples("fits: 7")),
            ("none", &with_examples("fits: 0")),
            ("not_array", &with_examples("fits: -1")),
            ("composite", composite),
        ]);
        let library = dir.library();
        assert_eq!(library.check_examples("one"), Ok(1));
        assert_eq!(library.check_examples("two"), Err("example 0: lock 'two' (two.rhai): 2 answers fit what its page shows: [0, 1], [1, 2]; change its seed or allow more evidence".to_string()));
        assert_eq!(library.check_examples("seven"), Err("example 0: lock 'seven' (seven.rhai): 7 answers fit what its page shows: [0, 1], [1, 2], [2, 3], [3, 4], [4, 5], ...; change its seed or allow more evidence".to_string()));
        assert_eq!(library.check_examples("none"), Err("example 0: lock 'none' (none.rhai): no answer fits what its page shows: candidates() and lock() disagree".to_string()));
        assert_eq!(library.check_examples("not_array"), Err("example 0: lock 'not_array' (not_array.rhai): candidates() must return an array of the answers that fit".to_string()));
        assert_eq!(library.build("c", "composite", Map::new()).err().unwrap(), "composite.rhai defines chain(o), so it can't also define candidates(o, outputs)");

        // Running the lock checks too, not only its examples.
        let lock = library.build("law", "two", options(&[("fits", Dynamic::from_int(2))])).unwrap();
        let err = lock.lock_info(&values(&[("text", syms(27, "HI"))])).unwrap_err().to_string();
        assert!(err.starts_with("lock 'law' (two.rhai): 2 answers fit"), "{}", err);
    }

    #[test]
    fn solutions_are_checked() {
        let dir = TempLocks::new("solutions", &[("deducing", DEDUCING), ("echo", ECHO)]);
        let library = dir.library();
        let solve = |shape: &str| {
            let o = options(&[("shape", Dynamic::from(shape.to_string()))]);
            let lock = library.build("law", "deducing", o).unwrap();
            let inputs = values(&[("text", syms(27, "HI"))]);
            let outputs = lock.lock_info(&inputs).unwrap();
            lock.solution(&inputs, &outputs).expect("it has a solution").map_err(|e| e.to_string())
        };
        let good = solve("good").unwrap();
        assert_eq!(good["hints"].clone().into_array().unwrap()[0].clone().into_string().unwrap(), "look");
        let prefix = "lock 'law' (deducing.rhai): solution(): ";
        for (shape, want) in [
            ("list", "must return a map of steps, hints, effort"),
            ("step", "steps[0].text is missing"),
            ("hint", "hints[0] should be a string, got an integer"),
            ("effort", "effort lacks 'tables'; it counts candidates, facts, largest_number, tables"),
            ("count", "effort.facts should be a whole number"),
            ("extra", "'notes' isn't one of steps, hints, effort"),
        ] {
            assert_eq!(solve(shape).unwrap_err(), format!("{}{}", prefix, want), "{}", shape);
        }
        let echo = library.build("e", "echo", base(27)).unwrap();
        let inputs = values(&[("text", syms(27, "HI")), ("key", syms(27, "K"))]);
        let outputs = echo.lock_info(&inputs).unwrap();
        assert!(echo.solution(&inputs, &outputs).is_none());
    }

    #[test]
    fn every_lock_file_passes_its_examples() {
        let library = Rc::new(LockLibrary::new(&Resources::library()));
        let results = library.check_all().expect("the library's locks/ should be readable");
        assert!(!results.is_empty(), "no lock files in the library");
        let failures: Vec<String> = results.iter()
            .filter_map(|(name, result)| match result {
                Ok(0) => Some(format!("{}: has no examples", name)),
                Ok(_) => None,
                Err(e) => Some(format!("{}: {}", name, e)),
            })
            .collect();
        assert!(failures.is_empty(), "lock files failed their examples:\n{}", failures.join("\n"));
    }
}
