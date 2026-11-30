// Tests for random connected graph generation.

///|
fn graph_ok(n : Int32, edges : Array[(Int64, Int64)], m : Int64) -> Bool {
  if edges.length().to_int64() != m {
    return false
  }
  let nn = n.to_int64()
  let seen : Map[Int64, Bool] = Map([])
  let adj : Map[Int64, Array[Int64]] = Map([])
  for e in edges {
    let (u, v) = e
    if u == v || u < 1L || u > nn || v < 1L || v > nn {
      return false
    }
    let key = if u < v { u * nn + v } else { v * nn + u }
    if seen.get(key) is Some(_) {
      return false
    }
    seen[key] = true
    match adj.get(u) {
      Some(a) => a.push(v)
      None => adj[u] = [v]
    }
    match adj.get(v) {
      Some(a) => a.push(u)
      None => adj[v] = [u]
    }
  }
  if n <= 1 {
    return true
  }
  let visited : Map[Int64, Bool] = Map([])
  let queue : Array[Int64] = [1L]
  visited[1L] = true
  let mut head = 0
  while head < queue.length() {
    let u = queue[head]
    head = head + 1
    match adj.get(u) {
      Some(ns) =>
        for v in ns {
          if visited.get(v) is None {
            visited[v] = true
            queue.push(v)
          }
        }
      None => ()
    }
  }
  visited.length() == n
}

///|
test "connected_graph: single vertex has no edges" {
  let e = @gen.Rng::new(1UL).connected_graph(1, 0L)
  assert_eq(e.length(), 0)
}

///|
test "connected_graph: tree-sized graphs are connected trees" {
  for seed in 1UL..<=20UL {
    let e = @gen.Rng::new(seed).connected_graph(9, 8L)
    assert_eq(graph_ok(9, e, 8L), true)
  }
}

///|
test "connected_graph: sparse graph with extra edges" {
  let e = @gen.Rng::new(42UL).connected_graph(8, 12L)
  assert_eq(graph_ok(8, e, 12L), true)
}

///|
test "connected_graph: complete graph uses every pair once" {
  let e = @gen.Rng::new(3UL).connected_graph(6, 15L)
  assert_eq(graph_ok(6, e, 15L), true)
}

///|
test "connected_graph: dense graph via complement sampling" {
  let e = @gen.Rng::new(11UL).connected_graph(7, 20L)
  assert_eq(graph_ok(7, e, 20L), true)
  let e2 = @gen.Rng::new(12UL).connected_graph(10, 44L)
  assert_eq(graph_ok(10, e2, 44L), true)
}

///|
test "connected_graph: same seed gives the same graph" {
  let a = @gen.Rng::new(77UL).connected_graph(12, 30L)
  let b = @gen.Rng::new(77UL).connected_graph(12, 30L)
  assert_eq(a, b)
}
