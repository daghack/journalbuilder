//! A tidy tree: each node over its children, generations in rows, every
//! subtree packed as close beside its neighbours as their widths allow, a
//! parent centred over its first and last child. `graph::tree` lays out a
//! Graph's ways from parent to child with it, for lineages.

/// Which way generations run.
#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Direction {
    Down,
    Up,
    Right,
    Left,
}

impl Direction {
    pub const NAMES: [&'static str; 4] = ["down", "up", "right", "left"];

    pub fn named(name: &str) -> Option<Direction> {
        Some(match name {
            "down" => Direction::Down,
            "up" => Direction::Up,
            "right" => Direction::Right,
            "left" => Direction::Left,
            _ => return None,
        })
    }

    fn across(self) -> bool {
        matches!(self, Direction::Right | Direction::Left)
    }
}

pub struct TreeSettings {
    /// Room between neighbours in a generation, and twice it between trees.
    pub gap: f64,
    /// Room between one generation's row and the next.
    pub level_gap: f64,
    pub direction: Direction,
}

pub struct TreeEdge {
    /// Which of the given edges it is.
    pub index: usize,
    pub from: usize,
    pub to: usize,
    /// Whether it's the child's way down from its parent (its first edge in
    /// that doesn't make a loop), or one more: a second parent, a way back.
    pub tree: bool,
    /// Its line: down from the parent's box to halfway to the child's row,
    /// across, and down to the child's box.
    pub points: Vec<(f64, f64)>,
}

pub struct TreeLayout {
    /// Each node's box's middle.
    pub points: Vec<(f64, f64)>,
    /// The width and height used, from (0, 0).
    pub size: (f64, f64),
    /// Each node's generation, 0 for a root.
    pub depths: Vec<usize>,
    pub edges: Vec<TreeEdge>,
}

/// Lays out nodes of `sizes` (width, height) joined by `edges` (parent,
/// child) as a forest.
pub fn lay_out_tree(sizes: &[(f64, f64)], edges: &[(usize, usize)], s: &TreeSettings) -> TreeLayout {
    let n = sizes.len();
    let mut parent: Vec<Option<usize>> = vec![None; n];
    let mut tree_edge = vec![false; edges.len()];
    let is_ancestor = |parent: &[Option<usize>], a: usize, mut b: usize| -> bool {
        loop {
            if a == b {
                return true;
            }
            match parent[b] {
                Some(p) => b = p,
                None => return false,
            }
        }
    };
    for (e, &(from, to)) in edges.iter().enumerate() {
        if from < n && to < n && from != to && parent[to].is_none() && !is_ancestor(&parent, to, from) {
            parent[to] = Some(from);
            tree_edge[e] = true;
        }
    }
    let mut children: Vec<Vec<usize>> = vec![Vec::new(); n];
    for (e, &(from, to)) in edges.iter().enumerate() {
        if tree_edge[e] {
            children[from].push(to);
        }
    }
    let roots: Vec<usize> = (0..n).filter(|&v| parent[v].is_none()).collect();
    // Along: down the generations; breadth: across them.
    let (breadth, length): (Vec<f64>, Vec<f64>) = sizes.iter().map(|&(w, h)| if s.direction.across() { (h, w) } else { (w, h) }).unzip();
    let mut depths = vec![0usize; n];
    let mut stack: Vec<usize> = roots.clone();
    while let Some(v) = stack.pop() {
        for &c in &children[v] {
            depths[c] = depths[v] + 1;
            stack.push(c);
        }
    }

    // Each subtree's contour, a (left, right) a generation, about its root.
    let mut offset = vec![0.0f64; n];
    fn pack(subtrees: &[Vec<(f64, f64)>], gap: f64) -> (Vec<f64>, Vec<(f64, f64)>) {
        let mut placed: Vec<f64> = Vec::new();
        let mut merged: Vec<(f64, f64)> = Vec::new();
        for contour in subtrees {
            let shift = if merged.is_empty() {
                0.0
            } else {
                merged.iter().zip(contour).map(|(a, b)| a.1 + gap - b.0).fold(f64::MIN, f64::max)
            };
            placed.push(shift);
            for (d, &(l, r)) in contour.iter().enumerate() {
                if d < merged.len() {
                    merged[d] = (merged[d].0.min(l + shift), merged[d].1.max(r + shift));
                } else {
                    merged.push((l + shift, r + shift));
                }
            }
        }
        (placed, merged)
    }
    fn contour(v: usize, children: &[Vec<usize>], breadth: &[f64], gap: f64, offset: &mut [f64]) -> Vec<(f64, f64)> {
        let half = breadth[v] / 2.0;
        if children[v].is_empty() {
            return vec![(-half, half)];
        }
        let subtrees: Vec<Vec<(f64, f64)>> = children[v].iter().map(|&c| contour(c, children, breadth, gap, offset)).collect();
        let (placed, merged) = pack(&subtrees, gap);
        let middle = (placed[0] + placed[placed.len() - 1]) / 2.0;
        for (&c, &p) in children[v].iter().zip(&placed) {
            offset[c] = p - middle;
        }
        let mut out = vec![(-half, half)];
        out.extend(merged.iter().map(|&(l, r)| (l - middle, r - middle)));
        out
    }
    let forest: Vec<Vec<(f64, f64)>> = roots.iter().map(|&r| contour(r, &children, &breadth, s.gap, &mut offset)).collect();
    let (placed, _) = pack(&forest, 2.0 * s.gap);
    let mut across = vec![0.0f64; n];
    let mut stack: Vec<usize> = Vec::new();
    for (&r, &p) in roots.iter().zip(&placed) {
        across[r] = p;
        stack.push(r);
    }
    while let Some(v) = stack.pop() {
        for &c in &children[v] {
            across[c] = across[v] + offset[c];
            stack.push(c);
        }
    }
    let least = (0..n).map(|v| across[v] - breadth[v] / 2.0).fold(f64::MAX, f64::min);
    let most = (0..n).map(|v| across[v] + breadth[v] / 2.0).fold(f64::MIN, f64::max);
    for a in across.iter_mut() {
        *a -= least;
    }
    let rows = depths.iter().copied().max().map_or(0, |d| d + 1);
    let mut row_length = vec![0.0f64; rows];
    for v in 0..n {
        row_length[depths[v]] = row_length[depths[v]].max(length[v]);
    }
    let mut row_start = vec![0.0f64; rows];
    for d in 1..rows {
        row_start[d] = row_start[d - 1] + row_length[d - 1] + s.level_gap;
    }
    let total = if rows == 0 { 0.0 } else { row_start[rows - 1] + row_length[rows - 1] };
    let along: Vec<f64> = (0..n).map(|v| row_start[depths[v]] + row_length[depths[v]] / 2.0).collect();
    let flip = matches!(s.direction, Direction::Up | Direction::Left);
    let place = |a: f64, b: f64| -> (f64, f64) {
        let a = if flip { total - a } else { a };
        if s.direction.across() { (a, b) } else { (b, a) }
    };
    let points: Vec<(f64, f64)> = (0..n).map(|v| place(along[v], across[v])).collect();
    // A line's way down past the rows between its ends: the free place
    // nearest halfway between them, clear of every box in those rows.
    let clear_of = |rows: std::ops::RangeInclusive<usize>, target: f64| -> f64 {
        let taken: Vec<(f64, f64)> = (0..n).filter(|&v| rows.contains(&depths[v]))
            .map(|v| (across[v] - breadth[v] / 2.0 - s.gap / 2.0, across[v] + breadth[v] / 2.0 + s.gap / 2.0)).collect();
        let free = |x: f64| taken.iter().all(|&(a, b)| x <= a || x >= b);
        std::iter::once(target).chain(taken.iter().flat_map(|&(a, b)| [a, b])).filter(|&x| free(x))
            .min_by(|a, b| (a - target).abs().total_cmp(&(b - target).abs())).unwrap_or(target)
    };
    let edges = edges.iter().enumerate().filter(|(_, e)| e.0 < n && e.1 < n && e.0 != e.1).map(|(index, &(from, to))| {
        let start = along[from] + length[from] / 2.0;
        let end = along[to] - length[to] / 2.0;
        let (df, dt) = (depths[from], depths[to]);
        // Halfway into the gap under the parent's row, and over the child's;
        // an extra way a quarter of the gap further, so it doesn't run
        // along the tree's bars.
        let (out, into) = if tree_edge[index] { (0.5, 0.5) } else { (0.75, 0.25) };
        let below = row_start[df] + row_length[df] + s.level_gap * out;
        let above = row_start[dt] - s.level_gap * into;
        // An extra way leaves its parent and meets its child off their
        // middles, toward each other, clear of the tree's own lines.
        let (mut leave, mut meet) = (across[from], across[to]);
        if !tree_edge[index] {
            let toward = if across[to] >= across[from] { 1.0 } else { -1.0 };
            leave += toward * breadth[from] * 0.3;
            meet -= toward * breadth[to] * 0.3;
        }
        let mut path = vec![(start, leave), (below, leave)];
        if dt != df + 1 {
            let rows = if dt > df { df + 1..=dt - 1 } else { dt..=df };
            let x = clear_of(rows, (leave + meet) / 2.0);
            path.push((below, x));
            path.push((above, x));
        }
        path.push((above, meet));
        path.push((end, meet));
        path.dedup_by(|a, b| (a.0 - b.0).abs() < 1e-9 && (a.1 - b.1).abs() < 1e-9);
        TreeEdge { index, from, to, tree: tree_edge[index], points: path.iter().map(|&(a, b)| place(a, b)).collect() }
    }).collect();
    let breadth_total = if n == 0 { 0.0 } else { most - least };
    let size = if s.direction.across() { (total, breadth_total) } else { (breadth_total, total) };
    TreeLayout { points, size, depths, edges }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn settings(direction: Direction) -> TreeSettings {
        TreeSettings { gap: 10.0, level_gap: 20.0, direction }
    }

    #[test]
    fn parents_sit_over_their_children_in_rows() {
        // 0 has 1 and 2; 1 has 3.
        let laid = lay_out_tree(&[(40.0, 10.0); 4], &[(0, 1), (0, 2), (1, 3)], &settings(Direction::Down));
        assert_eq!(laid.depths, vec![0, 1, 1, 2]);
        let p = &laid.points;
        assert!((p[0].0 - (p[1].0 + p[2].0) / 2.0).abs() < 1e-9, "a parent over its children's middle");
        assert!((p[2].0 - p[1].0 - 50.0).abs() < 1e-9, "siblings a gap apart");
        assert!((p[1].1 - p[0].1 - 30.0).abs() < 1e-9 && (p[3].1 - p[1].1 - 30.0).abs() < 1e-9);
        assert_eq!(laid.size, (90.0, 70.0));
        let e = &laid.edges[0];
        assert!(e.tree && e.points.len() == 4 && (e.points[1].1 - 20.0).abs() < 1e-9, "down to halfway, across, down");
    }

    #[test]
    fn loops_and_second_parents_are_extra_edges() {
        let laid = lay_out_tree(&[(10.0, 10.0); 3], &[(0, 1), (1, 2), (2, 0), (0, 2)], &settings(Direction::Right));
        let tree: Vec<bool> = laid.edges.iter().map(|e| e.tree).collect();
        assert_eq!(tree, vec![true, true, false, false]);
        assert!(laid.points[1].0 > laid.points[0].0, "generations run right");
    }

    #[test]
    fn a_second_parent_goes_round_the_rows_between() {
        // 0 has 1, 1 has 2; 3 has 4, and is 2's second parent, two rows up:
        // its line passes the middle row clear of 1 and 4.
        let laid = lay_out_tree(&[(40.0, 10.0); 5], &[(0, 1), (1, 2), (3, 4), (3, 2)], &settings(Direction::Down));
        let extra = laid.edges.iter().find(|e| !e.tree).unwrap();
        assert_eq!(extra.points.len(), 6, "down, across, down past the row, across, down");
        let x = extra.points[2].0;
        for v in [1, 4] {
            assert!((x - laid.points[v].0).abs() >= 25.0, "clear of {}'s box and half a gap", v);
        }
    }

    #[test]
    fn subtrees_pack_by_their_contours() {
        // Two roots, each with a wide child: the roots stay apart by their
        // children, not just themselves.
        let sizes = [(10.0, 10.0), (10.0, 10.0), (100.0, 10.0), (100.0, 10.0)];
        let laid = lay_out_tree(&sizes, &[(0, 2), (1, 3)], &settings(Direction::Down));
        assert!((laid.points[3].0 - laid.points[2].0 - 120.0).abs() < 1e-9, "trees two gaps apart at their widest");
    }
}
