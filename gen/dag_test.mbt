// Property tests: Rng::dag produces valid, acyclic, reproducible edge lists.

///|
fn is_acyclic(edges : Array[(Int64, Int64)], n : Int64) -> Bool {
  let adj : Map[Int64, Array[Int64]] = Map([])
  let indeg : Map[Int64, Int64] = Map([])
  for e in edges {
    let (u, v) = e
    match adj.get(u) {
      Some(a) => a.push(v)
      None => adj[u] = [v]
    }
    indeg[v] = indeg.get(v).unwrap_or(0L) + 1L
    if indeg.get(u) is None {
      indeg[u] = 0L
    }
  }
  let queue : Array[Int64] = []
  for v, d in indeg {
    if d == 0L {
      queue.push(v)
    }
  }
  let mut head = 0
  while head < queue.length() {
    let u = queue[head]
    head = head + 1
    for v in adj.get(u).unwrap_or([]) {
      let d = indeg[v] - 1L
      indeg[v] = d
      if d == 0L {
        queue.push(v)
      }
    }
  }
  head == indeg.length() && n >= 1L
}

///|
fn dag_valid(edges : Array[(Int64, Int64)], n : Int64, m : Int64) -> Bool {
  if edges.length().to_int64() != m {
    return false
  }
  let seen : Map[Int64, Bool] = Map([])
  for e in edges {
    let (u, v) = e
    if u < 1L || u > n || v < 1L || v > n || u == v {
      return false
    }
    let key = if u < v { u * (n + 1L) + v } else { v * (n + 1L) + u }
    if seen.get(key) is Some(_) {
      return false
    }
    seen[key] = true
  }
  is_acyclic(edges, n)
}

///|
test "dag sparse and dense across seeds are valid DAGs" {
  for seed in [1UL, 7UL, 42UL, 999UL] {
    let rng = @gen.Rng::new(seed)
    assert_eq(dag_valid(rng.dag(8, 5L), 8L, 5L), true)
    assert_eq(dag_valid(rng.dag(8, 26L), 8L, 26L), true)
    assert_eq(dag_valid(rng.dag(8, 28L), 8L, 28L), true)
  }
}

///|
test "dag degenerate cases" {
  let rng = @gen.Rng::new(5UL)
  assert_eq(rng.dag(1, 0L).length(), 0)
  assert_eq(rng.dag(5, 0L).length(), 0)
  assert_eq(dag_valid(rng.dag(2, 1L), 2L, 1L), true)
}

///|
test "dag same seed reproduces the same edges" {
  let a = @gen.Rng::new(123UL).dag(10, 15L)
  let b = @gen.Rng::new(123UL).dag(10, 15L)
  assert_eq(a.length(), b.length())
  for i in 0..<a.length() {
    assert_eq(a[i], b[i])
  }
}
