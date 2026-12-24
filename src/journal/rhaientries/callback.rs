//! Calling a script's function again and again.
//!
//! rhai looks up which function a call means by its name and what it's
//! given, and remembers it for as long as the script runs. But a function
//! called from outside the script (`FnPtr::call_within_context`) starts
//! with nothing remembered, so one called for each of a drawing's points
//! looks up everything it calls again each time. A `Callback` remembers
//! from one call to the next, as a loop in the script would: it has rhai
//! evaluate `f.call(...)`, keeping what it knows.

use rhai::{Caches, Dynamic, Engine, EvalContext, Expr, FnPtr, GlobalRuntimeState, NativeCallContext, Position, Scope, Stmt};
use std::cell::RefCell;

use super::RhaiResult;

/// The most a callback is given.
const MOST_ARGS: usize = 2;

/// A script's function, to call again and again.
pub(super) struct Callback<'a> {
    engine: &'a Engine,
    /// Where the script called what's calling back, for errors.
    at: Position,
    state: RefCell<State>,
}

struct State {
    global: GlobalRuntimeState,
    operations: u64,
    caches: Caches,
    /// What the calls read: the function, then what it's given.
    scope: Scope<'static>,
    /// `f.call(a)`, or with more: by how much it's given, less one.
    calls: [Option<Expr>; MOST_ARGS],
}

/// `f.call(a)` or `f.call(a, b)`, as rhai compiles it, with the slots of
/// what it reads.
fn call_of(args: usize) -> Expr {
    thread_local! {
        static CALLS: [Expr; MOST_ARGS] = std::array::from_fn(|k| {
            let script = ["let f = (); let a = (); f.call(a)", "let f = (); let a = (); let b = (); f.call(a, b)"][k];
            let ast = Engine::new_raw().compile(script).expect("a call compiles");
            match ast.statements().last() {
                Some(Stmt::Expr(call)) => (**call).clone(),
                other => unreachable!("a call compiles to {:?}", other),
            }
        });
    }
    CALLS.with(|calls| calls[args - 1].clone())
}

/// `call`, as if it were at `at` in the script.
fn placed(mut call: Expr, at: Position) -> Expr {
    if let Expr::Dot(x, _, pos) = &mut call {
        *pos = at;
        if let Expr::MethodCall(_, pos) = &mut x.rhs {
            *pos = at;
        }
    }
    call
}

impl<'a> Callback<'a> {
    pub(super) fn new(ctx: &'a NativeCallContext, f: &FnPtr) -> Self {
        let mut caches = Caches::new();
        // A call leaves as many as it finds, so there has to be one already.
        let _ = caches.fn_resolution_cache_mut();
        let mut scope = Scope::new();
        scope.push_dynamic("f", Dynamic::from(f.clone()));
        let global = ctx.global_runtime_state().clone();
        Callback { engine: ctx.engine(), at: ctx.call_position(), state: RefCell::new(State { operations: global.num_operations, global, caches, scope, calls: Default::default() }) }
    }

    /// What the function gives for `args`.
    pub(super) fn call<const N: usize>(&self, args: [Dynamic; N]) -> RhaiResult<Dynamic> {
        let State { global, operations, caches, scope, calls } = &mut *self.state.borrow_mut();
        let call = calls[N - 1].get_or_insert_with(|| placed(call_of(N), self.at));
        for (name, arg) in ["a", "b"].into_iter().zip(args) {
            scope.push_dynamic(name, arg);
        }
        // Each call counts from where the script was, as they always have.
        global.num_operations = *operations;
        #[allow(deprecated)] // rhai marks so what a later version may change.
        let given = EvalContext::new(self.engine, global, caches, scope, None).eval_expression_tree_raw(&(&*call).into(), true);
        scope.rewind(1);
        given
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use rhai::Array;

    /// What `script` gives, or how it fails and where, `each` in it calling
    /// a function with each of a list's items by `call_within_context`, then
    /// by a `Callback`.
    fn both_ways(script: &str) -> [String; 2] {
        let mut engine = Engine::new();
        engine.register_fn("each_outright", |ctx: NativeCallContext, list: Array, f: FnPtr| -> RhaiResult<Array> {
            list.into_iter().map(|x| f.call_within_context::<Dynamic>(&ctx, (x,))).collect()
        });
        engine.register_fn("each_callback", |ctx: NativeCallContext, list: Array, f: FnPtr| -> RhaiResult<Array> {
            let f = Callback::new(&ctx, &f);
            list.into_iter().map(|x| f.call([x])).collect()
        });
        engine.register_fn("sums_outright", |ctx: NativeCallContext, list: Array, f: FnPtr| -> RhaiResult<Dynamic> {
            list.into_iter().try_fold(Dynamic::from(0_i64), |sum, x| f.call_within_context::<Dynamic>(&ctx, (sum, x)))
        });
        engine.register_fn("sums_callback", |ctx: NativeCallContext, list: Array, f: FnPtr| -> RhaiResult<Dynamic> {
            let f = Callback::new(&ctx, &f);
            list.into_iter().try_fold(Dynamic::from(0_i64), |sum, x| f.call([sum, x]))
        });
        // As long as each other, so what follows is in the same place.
        ["outright", "callback"].map(|how| match engine.eval::<Dynamic>(&script.replace("HOW", how)) {
            Ok(value) => format!("{:?}", value),
            Err(e) => format!("{} at {:?}", e.to_string().replace(how, "HOW"), e.position()),
        })
    }

    #[test]
    fn a_callback_gives_what_calling_the_function_does() {
        for (script, gives) in [
            ("each_HOW([1, 2, 3], |x| x * 2)", "[2, 4, 6]"),
            // What it captures is shared with the script, and kept from
            // call to call.
            ("let n = 1; let l = each_HOW([1, 2, 3], |x| { n += x; n }); l.push(n); l", "[2, 4, 7, 7]"),
            ("let seen = []; each_HOW([1, 2], |x| { seen.push(x); seen.len() }); seen", "[1, 2]"),
            // Functions, by name too, the script's or built in.
            ("fn twice(x) { x * 2 } each_HOW([1, 2], twice)", "[2, 4]"),
            ("fn twice(x) { x * 2 } each_HOW([1, 2], Fn(\"twice\"))", "[2, 4]"),
            ("each_HOW([-1, 2], Fn(\"abs\"))", "[1, 2]"),
            ("let f = |a, x| a * 10 + x; each_HOW([1, 2], f.curry(4))", "[41, 42]"),
            // One function's calls of another, over and over, with values of
            // different types.
            ("fn half(x) { if type_of(x) == \"i64\" { x / 2 } else { x / 2.0 } } each_HOW([4, 5.0, 6, 7.0], |x| half(x))", "[2, 2.5, 3, 3.5]"),
            // Callbacks in callbacks.
            ("each_HOW([1, 2], |x| each_HOW([10, 20], |y| x + y))", "[[11, 21], [12, 22]]"),
            ("sums_HOW([1, 2, 3], |s, x| s * 10 + x)", "123"),
            ("let f = |x| x; let a = 5; let b = 6; each_HOW([1], |x| f.call(x) + a + b)", "[12]"),
        ] {
            assert_eq!(both_ways(script), [gives, gives], "{}", script);
        }
    }

    #[test]
    fn a_callback_fails_as_calling_the_function_does() {
        for script in [
            "let l = [1, 2];\neach_HOW(l, |x| if x == 2 { throw `not ${x}` } else { x })",
            "each_HOW([1], |x|\n nowhere(x))",
            "each_HOW([1], |x, y| x + y)",
            "each_HOW([1], |x| x.wide)",
            "each_HOW([1], Fn(\"nowhere\"))",
            "each_HOW([1], |x| each_HOW([x], |y| y + ()))",
            "fn again(x) { again(x) } each_HOW([1], again)",
            "sums_HOW([1, 2], |s| s)",
        ] {
            let [outright, callback] = both_ways(script);
            assert!(outright.contains(" at "), "{} gave {}", script, outright);
            assert_eq!(callback, outright, "{}", script);
        }
    }
}
