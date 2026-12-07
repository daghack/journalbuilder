//! `permutation::`, rearrangements of a base's symbols written as tables
//! (`table[x]` is what x becomes): their cycles, composing them, powers and
//! orders. What cycle puzzles reckon with: a rearrangement shown once and
//! "turned k times" is worked out cycle by cycle, k cut down by each
//! cycle's length. In journals and lock files alike. (`lib/permutations`
//! is the older library of the same in rhai; scripts import it as `perm`,
//! so this module is `permutation`.)

use rhai::{Array, Dynamic, Engine, Module, NativeCallContext, INT};

use crate::journal::kinds::fail;

type R<T> = Result<T, Box<rhai::EvalAltResult>>;

/// The most symbols a rearrangement moves (a symbol set's most).
const MOST: usize = 1024;

pub fn register(engine: &mut Engine) {
    let mut m = Module::new();
    m.set_native_fn("cycles", |ctx: NativeCallContext, table: Array| -> R<Array> {
        let t = read(&ctx, "cycles", &table, "the table")?;
        Ok(cycles(&t).iter().map(|c| Dynamic::from_array(ints(c))).collect())
    });
    m.set_native_fn("from_cycles", |ctx: NativeCallContext, n: INT, cycles: Array| -> R<Array> {
        let name = "permutation::from_cycles";
        if n < 1 || n as usize > MOST {
            return Err(fail(&ctx, name, format!("n should be from 1 to {}, got {}", MOST, n)));
        }
        let mut read_cycles = Vec::new();
        for (i, c) in cycles.iter().enumerate() {
            let c = c.read_lock::<Array>().ok_or_else(|| fail(&ctx, name, format!("cycles[{}] should be an array of symbols", i)))?;
            let symbols = c.iter().enumerate()
                .map(|(j, s)| s.as_int().ok().filter(|&s| s >= 0 && s < n).map(|s| s as usize)
                    .ok_or_else(|| fail(&ctx, name, format!("cycles[{}][{}] should be a symbol from 0 to {}", i, j, n - 1))))
                .collect::<R<Vec<usize>>>()?;
            read_cycles.push(symbols);
        }
        from_cycles(n as usize, &read_cycles).map(|t| ints(&t)).map_err(|e| fail(&ctx, name, e))
    });
    m.set_native_fn("compose", |ctx: NativeCallContext, a: Array, b: Array| -> R<Array> {
        let a = read(&ctx, "compose", &a, "the first")?;
        let b = read(&ctx, "compose", &b, "the second")?;
        if a.len() != b.len() {
            return Err(fail(&ctx, "permutation::compose", format!("the two should move as many symbols, got {} and {}", a.len(), b.len())));
        }
        Ok(ints(&compose(&a, &b)))
    });
    m.set_native_fn("power", |ctx: NativeCallContext, table: Array, k: INT| -> R<Array> {
        let t = read(&ctx, "power", &table, "the table")?;
        Ok(ints(&power(&t, k)))
    });
    m.set_native_fn("order", |ctx: NativeCallContext, table: Array| -> R<INT> {
        let t = read(&ctx, "order", &table, "the table")?;
        order(&t).map_err(|e| fail(&ctx, "permutation::order", e))
    });
    m.set_native_fn("inverse", |ctx: NativeCallContext, table: Array| -> R<Array> {
        let t = read(&ctx, "inverse", &table, "the table")?;
        Ok(ints(&inverse(&t)))
    });
    engine.register_static_module("permutation", m.into());
}

fn ints(values: &[usize]) -> Array {
    values.iter().map(|&v| Dynamic::from_int(v as INT)).collect()
}

/// A table read and checked: each of 0 to n - 1 once.
fn read(ctx: &NativeCallContext, name: &str, table: &Array, what: &str) -> R<Vec<usize>> {
    let name = format!("permutation::{}", name);
    read_table(table, what).map_err(|e| fail(ctx, &name, e))
}

pub fn read_table(table: &Array, what: &str) -> Result<Vec<usize>, String> {
    let n = table.len();
    if n == 0 || n > MOST {
        return Err(format!("{} should move 1 to {} symbols, got {}", what, MOST, n));
    }
    let mut seen = vec![false; n];
    let mut out = Vec::with_capacity(n);
    for (x, v) in table.iter().enumerate() {
        let y = v.as_int().ok().filter(|&y| y >= 0 && (y as usize) < n)
            .ok_or_else(|| format!("{}[{}] should be a symbol from 0 to {}, got {}", what, x, n - 1, v))? as usize;
        if seen[y] {
            return Err(format!("{} sends two symbols to {}: a rearrangement uses each once", what, y));
        }
        seen[y] = true;
        out.push(y);
    }
    Ok(out)
}

/// The cycles, each from its least symbol, in order of their least symbols;
/// a symbol left where it is is a cycle of one.
pub fn cycles(t: &[usize]) -> Vec<Vec<usize>> {
    let mut seen = vec![false; t.len()];
    let mut out = Vec::new();
    for start in 0..t.len() {
        if seen[start] {
            continue;
        }
        let mut cycle = Vec::new();
        let mut x = start;
        while !seen[x] {
            seen[x] = true;
            cycle.push(x);
            x = t[x];
        }
        out.push(cycle);
    }
    out
}

/// The rearrangement of n symbols with these cycles, each symbol going to
/// the next in its cycle and the last to the first; symbols in none stay.
pub fn from_cycles(n: usize, cycles: &[Vec<usize>]) -> Result<Vec<usize>, String> {
    let mut t: Vec<usize> = (0..n).collect();
    let mut seen = vec![None; n];
    for (i, c) in cycles.iter().enumerate() {
        for (j, &x) in c.iter().enumerate() {
            if let Some(earlier) = seen[x] {
                return Err(format!("{} is in cycles {} and {}: cycles share no symbol", x, earlier, i));
            }
            seen[x] = Some(i);
            t[x] = c[(j + 1) % c.len()];
        }
    }
    Ok(t)
}

/// a, then b: x goes to b[a[x]].
pub fn compose(a: &[usize], b: &[usize]) -> Vec<usize> {
    a.iter().map(|&y| b[y]).collect()
}

pub fn inverse(t: &[usize]) -> Vec<usize> {
    let mut out = vec![0; t.len()];
    for (x, &y) in t.iter().enumerate() {
        out[y] = x;
    }
    out
}

/// t done k times over; a negative k undoes it -k times. Cycle by cycle, so
/// any k is quick.
pub fn power(t: &[usize], k: INT) -> Vec<usize> {
    let mut out = vec![0; t.len()];
    for c in cycles(t) {
        let len = c.len() as i128;
        let step = (k as i128).rem_euclid(len) as usize;
        for (j, &x) in c.iter().enumerate() {
            out[x] = c[(j + step) % c.len()];
        }
    }
    out
}

/// How many times over brings every symbol back: the cycles' lengths' least
/// common multiple.
pub fn order(t: &[usize]) -> Result<INT, String> {
    let mut l: i128 = 1;
    for c in cycles(t) {
        let len = c.len() as i128;
        l = l / super::modular::gcd(l, len) * len;
        if l > INT::MAX as i128 {
            return Err("the order passes the largest whole number".into());
        }
    }
    Ok(l as INT)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn every_permutation(n: usize) -> Vec<Vec<usize>> {
        if n == 0 {
            return vec![vec![]];
        }
        let mut out = Vec::new();
        for p in every_permutation(n - 1) {
            for at in 0..n {
                let mut q: Vec<usize> = p.clone();
                q.insert(at, n - 1);
                out.push(q);
            }
        }
        out
    }

    fn brute_power(t: &[usize], k: usize) -> Vec<usize> {
        let mut out: Vec<usize> = (0..t.len()).collect();
        for _ in 0..k {
            out = compose(&out, t);
        }
        out
    }

    #[test]
    fn every_function_agrees_with_counting_for_small_n() {
        for n in 1..=6 {
            let id: Vec<usize> = (0..n).collect();
            for t in every_permutation(n) {
                let cs = cycles(&t);
                assert_eq!(from_cycles(n, &cs).unwrap(), t);
                assert_eq!(cs.iter().map(|c| c.len()).sum::<usize>(), n);
                for c in &cs {
                    assert_eq!(c[0], *c.iter().min().unwrap());
                }
                assert_eq!(compose(&t, &inverse(&t)), id);
                let o = order(&t).unwrap() as usize;
                assert_eq!(brute_power(&t, o), id);
                for k in 1..o {
                    assert_ne!(brute_power(&t, k), id);
                }
                for k in 0..=13 {
                    assert_eq!(power(&t, k as INT), brute_power(&t, k));
                    assert_eq!(power(&t, -(k as INT)), brute_power(&inverse(&t), k));
                }
            }
        }
    }

    #[test]
    fn huge_powers_and_orders() {
        let t = from_cycles(12, &[vec![0, 1, 2], vec![3, 4, 5, 6], vec![7, 8, 9, 10, 11]]).unwrap();
        assert_eq!(order(&t).unwrap(), 60);
        assert_eq!(power(&t, 1_000_000_000_000), power(&t, 1_000_000_000_000 % 60));
        assert_eq!(power(&t, INT::MIN), power(&t, (INT::MIN as i128).rem_euclid(60) as INT));
    }

    fn eval<T: Clone + 'static>(script: &str) -> Result<T, String> {
        let mut engine = Engine::new();
        register(&mut engine);
        engine.eval::<T>(script).map_err(|e| e.to_string())
    }

    #[test]
    fn scripts_call_them_and_their_mistakes_are_named() {
        assert!(eval::<bool>("permutation::cycles([1, 2, 0, 3, 5, 4]) == [[0, 1, 2], [3], [4, 5]]").unwrap());
        assert!(eval::<bool>("permutation::from_cycles(6, [[4, 5], [2, 0, 1]]) == [1, 2, 0, 3, 5, 4]").unwrap());
        assert!(eval::<bool>("permutation::compose([1, 2, 0], [0, 2, 1]) == [2, 1, 0]").unwrap());
        assert!(eval::<bool>("permutation::power([1, 2, 0, 4, 3], -1) == [2, 0, 1, 4, 3]").unwrap());
        assert!(eval::<bool>("permutation::inverse([1, 2, 0]) == [2, 0, 1]").unwrap());
        assert_eq!(eval::<INT>("permutation::order([1, 2, 0, 4, 3])").unwrap(), 6);
        for (script, expected) in [
            ("permutation::cycles([0, 0])", "permutation::cycles: the table sends two symbols to 0"),
            ("permutation::cycles([])", "permutation::cycles: the table should move 1 to 1024 symbols, got 0"),
            ("permutation::order([0, 3])", "permutation::order: the table[1] should be a symbol from 0 to 1, got 3"),
            ("permutation::compose([0, 1], [0])", "permutation::compose: the two should move as many symbols, got 2 and 1"),
            ("permutation::from_cycles(4, [[0, 1], [1, 2]])", "permutation::from_cycles: 1 is in cycles 0 and 1"),
            ("permutation::from_cycles(4, [[0, 4]])", "permutation::from_cycles: cycles[0][1] should be a symbol from 0 to 3"),
            ("permutation::from_cycles(0, [])", "permutation::from_cycles: n should be from 1 to 1024, got 0"),
        ] {
            let err = eval::<Dynamic>(script).unwrap_err();
            assert!(err.contains(expected), "{}: {}", script, err);
            assert!(err.contains("line 1"), "{} is placed: {}", script, err);
        }
    }
}
