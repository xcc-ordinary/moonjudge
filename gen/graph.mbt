// Random connected simple graphs for stress testing.

///|
/// Canonical key of an unordered pair {u, v} with 1 <= u, v <= n.
fn pair_key(u : Int64, v : Int64, n : Int64) -> Int64 {
  if u < v {
    u * n + v
  } else {
    v * n + u
  }
}

///|
/// Generate a random connected simple undirected graph on vertices `1..n`
/// with exactly `m` edges (no self loops, no duplicate edges).
/// A random labeled tree guarantees connectivity; the remaining `m - (n-1)`
/// edges are sampled uniformly from the unused pairs. When more than half of
/// the unused pairs are needed, the complement is sampled instead and the
/// rest enumerated, so both sparse and dense graphs stay efficient.
/// Edge orientations and order are randomized. Aborts on invalid `n` / `m`.
pub fn Rng::connected_graph(
  self : Rng,
  n : Int32,
  m : Int64,
) -> Array[(Int64, Int64)] {
  if n < 1 {
    abort("connected_graph: n must be >= 1")
  }
  let nn = n.to_int64()
  let cap = nn * (nn - 1L) / 2L
  let min_edges = nn - 1L
  if m < min_edges || m > cap {
    abort("connected_graph: m out of range [\{min_edges}, \{cap}]")
  }
  let used : Map[Int64, Bool] = Map([])
  let edges : Array[(Int64, Int64)] = []
  for e in self.tree(n) {
    let (u, v) = e
    used[pair_key(u, v, nn)] = true
    edges.push(e)
  }
  let k = m - min_edges
  let free = cap - min_edges
  if k <= free / 2L {
    let mut added = 0L
    while added < k {
      let u = self.next_int(1L, nn)
      let v = self.next_int(1L, nn)
      if u == v {
        continue
      }
      let key = pair_key(u, v, nn)
      if used.get(key) is Some(_) {
        continue
      }
      used[key] = true
      edges.push((u, v))
      added = added + 1L
    }
  } else {
    let exclude_count = free - k
    let excluded : Map[Int64, Bool] = Map([])
    let mut got = 0L
    while got < exclude_count {
      let u = self.next_int(1L, nn)
      let v = self.next_int(1L, nn)
      if u == v {
        continue
      }
      let key = pair_key(u, v, nn)
      if used.get(key) is Some(_) || excluded.get(key) is Some(_) {
        continue
      }
      excluded[key] = true
      got = got + 1L
    }
    for u in 1L..<=nn {
      for v in (u + 1L)..<=nn {
        let key = u * nn + v
        if used.get(key) is None && excluded.get(key) is None {
          edges.push((u, v))
        }
      }
    }
  }
  for i in 0..<edges.length() {
    if self.next_int(0L, 1L) == 1L {
      let (u, v) = edges[i]
      edges[i] = (v, u)
    }
  }
  self.shuffle(edges)
  edges
}
