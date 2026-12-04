// Simple undirected graph edge-list validation (range / self-loop / duplicate).

///|
/// Validate that `output` lists exactly `m` edges of a simple undirected graph
/// on vertices `1..n`: endpoints in range, no self loops, no duplicate edges
/// (orientation-insensitive), and nothing after the edge list. Useful for
/// checking generated test data as well as graph-shaped outputs.
pub fn check_simple_graph(
  output : String,
  n : Int64,
  m : Int64,
) -> Unit raise @checker.CheckError {
  let s = @checker.InStream::new(output)
  s.ensure(n >= 1L && n <= 2147483647L, "simple graph: n out of range")
  s.ensure(m >= 0L && m <= n * (n - 1L) / 2L, "simple graph: m out of range")
  let seen : Map[Int64, Bool] = Map([])
  for e in 0L..<m {
    let u = s.read_int(min=1L, max=n)
    let v = s.read_int(min=1L, max=n)
    s.ensure(u != v, "simple graph: self loop at edge \{e}")
    let key = if u < v { u * (n + 1L) + v } else { v * (n + 1L) + u }
    s.ensure(seen.get(key) is None, "simple graph: duplicate edge at edge \{e}")
    seen[key] = true
  }
  s.read_eof()
}
