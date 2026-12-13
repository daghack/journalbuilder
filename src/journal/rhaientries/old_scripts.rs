//! Scripts written for an older API, brought up to date: the web editor
//! runs every script of a journal it loads through `convert`, so saved
//! journals keep working when a call changes shape.
//!
//! - `new_brush_style(colour, brush, size)` and `new_brush_style(colour,
//!   brush, size, options)`: a brush style's size went into its options
//!   when brushes came to give their own defaults, so it's
//!   `new_brush_style(colour, brush, #{ brush_size: size, ... })`.

/// `source` with every old call converted, and whether anything was.
pub fn convert(source: &str) -> (String, bool) {
    let out = brush_sizes(source);
    let changed = out != source;
    (out, changed)
}

const BRUSH_STYLE: &str = "new_brush_style(";

/// `new_brush_style`'s third argument, a size, moved into its options.
fn brush_sizes(source: &str) -> String {
    let mut out = String::with_capacity(source.len() + 64);
    let mut rest = 0;
    let mut from = 0;
    while let Some(found) = find_call(source, from, BRUSH_STYLE) {
        let open = found + BRUSH_STYLE.len();
        let Some((args, close)) = arguments(source, open) else {
            from = open;
            continue;
        };
        from = close + 1;
        let parts: Vec<&str> = args.iter().map(|&(a, b)| &source[a..b]).collect();
        let converted = match parts.as_slice() {
            [colour, brush, size] if !is_map(size) && !size.trim().is_empty() => {
                format!("{},{},{}#{{ brush_size: {} }}", colour, brush, leading(size), size.trim())
            }
            [colour, brush, size, options] => {
                let (colour, brush) = (*colour, *brush);
                let size = size.trim();
                let (lead, o) = (leading(options), options.trim_start());
                let o = if let Some(body) = o.strip_prefix("#{") {
                    if body.trim() == "}" {
                        format!("#{{ brush_size: {} }}", size)
                    } else if body.starts_with(['\n', '\r']) {
                        format!("#{{ brush_size: {},{}", size, body)
                    } else {
                        format!("#{{ brush_size: {}, {}", size, body.trim_start())
                    }
                } else {
                    format!("#{{ brush_size: {} }} + {}", size, o)
                };
                format!("{},{},{}{}", colour, brush, lead, o)
            }
            _ => continue,
        };
        out.push_str(&source[rest..open]);
        out.push_str(&converted);
        rest = close;
    }
    out.push_str(&source[rest..]);
    out
}

fn is_map(arg: &str) -> bool {
    arg.trim_start().starts_with("#{")
}

fn leading(arg: &str) -> &str {
    &arg[..arg.len() - arg.trim_start().len()]
}

/// The next `call` from `from` that's code: not in a string or a comment,
/// nor the end of a longer name.
fn find_call(source: &str, mut from: usize, call: &str) -> Option<usize> {
    let bytes = source.as_bytes();
    while from < bytes.len() {
        match bytes[from] {
            b'"' | b'`' | b'\'' => from = skip_string(bytes, from),
            b'/' if bytes.get(from + 1) == Some(&b'/') => from = source[from..].find('\n').map_or(bytes.len(), |n| from + n),
            b'/' if bytes.get(from + 1) == Some(&b'*') => from = source[from + 2..].find("*/").map_or(bytes.len(), |n| from + n + 4),
            _ if source[from..].starts_with(call) && !(from > 0 && is_name_byte(bytes[from - 1])) => return Some(from),
            _ => from += 1,
        }
    }
    None
}

fn is_name_byte(b: u8) -> bool {
    b.is_ascii_alphanumeric() || b == b'_'
}

/// Past the string or character opening at `at`.
fn skip_string(bytes: &[u8], at: usize) -> usize {
    let quote = bytes[at];
    let mut i = at + 1;
    while i < bytes.len() && bytes[i] != quote {
        i += if bytes[i] == b'\\' { 2 } else { 1 };
    }
    i + 1
}

/// The top-level arguments of the call whose `(` is just before `open`, as
/// byte ranges, and where its `)` is; `None` if it isn't closed.
fn arguments(source: &str, open: usize) -> Option<(Vec<(usize, usize)>, usize)> {
    let bytes = source.as_bytes();
    let (mut depth, mut args, mut start, mut i) = (0usize, Vec::new(), open, open);
    while i < bytes.len() {
        match bytes[i] {
            b'"' | b'`' | b'\'' => {
                i = skip_string(bytes, i);
                continue;
            }
            b'/' if bytes.get(i + 1) == Some(&b'/') => {
                i = source[i..].find('\n').map_or(bytes.len(), |n| i + n);
                continue;
            }
            b'(' | b'[' | b'{' => depth += 1,
            b')' | b']' | b'}' if depth == 0 => {
                args.push((start, i));
                return Some((args, i));
            }
            b')' | b']' | b'}' => depth -= 1,
            b',' if depth == 0 => {
                args.push((start, i));
                start = i + 1;
            }
            _ => {}
        }
        i += 1;
    }
    None
}

#[cfg(test)]
mod tests {
    use super::convert;

    #[test]
    fn a_brush_styles_size_goes_into_its_options() {
        for (old, new) in [
            (r#"new_brush_style(INK, "Ink Pen", 1.6)"#, r#"new_brush_style(INK, "Ink Pen", #{ brush_size: 1.6 })"#),
            (r#"new_brush_style(c, "Rough Ink", size * (0.03 + 0.01 * w), #{ min_pressure: 0.3 })"#,
                r#"new_brush_style(c, "Rough Ink", #{ brush_size: size * (0.03 + 0.01 * w), min_pressure: 0.3 })"#),
            ("new_brush_style(c, b, s, #{\n\tpool: 1 })", "new_brush_style(c, b, #{ brush_size: s,\n\tpool: 1 })"),
            ("new_brush_style(c, b, s, #{})", "new_brush_style(c, b, #{ brush_size: s })"),
            ("new_brush_style(c, b, s, o)", "new_brush_style(c, b, #{ brush_size: s } + o)"),
            (r#"new_brush_style(c, "a, b", f(1, 2))"#, r#"new_brush_style(c, "a, b", #{ brush_size: f(1, 2) })"#),
        ] {
            assert_eq!(convert(old), (new.to_string(), true));
            assert_eq!(convert(new), (new.to_string(), false), "converted twice");
        }
    }

    #[test]
    fn only_code_is_converted() {
        for same in [
            r#"new_brush_style(INK, "Ink Pen")"#,
            r#"new_brush_style(INK, "Ink Pen", #{ brush_size: 2 })"#,
            r#"caption("new_brush_style(c, b, s)")"#,
            "// new_brush_style(c, b, s)\nlet x = 1;",
            "my_new_brush_style(c, b, s)",
        ] {
            assert_eq!(convert(same), (same.to_string(), false), "{}", same);
        }
    }
}
