//! What journal scripts may write that rhai alone doesn't take, made into
//! rhai before they're compiled. Every script goes through `compile`:
//! entries, and the lib, lock, layout, illustration, chain and symbol set
//! files.
//!
//! - **A closure called like a function.** `at(x, y)`, where `at` is a
//!   variable holding a closure, is `at.call(x, y)`, so it's captured as a
//!   variable when a closure calls it. Only calls that would otherwise find
//!   no function are changed: a function of that name taking that many
//!   arguments, the script's own or a built-in one, is still what's called.
//! - **A trailing options map left out.** A function whose last parameter
//!   is `o`, `opts` or `options` can be called without it, as `f(a)` for
//!   `f(a, #{})`, unless the script defines one taking one fewer itself.
//!   A lib's functions can be, from outside it too: `wake::halo(c, r)`.
//!
//! And one thing rhai does that's an error here: **a closure's captured
//! variable named like a function.** rhai reads a variable that has no
//! slot of its own, as a closure's captured ones haven't, as a script
//! function of the same name if one is in reach, so `let pick = 7;
//! |x| pick + x` reads `pick` as the function `pick` wherever one is, and
//! fails far from the cause with "Function not found: + (Fn, i64)". A
//! closure doing that in the file that makes it fails to compile, naming
//! the variable; one called where a lib's function has the name fails
//! when it uses the function as a value (`hint`).

use rhai::{ASTNode, Dynamic, Engine, EvalAltResult, EvalContext, Expr, FnAccess, FnPtr, Position, Stmt, AST};
use std::collections::{HashMap, HashSet};
use std::rc::Rc;

/// The last parameter names that mark a function's trailing options map.
const OPTIONS_PARAMS: &[&str] = &["o", "opts", "options"];

/// How rhai names the functions closures are made of.
const ANONYMOUS: &str = "anon$";

/// rhai's own keywords called like functions, which aren't in the
/// engine's function list.
const KEYWORDS: &[&str] = &["print", "debug", "type_of", "eval", "Fn", "call", "curry", "is_shared", "is_def_var", "is_def_fn", "this", "global"];

/// The functions an engine has, by name and how many arguments they take
/// (a method's receiver counts): what a call `name(...)` may mean besides
/// the script's own functions.
#[derive(Clone, Default)]
pub struct Natives(Rc<HashSet<(String, usize)>>);

impl Natives {
    /// What `engine` has registered, rhai's standard library included.
    pub fn of(engine: &Engine) -> Self {
        let json = engine.gen_fn_metadata_to_json(true).unwrap_or_default();
        let value: serde_json::Value = serde_json::from_str(&json).unwrap_or_default();
        let functions = value.get("functions").and_then(|f| f.as_array()).cloned().unwrap_or_default();
        Natives(Rc::new(functions.iter().filter_map(|f| {
            Some((f.get("name")?.as_str()?.to_string(), f.get("numParams")?.as_u64()? as usize))
        }).collect()))
    }
    fn has(&self, name: &str, args: usize) -> bool {
        self.0.contains(&(name.to_string(), args))
    }
}

/// Make `engine` ready for scripts `compile` prepares: note what it has
/// registered, and give a function used as a value where it can't be the
/// error naming it (see the module comment). Call this once every
/// function is registered.
pub fn setup(engine: &mut Engine) {
    let natives = Natives::of(engine);
    engine.set_default_tag(Dynamic::from(natives));
    #[allow(deprecated)]
    engine.on_missing_function(hint);
}

/// A failed call given a script function as a value where none can be
/// (an operator's operand, a property or index read): a variable named
/// like the function, captured by a closure run where the function is.
fn hint(name: &str, args: &mut [&mut Dynamic], _method: bool, _ctx: EvalContext) -> Result<Option<Dynamic>, Box<EvalAltResult>> {
    let valueless = !rhai::is_valid_identifier(name) || name.starts_with("get$") || name.starts_with("set$") || name.starts_with("index$");
    if !valueless {
        return Ok(None);
    }
    for arg in args.iter() {
        if let Some(f) = arg.read_lock::<FnPtr>()
            && !f.fn_name().starts_with(ANONYMOUS) && !f.is_curried() {
            let function = f.fn_name();
            return Err(format!(
                "`{}` here is the function {}, not a value: a closure's captured variable named like a function reads as the function \
                 wherever the closure runs (this one, in a lib that has {}?), so rename the variable",
                function, function, function).into());
        }
    }
    Ok(None)
}

fn natives(engine: &Engine) -> Natives {
    engine.default_tag().clone().try_cast::<Natives>().unwrap_or_else(|| Natives::of(engine))
}

/// `source` compiled, as journal scripts are (see the module comment).
pub fn compile(engine: &Engine, source: &str) -> Result<AST, Box<EvalAltResult>> {
    let ast = engine.compile(source)?;
    let natives = natives(engine);
    let mut arities: HashMap<String, HashSet<usize>> = HashMap::new();
    for f in ast.iter_fn_def() {
        arities.entry(f.name.to_string()).or_default().insert(f.params.len());
    }

    // Each function taking a trailing options map, called without it.
    let mut wrappers = String::new();
    for f in ast.iter_fn_def() {
        let Some(last) = f.params.last() else { continue };
        if f.name.starts_with(ANONYMOUS) || !OPTIONS_PARAMS.contains(&last.as_str()) {
            continue;
        }
        let fewer = f.params.len() - 1;
        if arities.get(f.name.as_str()).is_some_and(|a| a.contains(&fewer)) || uses_this(f.body.iter()) {
            continue;
        }
        arities.entry(f.name.to_string()).or_default().insert(fewer);
        let params = f.params[..fewer].iter().map(|p| p.as_str()).collect::<Vec<_>>().join(", ");
        let args = if params.is_empty() { "#{}".to_string() } else { format!("{}, #{{}}", params) };
        let private = if f.access == FnAccess::Private { "private " } else { "" };
        wrappers.push_str(&format!("\n{}fn {}({}) {{ {}({}) }}", private, f.name, params, f.name, args));
    }

    // Variables called like functions: `at(x)` for `at.call(x)`.
    let declared = declared_names(&ast);
    let mut calls: Vec<(usize, usize, usize)> = Vec::new();
    ast.walk(&mut |nodes: &[ASTNode]| {
        let call = match nodes.last() {
            Some(ASTNode::Expr(Expr::FnCall(x, pos))) | Some(ASTNode::Stmt(Stmt::FnCall(x, pos))) => Some((x, *pos)),
            _ => None,
        };
        if let Some((x, pos)) = call {
            let name = x.name.as_str();
            let args = x.args.len();
            if x.namespace.is_empty() && !x.capture_parent_scope && x.op_token.is_none()
                && rhai::is_valid_identifier(name) && !KEYWORDS.contains(&name)
                && declared.contains(name)
                && !arities.get(name).is_some_and(|a| a.contains(&args))
                && !natives.has(name, args)
                && let (Some(line), Some(column)) = (pos.line(), pos.position()) {
                calls.push((line, column, name.len()));
            }
        }
        true
    });

    let ast = if calls.is_empty() && wrappers.is_empty() {
        ast
    } else {
        let mut text = insert_calls(source, calls);
        if !wrappers.is_empty() {
            // After a last statement that needs ending (it keeps its value).
            text.push_str("\n;");
            text.push_str(&wrappers);
        }
        engine.compile(text)?
    };
    check_captures(&ast)?;
    Ok(ast)
}

/// `source` with `.call` after the identifiers starting at each of
/// `calls` (line and column from 1, as rhai counts them, and the
/// identifier's length in bytes).
fn insert_calls(source: &str, mut calls: Vec<(usize, usize, usize)>) -> String {
    calls.sort();
    calls.dedup();
    let mut out = String::with_capacity(source.len() + calls.len() * 5);
    let mut calls = calls.into_iter().peekable();
    for (i, line) in source.split_inclusive('\n').enumerate() {
        let mut at = Vec::new();
        while let Some(&(l, column, len)) = calls.peek() {
            if l != i + 1 {
                break;
            }
            // Columns count characters.
            if let Some((byte, _)) = line.char_indices().nth(column - 1) {
                at.push(byte + len);
            }
            calls.next();
        }
        let mut start = 0;
        for end in at {
            out.push_str(&line[start..end]);
            out.push_str(".call");
            start = end;
        }
        out.push_str(&line[start..]);
    }
    out
}

/// Whether statements use `this`.
fn uses_this<'a>(stmts: impl Iterator<Item = &'a Stmt>) -> bool {
    let mut found = false;
    let mut path = Vec::new();
    for stmt in stmts {
        stmt.walk(&mut path, &mut |nodes: &[ASTNode]| {
            if let Some(ASTNode::Expr(Expr::ThisPtr(..))) = nodes.last() {
                found = true;
            }
            !found
        });
        path.clear();
    }
    found
}

/// Every name the script declares a variable by: let, const, for, and
/// its functions' and closures' parameters.
fn declared_names(ast: &AST) -> HashSet<String> {
    let mut names = HashSet::new();
    ast.walk(&mut |nodes: &[ASTNode]| {
        match nodes.last() {
            Some(ASTNode::Stmt(Stmt::Var(x, ..))) => {
                names.insert(x.0.name.to_string());
            }
            Some(ASTNode::Stmt(Stmt::For(x, ..))) => {
                names.insert(x.0.name.to_string());
                if let Some(counter) = &x.1 {
                    names.insert(counter.name.to_string());
                }
            }
            _ => {}
        }
        true
    });
    for f in ast.iter_fn_def() {
        names.extend(f.params.iter().map(|p| p.to_string()));
    }
    names
}

/// What a body of statements declares, reads and makes, in order.
#[derive(Default)]
struct Body {
    /// Variables declared (let, const, for), where.
    declared: Vec<(String, Position)>,
    /// Variables read with no slot of their own (by name), where, and
    /// whether they're a declared one found by name (past the 255 that
    /// have slots).
    by_name: Vec<(String, Position, bool)>,
    /// Closures made, by their function's name, where, and how many of
    /// its parameters are variables it captures.
    closures: Vec<(String, Position, usize)>,
}

fn before(a: Position, b: Position) -> bool {
    match (a.line(), b.line()) {
        (Some(la), Some(lb)) => (la, a.position().unwrap_or(0)) < (lb, b.position().unwrap_or(0)),
        _ => false,
    }
}

/// The closure function a value is, if it's one.
fn closure_name(value: &Dynamic) -> Option<String> {
    let f = value.read_lock::<FnPtr>()?;
    f.fn_name().starts_with(ANONYMOUS).then(|| f.fn_name().to_string())
}

fn body_of<'a>(stmts: impl Iterator<Item = &'a Stmt>) -> Body {
    let mut body = Body::default();
    let mut captures: HashMap<String, usize> = HashMap::new();
    let mut path = Vec::new();
    for stmt in stmts {
        stmt.walk(&mut path, &mut |nodes: &[ASTNode]| {
            match nodes.last() {
                Some(ASTNode::Stmt(Stmt::Var(x, ..))) => body.declared.push((x.0.name.to_string(), x.0.pos)),
                Some(ASTNode::Stmt(Stmt::For(x, ..))) => {
                    body.declared.push((x.0.name.to_string(), x.0.pos));
                    if let Some(counter) = &x.1 {
                        body.declared.push((counter.name.to_string(), counter.pos));
                    }
                }
                Some(ASTNode::Expr(Expr::Variable(x, None, pos))) if x.2.is_empty() => body.by_name.push((x.1.to_string(), *pos, x.0.is_some())),
                // A closure that captures is curried with what it captures.
                Some(ASTNode::Expr(Expr::FnCall(x, _))) if x.name == "curry" => {
                    if let Some(Expr::DynamicConstant(value, _)) = x.args.first()
                        && let Some(name) = closure_name(value) {
                        captures.insert(name, x.args.len() - 1);
                    }
                }
                Some(ASTNode::Expr(Expr::DynamicConstant(value, pos))) => {
                    if let Some(name) = closure_name(value) {
                        body.closures.push((name, *pos, 0));
                    }
                }
                _ => {}
            }
            true
        });
        path.clear();
    }
    for closure in &mut body.closures {
        closure.2 = captures.get(&closure.0).copied().unwrap_or(0);
    }
    body
}

/// Fail if a variable will read as a function of its name (see the module
/// comment): a closure's, captured or meant to be, or one of the many
/// past the 255 that have slots.
fn check_captures(ast: &AST) -> Result<(), Box<EvalAltResult>> {
    let functions: HashSet<String> = ast.iter_fn_def().filter(|f| !f.name.starts_with(ANONYMOUS)).map(|f| f.name.to_string()).collect();
    if functions.is_empty() {
        return Ok(());
    }
    let fail = |var: &str, pos: Position| -> Box<EvalAltResult> {
        EvalAltResult::ErrorRuntime(format!(
            "`{}` here is a variable, but a function is named {} too, and rhai reads a closure's variable (or one past the first 255) \
             as the function of its name: rename the variable",
            var, var).into(), pos).into()
    };
    let closures: HashMap<String, _> = ast.iter_fn_def().filter(|f| f.name.starts_with(ANONYMOUS)).map(|f| (f.name.to_string(), f.clone())).collect();
    // Each body, with the variables visible in it from outside it.
    let mut bodies: Vec<(Body, HashSet<String>)> = vec![(body_of(ast.statements().iter()), HashSet::new())];
    for f in ast.iter_fn_def().filter(|f| !f.name.starts_with(ANONYMOUS)) {
        bodies.push((body_of(f.body.iter()), f.params.iter().map(|p| p.to_string()).collect()));
    }
    let mut seen = HashSet::new();
    while let Some((body, outside)) = bodies.pop() {
        if let Some((var, pos, _)) = body.by_name.iter().find(|(var, _, declared)| *declared && functions.contains(var)) {
            return Err(fail(var, *pos));
        }
        for (name, at, captured) in &body.closures {
            let Some(f) = closures.get(name) else { continue };
            if !seen.insert((name.clone(), at.line(), at.position())) {
                continue;
            }
            // What the closure could see where it's made.
            let mut visible = outside.clone();
            visible.extend(body.declared.iter().filter(|(_, pos)| before(*pos, *at)).map(|(n, _)| n.clone()));
            let captured: HashSet<String> = f.params.iter().take(*captured).map(|p| p.to_string()).collect();
            let params: HashSet<String> = f.params.iter().map(|p| p.to_string()).collect();
            let inner = body_of(f.body.iter());
            for (var, pos, _) in &inner.by_name {
                if !functions.contains(var) {
                    continue;
                }
                // Captured, or left uncaptured because the function was
                // defined first though the variable's in reach.
                let local = inner.declared.iter().any(|(n, p)| n == var && before(*p, *pos));
                if captured.contains(var) || (!params.contains(var) && !local && visible.contains(var)) {
                    return Err(fail(var, *pos));
                }
            }
            visible.extend(params);
            bodies.push((inner, visible));
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn engine() -> Engine {
        let mut engine = Engine::new();
        engine.register_fn("twice", |x: i64| x * 2);
        setup(&mut engine);
        engine
    }

    fn run(script: &str) -> Result<Dynamic, String> {
        let engine = engine();
        let ast = compile(&engine, script).map_err(|e| e.to_string())?;
        engine.eval_ast::<Dynamic>(&ast).map_err(|e| e.to_string())
    }

    #[test]
    fn closures_are_called_like_functions() {
        assert_eq!(run("let at = |x, y| x * 10 + y; at(4, 2)").unwrap().as_int().unwrap(), 42);
        // Inside closures, which capture them, and as a parameter.
        assert_eq!(run("let at = |x| x + 1; let f = |y| at(y) * 2; f(3)").unwrap().as_int().unwrap(), 8);
        assert_eq!(run("fn apply(f, x) { f(x) } apply(|v| v * 3, 5)").unwrap().as_int().unwrap(), 15);
        // In a loop, on one line twice.
        assert_eq!(run("let s = 0; let g = |k| k * k; for k in 0..4 { s += g(k) + g(1); } s").unwrap().as_int().unwrap(), 18);
        // A function of the name and arity is still called.
        assert_eq!(run("fn at(x) { x + 100 } let at = |x| x; at(1)").unwrap().as_int().unwrap(), 101);
        assert_eq!(run("let twice = |x| x; twice(4)").unwrap().as_int().unwrap(), 8);
    }

    #[test]
    fn a_trailing_options_map_can_be_left_out() {
        assert_eq!(run("fn f(a, o) { a + (o.extra ?? 1) } f(1) + f(1, #{ extra: 10 })").unwrap().as_int().unwrap(), 13);
        // Unless the script has the shorter one already.
        assert_eq!(run("fn f(a) { 7 } fn f(a, o) { a } f(1)").unwrap().as_int().unwrap(), 7);
        assert_eq!(run("fn f(o) { o.len() } f()").unwrap().as_int().unwrap(), 0);
    }

    #[test]
    fn a_closures_variable_named_like_a_function_fails_naming_it() {
        // Defined first, the function keeps rhai from capturing it; after,
        // it's captured and still read as the function.
        for script in ["fn pick(x) { x } let pick = 7; let f = |x| pick + x; f(1)", "let pick = 7; let f = |x| pick + x; fn pick(x) { x } f(1)"] {
            let err = run(script).unwrap_err();
            assert!(err.contains("`pick`") && err.contains("rename the variable") && err.contains("line 1"), "{}", err);
        }
        // Its own parameters and locals are fine, and so is a function read
        // as a value.
        assert_eq!(run("fn pick(x) { x } let f = |pick| pick + 1; f(1)").unwrap().as_int().unwrap(), 2);
        assert_eq!(run("fn pick(x) { x } let f = |x| { let pick = 2; pick + x }; f(1)").unwrap().as_int().unwrap(), 3);
        assert_eq!(run("fn pick(x) { x * 2 } let f = |x| pick; f(1).call(4)").unwrap().as_int().unwrap(), 8);
    }

    #[test]
    fn a_function_used_as_a_value_says_why() {
        // As when a closure from elsewhere captures `pick` and runs where a
        // function pick is.
        let err = run("fn pick(x) { x } let f = Fn(\"pick\"); f + 1").unwrap_err();
        assert!(err.contains("`pick` here is the function pick"), "{}", err);
    }
}
