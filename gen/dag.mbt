// Random directed acyclic graphs for stress testing.

///|
/// Generate a random DAG on vertices `1..n` with exactly `m` edges.
/// A random permutation fixes a hidden topological order; every edge points
/// forward in that order, so the result is acyclic by construction and the
/// order cannot be guessed from the labels. Edges are distinct (no self loops,
/// no repeated directed edge, and each unordered pair is used at most once).
/// Sparse graphs sample pairs; dense graphs sample the complement and
/// enumerate the rest. Edge order is shuffled. Aborts on invalid `n` / `m`.
pub fn Rng::dag(self : Rng, n : Int32, m : Int64) -> Array[(Int64, Int64)] {
  if n < 1 {
    abort("dag: n must be >= 1")
  }
  let nn = n.to_int64()
  let cap = nn * (nn - 1L) / 2L
  if m < 0L || m > cap {
    abort("dag: m out of range [0, \{cap}]")
  }
  let label = self.permutation(n)
  let used : Map[Int64, Bool] = Map([])
  let edges : Array[(Int64, Int64)] = []
  if m <= cap / 2L {
    let mut added = 0L
    while added < m {
      let mut i = self.next_int(0L, nn - 1L).to_int()
      let mut j = self.next_int(0L, nn - 1L).to_int()
      if i == j {
        continue
      }
      if i > j {
        let t = i
        i = j
        j = t
      }
      let u = label[i]
      let v = label[j]
      let key = if u < v { u * (nn + 1L) + v } else { v * (nn + 1L) + u }
      if used.get(key) is Some(_) {
        continue
      }
      used[key] = true
      edges.push((u, v))
      added = added + 1L
    }
  } else {
    let exclude_count = cap - m
    let excluded : Map[Int64, Bool] = Map([])
    let mut got = 0L
    while got < exclude_count {
      let mut i = self.next_int(0L, nn - 1L).to_int()
      let mut j = self.next_int(0L, nn - 1L).to_int()
      if i == j {
        continue
      }
      if i > j {
        let t = i
        i = j
        j = t
      }
      let u = label[i]
      let v = label[j]
      let key = if u < v { u * (nn + 1L) + v } else { v * (nn + 1L) + u }
      if excluded.get(key) is Some(_) {
        continue
      }
      excluded[key] = true
      got = got + 1L
    }
    for i in 0..<n {
      for j in (i + 1)..<n {
        let u = label[i]
        let v = label[j]
        let key = if u < v { u * (nn + 1L) + v } else { v * (nn + 1L) + u }
        if excluded.get(key) is None {
          edges.push((u, v))
        }
      }
    }
  }
  self.shuffle(edges)
  edges
}
