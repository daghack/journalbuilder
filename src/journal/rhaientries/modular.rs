//! `modular::`, the arithmetic of whole numbers counted round: what puzzles
//! built on n symbols reckon with (x → ax + b mod n undone by an inverse,
//! the order of a turning, primitive roots, squares, the Chinese remainder
//! theorem). In journals and lock files alike. Every answer is exact: a
//! calculation that would overflow fails instead, and lists (`units`,
//! `residues`, `primitive_roots`) stop at a million.

use rhai::{Array, Dynamic, Engine, Map, Module, NativeCallContext, INT};

use crate::journal::kinds::fail;

type R<T> = Result<T, Box<rhai::EvalAltResult>>;

/// The largest n the functions giving a list of numbers below n take.
const LIST_MOST: i128 = 1_000_000;

/// The largest n the functions that factor n take (by trial division).
const FACTOR_MOST: i128 = 1_000_000_000_000;

pub fn register(engine: &mut Engine) {
    let mut m = Module::new();
    m.set_native_fn("gcd", |ctx: NativeCallContext, a: INT, b: INT| -> R<INT> { int(&ctx, "gcd", gcd(a as i128, b as i128)) });
    m.set_native_fn("lcm", |ctx: NativeCallContext, a: INT, b: INT| -> R<INT> { int(&ctx, "lcm", lcm(a as i128, b as i128)) });
    m.set_native_fn("bezout", |ctx: NativeCallContext, a: INT, b: INT| -> R<Array> {
        let (g, x, y) = bezout(a as i128, b as i128);
        ints(&ctx, "bezout", &[g, x, y])
    });
    m.set_native_fn("reduce", |ctx: NativeCallContext, a: INT, n: INT| -> R<INT> {
        at_least(&ctx, "reduce", n, 1)?;
        Ok(reduce(a as i128, n as i128) as INT)
    });
    m.set_native_fn("inverse", |ctx: NativeCallContext, a: INT, n: INT| -> R<INT> {
        modulus(&ctx, "inverse", n)?;
        inverse(a as i128, n as i128).map(|x| x as INT).map_err(|e| fail(&ctx, "modular::inverse", e))
    });
    m.set_native_fn("power", |ctx: NativeCallContext, a: INT, k: INT, n: INT| -> R<INT> {
        modulus(&ctx, "power", n)?;
        power(a as i128, k as i128, n as i128).map(|x| x as INT).map_err(|e| fail(&ctx, "modular::power", e))
    });
    m.set_native_fn("units", |ctx: NativeCallContext, n: INT| -> R<Array> {
        listed(&ctx, "units", n)?;
        ints(&ctx, "units", &units(n as i128))
    });
    m.set_native_fn("totient", |ctx: NativeCallContext, n: INT| -> R<INT> {
        factorable(&ctx, "totient", n, 1)?;
        int(&ctx, "totient", totient(n as i128))
    });
    m.set_native_fn("factors", |ctx: NativeCallContext, n: INT| -> R<Array> {
        factorable(&ctx, "factors", n, 1)?;
        ints(&ctx, "factors", &factors(n as i128))
    });
    m.set_native_fn("is_prime", |n: INT| -> R<bool> { Ok(is_prime(n as i128)) });
    m.set_native_fn("order", |ctx: NativeCallContext, a: INT, n: INT| -> R<INT> {
        factorable(&ctx, "order", n, 2)?;
        order(a as i128, n as i128).map(|k| k as INT).map_err(|e| fail(&ctx, "modular::order", e))
    });
    m.set_native_fn("primitive_roots", |ctx: NativeCallContext, n: INT| -> R<Array> {
        listed(&ctx, "primitive_roots", n)?;
        ints(&ctx, "primitive_roots", &primitive_roots(n as i128))
    });
    m.set_native_fn("residues", |ctx: NativeCallContext, n: INT| -> R<Array> {
        listed(&ctx, "residues", n)?;
        ints(&ctx, "residues", &residues(n as i128))
    });
    m.set_native_fn("crt", |ctx: NativeCallContext, remainders: Array, moduli: Array| -> R<Map> {
        let whole = |values: &Array, what: &str| -> R<Vec<i128>> {
            values.iter().enumerate()
                .map(|(i, v)| v.as_int().map(|v| v as i128).map_err(|_| fail(&ctx, "modular::crt", format!("{}[{}] should be a whole number, got {}", what, i, v.type_name()))))
                .collect()
        };
        let (remainders, moduli) = (whole(&remainders, "remainders")?, whole(&moduli, "moduli")?);
        let (value, modulus) = crt(&remainders, &moduli).map_err(|e| fail(&ctx, "modular::crt", e))?;
        let mut found = Map::new();
        found.insert("value".into(), Dynamic::from(int(&ctx, "crt", value)?));
        found.insert("modulus".into(), Dynamic::from(int(&ctx, "crt", modulus)?));
        Ok(found)
    });
    engine.register_static_module("modular", m.into());
}

// ---- checks and conversions ----

fn int(ctx: &NativeCallContext, name: &str, value: i128) -> R<INT> {
    INT::try_from(value).map_err(|_| fail(ctx, &format!("modular::{}", name), format!("the answer, {}, is too big for a whole number", value)))
}

fn ints(ctx: &NativeCallContext, name: &str, values: &[i128]) -> R<Array> {
    values.iter().map(|v| int(ctx, name, *v).map(Dynamic::from)).collect()
}

fn at_least(ctx: &NativeCallContext, name: &str, n: INT, least: INT) -> R<()> {
    if n < least {
        return Err(fail(ctx, &format!("modular::{}", name), format!("n should be at least {}, got {}", least, n)));
    }
    Ok(())
}

/// A modulus: at least 2.
fn modulus(ctx: &NativeCallContext, name: &str, n: INT) -> R<()> {
    at_least(ctx, name, n, 2)
}

/// A modulus for a list of the numbers below it: 2 to a million.
fn listed(ctx: &NativeCallContext, name: &str, n: INT) -> R<()> {
    modulus(ctx, name, n)?;
    if n as i128 > LIST_MOST {
        return Err(fail(ctx, &format!("modular::{}", name), format!("n should be at most {} for a list, got {}", LIST_MOST, n)));
    }
    Ok(())
}

/// A number to factor: `least` up to a million million.
fn factorable(ctx: &NativeCallContext, name: &str, n: INT, least: INT) -> R<()> {
    at_least(ctx, name, n, least)?;
    if n as i128 > FACTOR_MOST {
        return Err(fail(ctx, &format!("modular::{}", name), format!("n should be at most {} to factor, got {}", FACTOR_MOST, n)));
    }
    Ok(())
}

// ---- the arithmetic, in i128 so nothing an i64 holds overflows ----

/// The greatest common divisor, at least 0.
pub fn gcd(a: i128, b: i128) -> i128 {
    let (mut a, mut b) = (a.abs(), b.abs());
    while b != 0 {
        (a, b) = (b, a % b);
    }
    a
}

/// The least common multiple, at least 0 (0 if either is).
pub fn lcm(a: i128, b: i128) -> i128 {
    if a == 0 || b == 0 { 0 } else { (a / gcd(a, b) * b).abs() }
}

/// `(g, x, y)` with `a·x + b·y = g = gcd(a, b)`.
pub fn bezout(a: i128, b: i128) -> (i128, i128, i128) {
    let (mut r0, mut r1) = (a, b);
    let (mut s0, mut s1) = (1, 0);
    let (mut t0, mut t1) = (0, 1);
    while r1 != 0 {
        let q = r0 / r1;
        (r0, r1) = (r1, r0 - q * r1);
        (s0, s1) = (s1, s0 - q * s1);
        (t0, t1) = (t1, t0 - q * t1);
    }
    if r0 < 0 { (-r0, -s0, -t0) } else { (r0, s0, t0) }
}

/// `a` counted round `n`: from 0 to n - 1, whatever a's sign.
pub fn reduce(a: i128, n: i128) -> i128 {
    a.rem_euclid(n)
}

/// The x in 0..n with a·x ≡ 1 (mod n), if a shares no factor with n.
pub fn inverse(a: i128, n: i128) -> Result<i128, String> {
    let (g, x, _) = bezout(reduce(a, n), n);
    if g != 1 {
        return Err(format!("{} has no inverse mod {}: both divide by {}", a, n, g));
    }
    Ok(reduce(x, n))
}

/// a to the k, mod n; a negative k through a's inverse.
pub fn power(a: i128, k: i128, n: i128) -> Result<i128, String> {
    let (mut base, mut k) = if k < 0 {
        (inverse(a, n).map_err(|e| format!("{}, so it has no negative powers", e))?, -k)
    } else {
        (reduce(a, n), k)
    };
    let mut result = 1 % n;
    while k > 0 {
        if k & 1 == 1 {
            result = result * base % n;
        }
        base = base * base % n;
        k >>= 1;
    }
    Ok(result)
}

/// The numbers from 1 to n - 1 that share no factor with n.
pub fn units(n: i128) -> Vec<i128> {
    (1..n).filter(|x| gcd(*x, n) == 1).collect()
}

/// n's prime factors, each as many times as it divides n, smallest first.
pub fn factors(n: i128) -> Vec<i128> {
    let (mut n, mut found, mut p) = (n, Vec::new(), 2);
    while p * p <= n {
        while n % p == 0 {
            found.push(p);
            n /= p;
        }
        p += if p == 2 { 1 } else { 2 };
    }
    if n > 1 {
        found.push(n);
    }
    found
}

fn distinct(factors: Vec<i128>) -> Vec<i128> {
    let mut primes = factors;
    primes.dedup();
    primes
}

/// How many of 1..=n share no factor with n.
pub fn totient(n: i128) -> i128 {
    distinct(factors(n)).iter().fold(n, |phi, p| phi / p * (p - 1))
}

/// Whether n is prime (Miller–Rabin with the bases that decide every
/// 64-bit number).
pub fn is_prime(n: i128) -> bool {
    if n < 2 {
        return false;
    }
    const BASES: [i128; 12] = [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37];
    for p in BASES {
        if n % p == 0 {
            return n == p;
        }
    }
    let (mut d, mut s) = (n - 1, 0);
    while d % 2 == 0 {
        d /= 2;
        s += 1;
    }
    'bases: for a in BASES {
        let mut x = power(a, d, n).expect("a positive power");
        if x == 1 || x == n - 1 {
            continue;
        }
        for _ in 1..s {
            x = x * x % n;
            if x == n - 1 {
                continue 'bases;
            }
        }
        return false;
    }
    true
}

/// The least k ≥ 1 with a to the k ≡ 1 (mod n), for a unit a.
pub fn order(a: i128, n: i128) -> Result<i128, String> {
    let g = gcd(reduce(a, n), n);
    if g != 1 {
        return Err(format!("{} isn't a unit mod {} (both divide by {}), so it has no order", a, n, g));
    }
    let phi = totient(n);
    let mut k = phi;
    for p in distinct(factors(phi)) {
        while k % p == 0 && power(a, k / p, n)? == 1 {
            k /= p;
        }
    }
    Ok(k)
}

/// The units whose powers are every unit, smallest first: there are some
/// only for 2, 4, a power of an odd prime, or twice one.
pub fn primitive_roots(n: i128) -> Vec<i128> {
    let odd = if n % 2 == 0 { n / 2 } else { n };
    let has_roots = n == 2 || n == 4 || (odd % 2 == 1 && odd > 1 && distinct(factors(odd)).len() == 1);
    if !has_roots {
        return Vec::new();
    }
    let phi = totient(n);
    let Some(g) = units(n).into_iter().find(|u| order(*u, n) == Ok(phi)) else { return Vec::new() };
    let mut roots: Vec<i128> = (1..=phi).filter(|k| gcd(*k, phi) == 1).map(|k| power(g, k, n).expect("a positive power")).collect();
    roots.sort();
    roots
}

/// The squares mod n, 0 among them, smallest first.
pub fn residues(n: i128) -> Vec<i128> {
    let mut squares: Vec<i128> = (0..n).map(|x| x * x % n).collect();
    squares.sort();
    squares.dedup();
    squares
}

/// The least value ≥ 0 leaving each remainder over its modulus, and the
/// modulus it repeats with (the moduli's lcm). They needn't be coprime.
pub fn crt(remainders: &[i128], moduli: &[i128]) -> Result<(i128, i128), String> {
    if remainders.len() != moduli.len() || moduli.is_empty() {
        return Err(format!("give as many remainders as moduli, at least one: got {} remainders and {} moduli", remainders.len(), moduli.len()));
    }
    if let Some((i, m)) = moduli.iter().enumerate().find(|(_, m)| **m < 1) {
        return Err(format!("moduli[{}] should be at least 1, got {}", i, m));
    }
    let (mut value, mut modulus) = (0i128, 1i128);
    for (r, m) in remainders.iter().zip(moduli) {
        let r = reduce(*r, *m);
        let (g, x, _) = bezout(modulus, *m);
        if (r - value) % g != 0 {
            return Err(format!("no number leaves {} over {} and {} over {}", value, modulus, r, m));
        }
        let whole = modulus / g * m;
        if whole > INT::MAX as i128 {
            return Err(format!("the moduli's least common multiple passes {}", INT::MAX));
        }
        // value + modulus·t ≡ r (mod m): t ≡ (r - value)/g · x (mod m/g).
        let t = reduce((r - value) / g % (m / g) * reduce(x, m / g), m / g);
        value = reduce(value + modulus * t, whole);
        modulus = whole;
    }
    Ok((value, modulus))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn brute_order(a: i128, n: i128) -> i128 {
        (1..=n).find(|k| power(a, *k, n).unwrap() == 1).unwrap()
    }

    #[test]
    fn every_function_agrees_with_counting_for_small_n() {
        for n in 2..=30i128 {
            let us = units(n);
            assert_eq!(totient(n) as usize, us.len(), "totient({})", n);
            for a in -40..=40i128 {
                assert_eq!(reduce(a, n), ((a % n) + n) % n);
                let (g, x, y) = bezout(a, n);
                assert_eq!(a * x + n * y, g, "bezout({}, {})", a, n);
                assert_eq!(g, (1..=n).filter(|d| a % d == 0 && n % d == 0).max().unwrap(), "gcd({}, {})", a, n);
                match inverse(a, n) {
                    Ok(x) => assert_eq!(reduce(a * x, n), 1, "{}⁻¹ mod {}", a, n),
                    Err(_) => assert_ne!(gcd(a, n), 1),
                }
                for k in -5..=12i128 {
                    let expected = if k >= 0 {
                        (0..k).fold(1 % n, |p, _| p * reduce(a, n) % n)
                    } else {
                        match inverse(a, n) { Ok(i) => (0..-k).fold(1 % n, |p, _| p * i % n), Err(_) => { assert!(power(a, k, n).is_err()); continue; } }
                    };
                    assert_eq!(power(a, k, n).unwrap(), expected, "{}^{} mod {}", a, k, n);
                }
            }
            for &u in &us {
                let k = order(u, n).unwrap();
                assert_eq!(k, brute_order(u, n), "order of {} mod {}", u, n);
                assert_eq!(totient(n) % k, 0, "the order divides φ");
            }
            let roots = primitive_roots(n);
            let brute: Vec<i128> = us.iter().copied().filter(|u| brute_order(*u, n) == totient(n)).collect();
            assert_eq!(roots, brute, "primitive roots of {}", n);
            let odd = if n % 2 == 0 { n / 2 } else { n };
            let expected = n == 2 || n == 4 || (odd % 2 == 1 && distinct(factors(odd)).len() == 1);
            assert_eq!(!roots.is_empty(), expected, "whether {} has primitive roots", n);
            let mut squares: Vec<i128> = (0..n).map(|x| x * x % n).collect();
            squares.sort();
            squares.dedup();
            assert_eq!(residues(n), squares);
            assert_eq!(factors(n).iter().product::<i128>(), n);
            assert!(factors(n).iter().all(|p| is_prime(*p)));
        }
        assert_eq!(residues(7), vec![0, 1, 2, 4]);
        assert_eq!(primitive_roots(7), vec![3, 5]);
        assert_eq!(totient(1), 1);
        assert_eq!(factors(1), Vec::<i128>::new());
        assert_eq!(lcm(4, 6), 12);
        assert_eq!(lcm(0, 6), 0);
    }

    #[test]
    fn primes_to_a_thousand_and_beyond() {
        for n in -5..=1000i128 {
            let brute = n >= 2 && (2..n).all(|d| n % d != 0);
            assert_eq!(is_prime(n), brute, "{}", n);
        }
        assert!(is_prime(1_000_000_007));
        assert!(is_prime(9_223_372_036_854_775_783), "the largest prime an i64 holds");
        assert!(!is_prime(3_215_031_751), "a strong pseudoprime to 2, 3, 5 and 7");
    }

    #[test]
    fn the_chinese_remainder_theorem() {
        for moduli in [[3, 5, 7], [4, 6, 9], [2, 2, 3], [12, 18, 8]] {
            let modulus = moduli.iter().fold(1, |l, m| lcm(l, *m));
            for x in 0..modulus {
                let remainders: Vec<i128> = moduli.iter().map(|m| x % m).collect();
                assert_eq!(crt(&remainders, &moduli).unwrap(), (x, modulus), "{:?} over {:?}", remainders, moduli);
            }
        }
        assert_eq!(crt(&[-1, 9], &[5, 7]).unwrap(), (9, 35), "remainders are counted round first");
        assert_eq!(crt(&[1, 2], &[4, 6]).unwrap_err(), "no number leaves 1 over 4 and 2 over 6");
        assert!(crt(&[1], &[0]).unwrap_err().contains("moduli[0] should be at least 1"));
        assert!(crt(&[1, 2], &[3]).unwrap_err().contains("as many remainders as moduli"));
        assert!(crt(&[0, 0], &[4_000_000_007, 4_000_000_009]).unwrap_err().contains("least common multiple passes"));
    }

    fn eval<T: Clone + 'static>(script: &str) -> Result<T, String> {
        let mut engine = Engine::new();
        register(&mut engine);
        engine.eval::<T>(script).map_err(|e| e.to_string())
    }

    #[test]
    fn scripts_call_them_and_their_mistakes_are_named() {
        assert_eq!(eval::<INT>("modular::inverse(5, 27)").unwrap(), 11);
        assert_eq!(eval::<INT>("modular::power(3, -1, 7)").unwrap(), 5);
        assert_eq!(eval::<INT>("modular::reduce(-3, 7)").unwrap(), 4);
        assert_eq!(eval::<INT>("modular::order(2, 7)").unwrap(), 3);
        assert_eq!(eval::<INT>("modular::totient(27)").unwrap(), 18);
        assert_eq!(eval::<INT>("modular::gcd(-12, 18) + modular::lcm(4, 6)").unwrap(), 18);
        assert!(eval::<bool>("modular::is_prime(97) && !modular::is_prime(91)").unwrap());
        assert!(eval::<bool>("modular::units(8) == [1, 3, 5, 7] && modular::factors(360) == [2, 2, 2, 3, 3, 5]").unwrap());
        assert!(eval::<bool>("modular::primitive_roots(7) == [3, 5] && modular::primitive_roots(8) == [] && modular::residues(7) == [0, 1, 2, 4]").unwrap());
        assert!(eval::<bool>("modular::bezout(240, 46) == [2, -9, 47]").unwrap());
        assert!(eval::<bool>("let c = modular::crt([2, 3, 2], [3, 5, 7]); c.value == 23 && c.modulus == 105").unwrap());
        for (script, expected) in [
            ("modular::inverse(6, 27)", "modular::inverse: 6 has no inverse mod 27: both divide by 3"),
            ("modular::order(3, 12)", "modular::order: 3 isn't a unit mod 12 (both divide by 3), so it has no order"),
            ("modular::power(2, -1, 4)", "modular::power: 2 has no inverse mod 4: both divide by 2, so it has no negative powers"),
            ("modular::inverse(3, 1)", "modular::inverse: n should be at least 2, got 1"),
            ("modular::reduce(3, 0)", "modular::reduce: n should be at least 1, got 0"),
            ("modular::units(2000000)", "modular::units: n should be at most 1000000 for a list, got 2000000"),
            ("modular::factors(0)", "modular::factors: n should be at least 1, got 0"),
            ("modular::totient(2000000000000)", "modular::totient: n should be at most 1000000000000 to factor"),
            ("modular::crt([1, 2], [4, 6])", "modular::crt: no number leaves 1 over 4 and 2 over 6"),
            ("modular::crt([1, \"a\"], [4, 6])", "modular::crt: remainders[1] should be a whole number"),
            ("modular::lcm(9223372036854775807, 9223372036854775806)", "modular::lcm: the answer"),
        ] {
            let err = eval::<Dynamic>(script).unwrap_err();
            assert!(err.contains(expected), "{}: {}", script, err);
            assert!(err.contains("line 1"), "{} is placed: {}", script, err);
        }
    }
}
