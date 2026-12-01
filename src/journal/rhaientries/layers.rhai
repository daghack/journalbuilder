// Draws the objects journaledit places on an entry's pages (see
// layers.rs), with the functions scripts call, so a placed object draws
// as the script call would. Each is called from its object's own seed.

// A content item, as content(name) gives it.
fn layer_content(name) {
    content(name)
}

// A text style, its size, colour, alignment, fitting and wrapping changed
// as the object sets them: #{ style, size, color, align, fit, layout }, ()
// for the style's own. Text wraps at words unless the style or the object
// says otherwise.
fn layer_look(look) {
    let given = #{};
    if look.size != () { given.size = look.size; }
    if look.color != () { given.color = look.color; }
    let bundle = text_style(look.style, given);
    let para = #{};
    if look.align != () { para.align = look.align; }
    if look.fit { para.fit = true; }
    if look.layout != () { para.layout = look.layout; } else if bundle.paragraph.layout == () { para.layout = "words"; }
    if para.len() > 0 { bundle.paragraph = bundle.paragraph.changed(para); }
    bundle
}

// What a pen draws in: a text style's ink and hand, its colour and brush
// size changed as the object sets them: #{ style, color, brush_size }.
fn layer_pen(pen) {
    let given = #{};
    if pen.color != () { given.color = pen.color; }
    let ink = text_style(pen.style, given).style;
    if pen.brush_size != () { ink.brush_size = pen.brush_size; }
    ink
}

fn layer_words(words, marked) {
    if marked { markdown(words) } else { words }
}

// Text written inside a frame: #{ canvas, rest }.
fn layer_frame_text(words, marked, frame, look) {
    write_inside_path(layer_words(words, marked), frame, layer_look(look))
}

// Text on a path, as `mode` sets it: #{ canvas, more }, more being
// whether it ran past the path's end.
fn layer_path_text(words, marked, guide, look, mode) {
    let bundle = layer_look(look);
    if mode == "fit" {
        return #{ canvas: guide.fit_text(layer_words(words, marked), bundle), more: false };
    }
    if mode == "repeat" {
        // End to end, doubled until it runs past the path's end.
        let line = words;
        if !line.ends_with(" ") { line += " "; }
        for i in 0..16 {
            let copies = guide.fill_with_text(layer_words(line, marked), bundle);
            if copies.len() > 1 { return #{ canvas: copies[0], more: false }; }
            line += line;
        }
        throw "the path is too long for the text to be repeated along it";
    }
    let copies = guide.fill_with_text(layer_words(words, marked), bundle);
    if copies.is_empty() { return #{ canvas: new_canvas(), more: false }; }
    #{ canvas: copies[0], more: copies.len() > 1 }
}

// A path drawn with a pen.
fn layer_stroke(guide, pen) {
    new_canvas().add(guide, layer_pen(pen))
}

// One canvas of what an illustration draws.
fn layer_illustration(name, given, inputs, index) {
    let drawn = illustration(name, given).run(inputs);
    if index >= drawn.len() {
        throw `it draws ${drawn.len()} canvases, so there's no canvas ${index}`;
    }
    drawn[index]
}
