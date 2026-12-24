//! Slots for the variables closures capture, so reading one is as quick as
//! reading any other.
//!
//! rhai works out where a variable will be when it compiles a script, and
//! reads it from there: its slot, counted back from the last variable in
//! reach. A closure's captured variables get none, as they aren't declared
//! in it: each read looks for a script function of that name first, through
//! every function in reach (closures and imported files' included), and
//! then for the variable, by name. In a closure run for every point of a
//! drawing, that was half the time some entries took. But a closure is
//! given what it captures as its first parameters, so they have places like
//! any other variable's: `fill` works them out, as rhai's parser does the
//! rest, and writes them in.
//!
//! So a captured variable is also read as the variable where a function
//! has its name.
//!
//! Calls that can only mean a built-in function are marked so too. rhai
//! looks for a script function to call before a built-in one, twice for a
//! method: of its receiver's type, then of any. Where a script defines none
//! of a call's name and there's a built-in one of it taking that many
//! arguments, it's called with no looking. (So a function of that name in
//! another file, a journal's entry's say, is no longer called in its place
//! by a file that means the built-in one.)
//!
//! Every slot rhai did give is worked out too, and has to come out the
//! same. A function where one doesn't (there are none: see the tests) is
//! left as rhai compiled it, slower but right.

use rhai::{Array, Dynamic, Expr, FnCallExpr, FnCallHashes, FnPtr, ImmutableString, Map, Position, ScriptFuncDef, Shared, Stmt, StmtBlock, AST};
use std::collections::{HashMap, HashSet};
use std::num::{NonZeroU8, NonZeroUsize};

use super::prep::{Natives, ANONYMOUS, KEYWORDS};

/// `ast` with what its closures capture read from slots, and its calls to
/// built-in functions (of `natives`) made straight to them.
pub(super) fn fill(ast: AST, natives: &Natives) -> AST {
    let mut closures = Closures::of(&ast, natives);
    let mut functions = (**ast.shared_lib()).clone();
    for f in ast.iter_fn_def() {
        // In place of the one it's from.
        functions.set_script_fn(closures.filled(f));
    }
    let script = StmtBlock::new(ast.statements().iter().cloned(), Position::NONE, Position::NONE);
    let script = closures.fill(&script, &[]).unwrap_or(script);
    let mut filled = AST::new(script, functions);
    if let Some(source) = ast.source() {
        filled.set_source(source);
    }
    filled
}

/// A script's closures, by the names rhai gives their functions, and what
/// its calls may mean.
struct Closures<'a> {
    compiled: HashMap<ImmutableString, Shared<ScriptFuncDef>>,
    /// Those with their slots filled in so far.
    filled: HashMap<ImmutableString, Shared<ScriptFuncDef>>,
    natives: &'a Natives,
    /// The names of the script's own functions.
    own: HashSet<ImmutableString>,
}

/// The variables in reach at a place in a body, in the order they're
/// declared, a captured variable or a parameter first.
struct Reach {
    names: Vec<ImmutableString>,
    /// Whether every slot rhai gave so far is the one worked out here.
    agrees: bool,
}

impl<'a> Closures<'a> {
    fn of(ast: &AST, natives: &'a Natives) -> Self {
        let compiled = ast.iter_fn_def().filter(|f| f.name.starts_with(ANONYMOUS)).map(|f| (f.name.clone(), f.clone())).collect();
        Closures { compiled, filled: HashMap::new(), natives, own: ast.iter_fn_def().map(|f| f.name.clone()).collect() }
    }

    /// `f`, a function or a closure's, with its slots filled in.
    fn filled(&mut self, f: &Shared<ScriptFuncDef>) -> Shared<ScriptFuncDef> {
        if let Some(done) = self.filled.get(&f.name) {
            return done.clone();
        }
        let filled = match self.fill(&f.body, &f.params) {
            Some(body) => Shared::new(ScriptFuncDef { body, ..(**f).clone() }),
            None => f.clone(),
        };
        if self.compiled.contains_key(&f.name) {
            self.filled.insert(f.name.clone(), filled.clone());
        }
        filled
    }

    /// `body`, of a function taking `params`, with its slots filled in, or
    /// `None` if rhai's don't agree with them.
    fn fill(&mut self, body: &StmtBlock, params: &[ImmutableString]) -> Option<StmtBlock> {
        let mut body = body.clone();
        let mut reach = Reach { names: params.to_vec(), agrees: true };
        self.block(&mut body, &mut reach);
        reach.agrees.then_some(body)
    }

    fn block(&mut self, block: &mut StmtBlock, reach: &mut Reach) {
        let outside = reach.names.len();
        for stmt in block.statements_mut().iter_mut() {
            self.stmt(stmt, reach);
        }
        reach.names.truncate(outside);
    }

    fn stmt(&mut self, stmt: &mut Stmt, reach: &mut Reach) {
        match stmt {
            // A share finds what it shares by name alone.
            Stmt::Noop(..) | Stmt::Share(..) | Stmt::Export(..) => {}
            Stmt::Var(x, ..) => {
                self.expr(&mut x.1, reach);
                // One of its name in the same block gives it its place.
                if x.2.is_none() {
                    reach.names.push(x.0.name.clone());
                }
            }
            Stmt::Assignment(x) => {
                self.expr(&mut x.1.lhs, reach);
                self.expr(&mut x.1.rhs, reach);
            }
            Stmt::Expr(x) => self.expr(x, reach),
            Stmt::FnCall(x, ..) => {
                self.exprs(&mut x.args, reach);
                self.straight(x, 0);
            }
            Stmt::Block(x) => self.block(x, reach),
            Stmt::If(x, ..) | Stmt::While(x, ..) | Stmt::Do(x, ..) => {
                self.expr(&mut x.expr, reach);
                self.block(&mut x.body, reach);
                self.block(&mut x.branch, reach);
            }
            Stmt::Switch(x, ..) => {
                self.expr(&mut x.0, reach);
                for case in x.1.expressions.iter_mut() {
                    self.expr(&mut case.lhs, reach);
                    self.expr(&mut case.rhs, reach);
                }
            }
            Stmt::For(x, ..) => {
                self.expr(&mut x.2.expr, reach);
                let outside = reach.names.len();
                reach.names.extend(x.1.iter().map(|counter| counter.name.clone()));
                reach.names.push(x.0.name.clone());
                self.block(&mut x.2.body, reach);
                reach.names.truncate(outside);
            }
            Stmt::TryCatch(x, ..) => {
                self.block(&mut x.body, reach);
                let outside = reach.names.len();
                if let Expr::Variable(error, ..) = &x.expr {
                    reach.names.push(error.1.clone());
                }
                self.block(&mut x.branch, reach);
                reach.names.truncate(outside);
            }
            Stmt::Return(x, ..) | Stmt::BreakLoop(x, ..) => {
                if let Some(x) = x {
                    self.expr(x, reach);
                }
            }
            Stmt::Import(x, ..) => self.expr(&mut x.0, reach),
            // Nothing else is in a script today: something new may declare
            // variables in its own way.
            _ => reach.agrees = false,
        }
    }

    /// Mark a call that can only mean a built-in function as one, taking
    /// `more` arguments than are written (a method's receiver).
    fn straight(&self, call: &mut FnCallExpr, more: usize) {
        if call.namespace.is_empty() && !call.capture_parent_scope && call.op_token.is_none() && !call.hashes.is_native_only()
            && !KEYWORDS.contains(&call.name.as_str()) && !self.own.contains(&call.name) && self.natives.has(&call.name, call.args.len() + more) {
            call.hashes = FnCallHashes::from_native_only(call.hashes.native());
        }
    }

    fn exprs<'b>(&mut self, exprs: impl IntoIterator<Item = &'b mut Expr>, reach: &mut Reach) {
        for expr in exprs {
            self.expr(expr, reach);
        }
    }

    fn expr(&mut self, expr: &mut Expr, reach: &mut Reach) {
        match expr {
            Expr::Variable(x, short, ..) => {
                // A module's isn't one of the script's.
                if !x.2.is_empty() {
                    return;
                }
                let slot = reach.names.iter().rev().position(|name| *name == x.1).and_then(|i| NonZeroUsize::new(i + 1));
                if x.0.is_none() {
                    x.0 = slot;
                    *short = slot.and_then(|slot| u8::try_from(slot.get()).ok()).and_then(NonZeroU8::new);
                } else if x.0 != slot {
                    reach.agrees = false;
                }
            }
            Expr::DynamicConstant(x, ..) => self.constant(x),
            Expr::InterpolatedString(x, ..) | Expr::Array(x, ..) => self.exprs(x.iter_mut(), reach),
            Expr::Map(x, ..) => self.exprs(x.0.iter_mut().map(|(_, value)| value), reach),
            Expr::FnCall(x, ..) => {
                self.exprs(&mut x.args, reach);
                self.straight(x, 0);
            }
            Expr::MethodCall(x, ..) => {
                self.exprs(&mut x.args, reach);
                self.straight(x, 1);
            }
            Expr::Dot(x, ..) | Expr::Index(x, ..) => {
                self.expr(&mut x.lhs, reach);
                self.expr(&mut x.rhs, reach);
            }
            Expr::And(x, ..) | Expr::Or(x, ..) | Expr::Coalesce(x, ..) => self.exprs(x.iter_mut(), reach),
            Expr::Stmt(x) => self.block(x, reach),
            Expr::BoolConstant(..) | Expr::IntegerConstant(..) | Expr::FloatConstant(..) | Expr::CharConstant(..) | Expr::StringConstant(..)
            | Expr::Unit(..) | Expr::ThisPtr(..) | Expr::Property(..) => {}
            // As for statements.
            _ => reach.agrees = false,
        }
    }

    /// Put the closures in a constant's place that have their slots filled
    /// in: a script makes a closure from a constant holding its function.
    fn constant(&mut self, value: &mut Dynamic) {
        if let Some(mut items) = value.write_lock::<Array>() {
            items.iter_mut().for_each(|item| self.constant(item));
            return;
        }
        if let Some(mut map) = value.write_lock::<Map>() {
            map.values_mut().for_each(|item| self.constant(item));
            return;
        }
        let Some(mut pointer) = value.write_lock::<FnPtr>() else { return };
        let Some(f) = self.compiled.get(pointer.fn_name()).cloned() else { return };
        let mut filled = FnPtr::from(self.filled(&f));
        filled.set_curry(pointer.iter_curry().cloned());
        *pointer = filled;
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::journal::fonts::{FontBook, DEFAULT_GLYPHSETS};
    use crate::journal::rhaientries::{prep, JournalEngine, DEFAULT_JOURNALS_DIRS, DEFAULT_LIBRARY_DIR};
    use rhai::module_resolvers::StaticModuleResolver;
    use rhai::{ASTNode, Engine, Module, Scope};
    use std::path::{Path, PathBuf};
    use std::rc::Rc;

    fn engine() -> Engine {
        let mut engine = Engine::new();
        // As journals' engines have.
        engine.set_max_expr_depths(64, 32);
        prep::setup(&mut engine);
        engine
    }

    /// The variables `ast`'s closures capture that still have no slot, and
    /// whether every slot rhai gave is the one worked out here.
    fn check(ast: &AST) -> (Vec<String>, bool) {
        let mut by_name = Vec::new();
        for f in ast.iter_fn_def().filter(|f| f.name.starts_with(ANONYMOUS)) {
            let mut path = Vec::new();
            for stmt in f.body.iter() {
                stmt.walk(&mut path, &mut |nodes: &[ASTNode]| {
                    if let Some(ASTNode::Expr(Expr::Variable(x, _, pos))) = nodes.last()
                        && x.0.is_none() && x.2.is_empty() && f.params.contains(&x.1) {
                        by_name.push(format!("{} at {}", x.1, pos));
                    }
                    true
                });
                path.clear();
            }
        }
        let natives = Natives::default();
        let mut closures = Closures::of(ast, &natives);
        let script = StmtBlock::new(ast.statements().iter().cloned(), Position::NONE, Position::NONE);
        let agrees = closures.fill(&script, &[]).is_some() && ast.iter_fn_def().all(|f| closures.fill(&f.body, &f.params).is_some());
        (by_name, agrees)
    }

    /// What `script` gives as rhai compiles it, which has to be what it
    /// gives with its slots filled in.
    fn run(script: &str) -> String {
        let engine = engine();
        let plain = engine.compile(script).unwrap_or_else(|e| panic!("{}\n{}", e, script));
        let filled = fill(plain.clone(), &Natives::of(&engine));
        assert_eq!(check(&filled), (Vec::new(), true), "{}", script);
        let [plain, filled] = [plain, filled].map(|ast| engine.eval_ast::<Dynamic>(&ast).map_or_else(|e| e.to_string(), |v| format!("{:?}", v)));
        assert_eq!(filled, plain, "{}", script);
        filled
    }

    #[test]
    fn captured_variables_read_the_same_from_slots() {
        // Every way of declaring variables, before, around and after reads
        // of captured ones.
        for (body, gives) in [
            ("a + b * x", "32"),
            ("let c = a; let a = b; let d = a; c * 100 + d * 10 + x", "303"),
            ("let c = a + 1; let c = c * b; { let b = 5; c += b; let a = b; c += a } c + b + a + x", "55"),
            ("let t = 0; for i in 0..3 { let k = a + i; t += k * b } t + a + x", "95"),
            ("let t = 0; for (v, i) in [a, b, x] { let a = 7; t += v * i + a + b } t", "67"),
            ("let t = a; while t < 40 { let s = b; t += s; if t == 32 { break } } t + b + x", "45"),
            ("let t = loop { let q = a; if q == a { break q + b } }; t + a", "14"),
            ("let t = 0; do { let a = b; t += a } while t < 25; t + a", "32"),
            ("let t = 0; do { t += a } until t >= 7; t + b", "18"),
            ("if a > b { let z = a; z } else if x == 3 { let z = b; z + a } else { x }", "12"),
            ("let t = switch a + 0 { 1 => b, 2 if x == 9 => 0, 2 if b == 10 => { let y = a + b; y + a }, _ => x }; t + b", "24"),
            ("let t = switch b + 0 { 0..5 => a, 5..=10 => { let a = 4; a + b }, _ => 0 }; t + a", "16"),
            ("let t = 0; try { let w = a; throw w + b } catch (e) { let w = b; t = e + w + a } t + b", "34"),
            ("let t = 0; try { throw 1 } catch { let w = b; t = w + a } t + x", "15"),
            ("let m = #{ a: b, n: [a, x, #{ d: b }] }; m.a + m.n[a].d + m.n[0] + m[\"a\"]", "32"),
            ("let l = [x, a, b, 7]; l[a] + l[l[1]] + l.len() * a", "28"),
            ("`${a}-${b}-${let q = b; q + a}-${x}`", "\"2-10-12-3\""),
            ("(a == 2 && b == 10) || x == a", "true"),
            ("let n = (); (n ?? a) + (n ?? b)", "12"),
            ("let f = |y| { let r = a + y; r * b }; f.call(x) + a", "52"),
            ("let f = |y| { let a = y; |z| a * b + z }; f.call(x).call(a) + b", "42"),
            ("let fs = [|y| y + a, |y| y * b]; fs[0].call(x) + fs[1].call(x)", "35"),
            ("let o = #{ v: a, get: |k| this.v + k + b }; o.get(x)", "15"),
            ("if x == 3 { return a + b } a", "12"),
            ("const K = 4; let g = |y| y + K + a; g.call(b)", "16"),
            ("let t = 0; [1, 2, 3].for_each(|| { let s = this + a; t += s * b }); t + a", "122"),
            ("[4, 1, 3].map(|v| { let w = v + a; w }).filter(|v| v > x).reduce(|s, v| s + v + b, 0)", "31"),
            ("let t = 0; for i in 0..2 { t += a; let a = b; t += a; for a in 0..2 { t += a + i } t += a } t", "48"),
        ] {
            let script = format!("let a = 2; let b = 10; let f = |x| {{ {} }}; f.call(3)", body);
            assert_eq!(run(&script), gives, "{}", body);
        }
    }

    #[test]
    fn captured_variables_are_still_shared() {
        assert_eq!(run("let n = 1; let add = |x| { n += x; n }; add.call(2); n += 10; add.call(3) * 100 + n"), "1616");
        assert_eq!(run("let l = []; let put = |x| { l.push(x); let l2 = l; l2.len() }; put.call(5); put.call(6); l"), "[5, 6]");
    }

    #[test]
    fn variables_past_the_ones_with_short_slots_read_the_same() {
        let many: String = (0..300).map(|i| format!("let v{} = c + {}; ", i, i)).collect();
        assert_eq!(run(&format!("let c = 5; let f = |x| {{ {} v0 + v299 + c + x }}; f.call(1)", many)), "315");
    }

    #[test]
    fn functions_named_in_closures_are_still_functions() {
        assert_eq!(run("fn double(x) { x * 2 } let k = 1; let f = |l| l.map(double).map(|v| v + k); f.call([1, 2])"), "[3, 5]");
    }

    #[test]
    fn a_captured_variable_is_one_where_a_function_has_its_name() {
        let mut engine = engine();
        let lib = prep::compile(&engine, "fn pick(x) { x } fn apply(f, x) { f.call(x) + pick(1) }").unwrap();
        let mut modules = StaticModuleResolver::new();
        modules.insert("lib/apply", Module::eval_ast_as_new(Scope::new(), &lib, &engine).unwrap());
        engine.set_module_resolver(modules);
        let ast = prep::compile(&engine, "import \"lib/apply\" as lib; let pick = 7; lib::apply(|x| pick * x, 2)").unwrap();
        assert_eq!(engine.eval_ast::<i64>(&ast).unwrap(), 15);
    }

    #[test]
    fn a_built_in_function_is_called_whatever_other_files_define() {
        let mut engine = Engine::new();
        engine.register_fn("double", |x: i64| x * 2);
        prep::setup(&mut engine);
        let lib = prep::compile(&engine, "fn double() { -1 } fn double(x) { -1 } fn apply(f, x) { f.call(x) } fn own(x) { double(x) + x.double() }").unwrap();
        let mut modules = StaticModuleResolver::new();
        modules.insert("lib/apply", Module::eval_ast_as_new(Scope::new(), &lib, &engine).unwrap());
        engine.set_module_resolver(modules);
        let script = |call: &str| format!("import \"lib/apply\" as lib; lib::{}", call);
        let as_rhai_does = |call: &str| engine.eval::<i64>(&script(call)).unwrap();
        let prepared = |call: &str| engine.eval_ast::<i64>(&prep::compile(&engine, &script(call)).unwrap()).unwrap();
        // Alone, rhai calls the other file's in place of the built-in one
        // the closure means.
        for called in ["apply(|x| double(x), 4)", "apply(|x| x.double(), 4)"] {
            assert_eq!((as_rhai_does(called), prepared(called)), (-1, 8), "{}", called);
        }
        // That file still means its own.
        assert_eq!((as_rhai_does("own(4)"), prepared("own(4)")), (-2, -2));
    }

    fn scripts(dir: &Path, found: &mut Vec<PathBuf>) {
        for entry in std::fs::read_dir(dir).unwrap() {
            let path = entry.unwrap().path();
            if path.is_dir() {
                scripts(&path, found);
            } else if path.extension().is_some_and(|ext| ext == "rhai") {
                found.push(path);
            }
        }
    }

    #[test]
    fn every_script_of_the_library_and_journals_is_filled() {
        let mut found = Vec::new();
        for dir in DEFAULT_JOURNALS_DIRS.iter().chain([&DEFAULT_LIBRARY_DIR]) {
            scripts(Path::new(dir), &mut found);
        }
        assert!(found.len() > 100, "only {} scripts found", found.len());
        let glyphsets = FontBook::from_file(DEFAULT_GLYPHSETS).unwrap();
        let engine = JournalEngine::new(Rc::new(glyphsets));
        for path in found {
            let source = std::fs::read_to_string(&path).unwrap();
            let ast = prep::compile(&engine.engine, &source).unwrap_or_else(|e| panic!("{}: {}", path.display(), e));
            assert_eq!(check(&ast), (Vec::new(), true), "{}", path.display());
        }
    }
}
