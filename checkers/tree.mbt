// Spanning-tree output validation (union-find cycle detection).

///|
/// Validate that `output` lists exactly `n - 1` edges forming a spanning tree
/// on vertices `1..n`: every endpoint in range, no self loops, no duplicate or
/// cycle-closing edges, and nothing after the edge list. `n == 1` accepts the
/// empty output. Raises `CheckError` with the offending edge index otherwise.
pub fn check_spanning_tree(
  output : String,
  n : Int64,
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  s.ensure(n >= 1L && n <= 2147483647L, "spanning tree: n out of range")
  let nn = n.to_int()
  let parent : Array[Int] = []
  for i in 0..<=nn {
    parent.push(i)
  }
  fn find(x : Int) -> Int {
    let mut r = x
    while parent[r] != r {
      r = parent[r]
    }
    r
  }
  for e in 0..<(nn - 1) {
    let u = s.read_int(min=1L, max=n).to_int()
    let v = s.read_int(min=1L, max=n).to_int()
    s.ensure(u != v, "spanning tree: self loop at edge \{e}")
    let ru = find(u)
    let rv = find(v)
    s.ensure(
      ru != rv,
      "spanning tree: cycle or duplicate edge at edge \{e}",
    )
    parent[ru] = rv
  }
  s.read_eof()
  let root = find(1)
  for i in 2..<=nn {
    s.ensure(find(i) == root, "spanning tree: not connected")
  }
}
