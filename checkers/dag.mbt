// Directed acyclic graph edge-list validation (Kahn topological sort).

///|
/// Validate that `output` lists exactly `m` edges of a DAG on vertices `1..n`:
/// endpoints in range, no self loops, no duplicate directed edges, no cycle
/// (Kahn's algorithm over the vertices that appear), and nothing after the
/// edge list. Memory is O(m), independent of `n`.
pub fn check_dag(
  output : String,
  n : Int64,
  m : Int64,
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  s.ensure(n >= 1L && n <= 2147483647L, "dag: n out of range")
  s.ensure(m >= 0L && m <= n * (n - 1L) / 2L, "dag: m out of range")
  let adj : Map[Int32, Array[Int32]] = Map([])
  let indeg : Map[Int32, Int32] = Map([])
  let seen : Map[Int64, Bool] = Map([])
  for e in 0L..<m {
    let u = s.read_int(min=1L, max=n)
    let v = s.read_int(min=1L, max=n)
    s.ensure(u != v, "dag: self loop at edge \{e}")
    let key = u * (n + 1L) + v
    s.ensure(seen.get(key) is None, "dag: duplicate edge at edge \{e}")
    seen[key] = true
    let ui = (u - 1L).to_int()
    let vi = (v - 1L).to_int()
    match adj.get(ui) {
      Some(a) => a.push(vi)
      None => adj[ui] = [vi]
    }
    indeg[vi] = indeg.get(vi).unwrap_or(0) + 1
    if indeg.get(ui) is None {
      indeg[ui] = 0
    }
  }
  s.read_eof()
  let queue : Array[Int32] = []
  for v, d in indeg {
    if d == 0 {
      queue.push(v)
    }
  }
  let mut head = 0
  while head < queue.length() {
    let u = queue[head]
    head = head + 1
    for v in adj.get(u).unwrap_or([]) {
      let d = indeg[v] - 1
      indeg[v] = d
      if d == 0 {
        queue.push(v)
      }
    }
  }
  s.ensure(head == indeg.length(), "dag: cycle detected")
}
