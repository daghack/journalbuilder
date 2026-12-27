// The Venom Physic: its bones, a person's and a serpent's.
// import "lib/venom_first_bones" as bones;

import "lib/venom_first_kit" as kit;

// A person's backbone from the front, from `top` down to `foot`, `n` bones
// of it, `w` the half width of the lowest, drawn onto c from the foot up.
fn backbone(c, top, foot, n, w, o) {
	let o = #{ ink: kit::ink(), gap: 2.6 } + o;
	let step = (foot - top) / n;
	let l = step.length();
	let t = step / l;
	let r = vec2(-t.y, t.x);
	let i = n - 1;
	while i >= 0 {
		let u = i * 1.0 / (n - 1);
		let _w = w * (0.50 + 0.50 * u);
		let a = top + step * i;
		// the wings either side
		for m in [1, -1] {
			let root = a + t * (l * 0.42) + r * (m * _w * 0.7);
			let far = root + r * (m * _w * (1.15 - 0.25 * u)) - t * (l * (0.28 - 0.1 * u));
			let wing = kit::body([root, root + (far - root) * 0.55 + t * (l * 0.08), far], |x| l * (0.17 - 0.07 * (x * PI()).sin() + 0.05 * kit::ramp(x, 0.7, 1.0)) * (1.0 - 0.6 * kit::ramp(x, 0.9, 1.0)), 2.0);
			kit::lay(c, wing, #{ gap: o.gap, tint: kit::wash_bone(), extra: |s, v, p| 0.10 });
		}
		// the disc under it, and the bone
		let disc = kit::body([a + t * (l * 0.80), a + t * (l * 1.02)], |x| _w * (0.90 + 0.10 * (x * PI()).sin()), 1.5);
		kit::lay(c, disc, #{ gap: 1.8, extra: |s, v, p| 0.45, tint: kit::wash_flesh(), rim: 0.6 });
		let bone = kit::body([a, a + t * (l * 0.42), a + t * (l * 0.84)], |x| _w * (1.0 - 0.24 * (x * PI()).sin()) * (0.90 + 0.10 * kit::ramp(kit::clamp(min(x, 1.0 - x), 0.0, 1.0), 0.0, 0.08)), 1.5);
		kit::lay(c, bone, #{ gap: o.gap * 0.9, tint: kit::wash_bone(), extra: |s, v, p| if s < 3.0 || s > bone.len - 3.0 { 0.3 } else { 0.0 } });
		let pore = a + t * (l * 0.46) + r * (_w * 0.12);
		c.add(new_ellipse(pore, _w * 0.07, l * 0.05).flood(#{ color: o.ink }));
		i -= 1;
	}
}
