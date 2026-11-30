///|
test "rng is reproducible for the same seed" {
  let a = @gen.Rng::new(42UL)
  let b = @gen.Rng::new(42UL)
  for _ in 0..<100 {
    assert_eq(a.next_u64(), b.next_u64())
  }
}

///|
test "rng differs across seeds" {
  let a = @gen.Rng::new(1UL)
  let b = @gen.Rng::new(2UL)
  assert_eq(a.next_u64() == b.next_u64(), false)
}

///|
test "rng next_int stays in range" {
  let r = @gen.Rng::new(7UL)
  for _ in 0..<1000 {
    let v = r.next_int(-5L, 5L)
    assert_eq(v >= -5L && v <= 5L, true)
  }
}

///|
test "rng zero seed is remapped" {
  let r = @gen.Rng::new(0UL)
  assert_eq(r.next_u64() == 0UL, false)
}

///|
test "next_double stays in range and is reproducible" {
  let a = @gen.Rng::new(9UL)
  let b = @gen.Rng::new(9UL)
  for _ in 0..<1000 {
    let x = a.next_double(-2.0, 3.0)
    assert_eq(x >= -2.0 && x < 3.0, true)
    assert_eq(x, b.next_double(-2.0, 3.0))
  }
}

///|
test "shuffle preserves the multiset and is reproducible" {
  let a = @gen.Rng::new(5UL).permutation(50)
  let b = a.copy()
  @gen.Rng::new(11UL).shuffle(a)
  @gen.Rng::new(11UL).shuffle(b)
  assert_eq(a, b)
  let sa = a.copy()
  let sb = b.copy()
  sa.sort()
  sb.sort()
  let expected : Array[Int64] = []
  for i in 1..<=50 {
    expected.push(i.to_int64())
  }
  assert_eq(sa, expected)
}

///|
test "distinct_ints samples without replacement within bounds" {
  let r = @gen.Rng::new(23UL)
  for _ in 0..<50 {
    let a = r.distinct_ints(30, -100L, 100L)
    assert_eq(a.length(), 30)
    let seen : Map[Int64, Bool] = Map([])
    for v in a {
      assert_eq(v >= -100L && v <= 100L, true)
      assert_eq(seen.get(v), None)
      seen[v] = true
    }
  }
}

///|
test "distinct_ints can take the whole range exactly once" {
  let a = @gen.Rng::new(1UL).distinct_ints(10, 1L, 10L)
  let s = a.copy()
  s.sort()
  let expected : Array[Int64] = []
  for i in 1..<=10 {
    expected.push(i.to_int64())
  }
  assert_eq(s, expected)
}

///|
test "tree has n-1 edges, valid labels, and is connected" {
  let r = @gen.Rng::new(77UL)
  for n in [2, 3, 10, 100] {
    let edges = r.tree(n)
    assert_eq(edges.length(), n - 1)
    let adj : Map[Int64, Array[Int64]] = Map([])
    for (u, v) in edges {
      assert_eq(u >= 1L && u <= n.to_int64(), true)
      assert_eq(v >= 1L && v <= n.to_int64(), true)
      assert_eq(u == v, false)
      match adj.get(u) {
        Some(l) => l.push(v)
        None => adj[u] = [v]
      }
      match adj.get(v) {
        Some(l) => l.push(u)
        None => adj[v] = [u]
      }
    }
    // BFS from vertex 1 must reach every vertex.
    let seen : Map[Int64, Bool] = { 1L: true }
    let queue : Array[Int64] = [1L]
    let mut head = 0
    while head < queue.length() {
      let u = queue[head]
      head = head + 1
      match adj.get(u) {
        Some(l) =>
          for v in l {
            if seen.get(v) is None {
              seen[v] = true
              queue.push(v)
            }
          }
        None => ()
      }
    }
    assert_eq(queue.length(), n)
  }
}

///|
test "tree is reproducible and empty for n <= 1" {
  let a = @gen.Rng::new(8UL).tree(20)
  let b = @gen.Rng::new(8UL).tree(20)
  assert_eq(a, b)
  assert_eq(@gen.Rng::new(8UL).tree(1).length(), 0)
  assert_eq(@gen.Rng::new(8UL).tree(0).length(), 0)
}

///|
test "next_string length, charset, reproducibility" {
  let a = @gen.Rng::new(3UL)
  let b = @gen.Rng::new(3UL)
  for _ in 0..<20 {
    let s = a.next_string(30)
    assert_eq(s.length(), 30)
    for c in s.to_array() {
      assert_eq(c >= 'a' && c <= 'z', true)
    }
    assert_eq(s, b.next_string(30))
  }
}

///|
test "next_string custom alphabet" {
  let s = @gen.Rng::new(4UL).next_string(200, alphabet="01")
  assert_eq(s.length(), 200)
  for c in s.to_array() {
    assert_eq(c == '0' || c == '1', true)
  }
  assert_eq(@gen.Rng::new(4UL).next_string(0).length(), 0)
}
