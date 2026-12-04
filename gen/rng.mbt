// Seedable, reproducible pseudo-random generation for stress testing.
// Same seed => same data sequence, so any failing case can be replayed.

///|
/// xorshift64* generator: fast, deterministic, good enough for test data.
pub struct Rng {
  mut state : UInt64
}

///|
/// Create a generator. A zero seed is remapped to a fixed non-zero constant.
pub fn Rng::new(seed : UInt64) -> Rng {
  { state: if seed == 0UL { 0x9E3779B97F4A7C15UL } else { seed }, }
}

///|
/// Advance the state and return the next 64-bit unsigned value.
pub fn Rng::next_u64(self : Rng) -> UInt64 {
  let mut x = self.state
  x = x ^ (x >> 12)
  x = x ^ (x << 25)
  x = x ^ (x >> 27)
  self.state = x
  x * 0x2545F4914F6CDD1DUL
}

///|
/// Return an integer in the inclusive range `[min, max]`.
/// Uses modulo mapping; the bias is negligible for typical test ranges.
pub fn Rng::next_int(self : Rng, min : Int64, max : Int64) -> Int64 {
  if max < min {
    abort("next_int: max must be >= min")
  }
  // Unsigned span survives the full Int64 range (max - min + 1 wraps to 0).
  let span = (max - min).reinterpret_as_uint64() + 1UL
  if span == 0UL {
    // Every 64-bit pattern is a valid sample of the full range.
    return self.next_u64().reinterpret_as_int64()
  }
  (min.reinterpret_as_uint64() + self.next_u64() % span).reinterpret_as_int64()
}

///|
/// Generate an array of `n` integers, each in the inclusive range `[min, max]`.
pub fn Rng::next_array(
  self : Rng,
  n : Int32,
  min : Int64,
  max : Int64,
) -> Array[Int64] {
  let a : Array[Int64] = []
  for _ in 0..<n {
    a.push(self.next_int(min, max))
  }
  a
}

///|
/// Generate a uniformly random permutation of `1..n` (Fisher-Yates shuffle).
pub fn Rng::permutation(self : Rng, n : Int32) -> Array[Int64] {
  let a : Array[Int64] = []
  for i in 0..<n {
    a.push((i + 1).to_int64())
  }
  for i in 0..<n {
    let j = self.next_int(i.to_int64(), (n - 1).to_int64()).to_int()
    let tmp = a[i]
    a[i] = a[j]
    a[j] = tmp
  }
  a
}

///|
/// Return a uniform double in `[min, max)` using the top 53 random bits,
/// so every representable fraction of the interval is equally likely.
/// Aborts unless `min` and `max` are finite with `min <= max`. When
/// `max - min` overflows to infinity, the value is interpolated without
/// forming the span, so the result is always a finite in-range double.
pub fn Rng::next_double(self : Rng, min : Double, max : Double) -> Double {
  if !min.is_finite() || !max.is_finite() || max < min {
    abort("next_double: require finite min <= max")
  }
  let bits = self.next_u64() >> 11
  let frac = bits.to_double() / 9007199254740992.0
  let span = max - min
  if span.is_finite() {
    min + span * frac
  } else {
    min * (1.0 - frac) + max * frac
  }
}

///|
/// Shuffle an array in place (Fisher-Yates); same seed => same order.
pub fn[T] Rng::shuffle(self : Rng, a : Array[T]) -> Unit {
  let n = a.length()
  for i in 0..<n {
    let j = self.next_int(i.to_int64(), (n - 1).to_int64()).to_int()
    let tmp = a[i]
    a[i] = a[j]
    a[j] = tmp
  }
}

///|
/// Sample `k` distinct integers from the inclusive range `[min, max]`,
/// uniformly and without replacement. Panics if `k` exceeds the range size.
/// Uses a partial Fisher-Yates over a virtual range (swap map), so memory
/// is O(k) regardless of how large the range is.
pub fn Rng::distinct_ints(
  self : Rng,
  k : Int32,
  min : Int64,
  max : Int64,
) -> Array[Int64] {
  if max < min {
    abort("distinct_ints: max must be >= min")
  }
  let span = (max - min).reinterpret_as_uint64() + 1UL
  if k < 0 || (span != 0UL && k.to_int64().reinterpret_as_uint64() > span) {
    abort("distinct_ints: k out of range")
  }
  // Unsigned offsets keep the virtual Fisher-Yates correct even when the
  // range covers all 2^64 values (span wraps to 0).
  let swaps : Map[UInt64, UInt64] = Map([])
  let out : Array[Int64] = []
  let base = min.reinterpret_as_uint64()
  for i in 0..<k {
    let ii = i.to_int64().reinterpret_as_uint64()
    let remain = span - ii
    // remain == 0 only for the first draw of the full 2^64 range.
    let j = if remain == 0UL {
      self.next_u64()
    } else {
      ii + self.next_u64() % remain
    }
    let vi = swaps.get(ii).unwrap_or(ii)
    let vj = swaps.get(j).unwrap_or(j)
    out.push((base + vj).reinterpret_as_int64())
    swaps[j] = vi
  }
  out
}

///|
/// Generate a random string of length `n` (default alphabet: `a..z`).
/// `alphabet` must be a non-empty ASCII string; each character is chosen
/// uniformly and independently. Same seed => same string.
pub fn Rng::next_string(self : Rng, n : Int32, alphabet? : String) -> String {
  let chars = alphabet.unwrap_or("abcdefghijklmnopqrstuvwxyz").to_array()
  if chars.length() == 0 {
    abort("next_string: alphabet must not be empty")
  }
  let buf : Array[Char] = []
  for _ in 0..<n {
    let i = self.next_int(0L, (chars.length() - 1).to_int64()).to_int()
    buf.push(chars[i])
  }
  String::from_array(buf)
}

///|
/// Generate a random labeled tree on vertices `1..n` as `n - 1` edges.
/// Builds a random-parent tree, relabels vertices with a random permutation,
/// randomizes each edge's orientation, and shuffles the edge order — so no
/// structural bias (like "parent index < child index") leaks into the data.
/// Returns an empty edge list for `n <= 1`.
pub fn Rng::tree(self : Rng, n : Int32) -> Array[(Int64, Int64)] {
  if n <= 1 {
    return []
  }
  let label = self.permutation(n)
  let edges : Array[(Int64, Int64)] = []
  for i in 1..<n {
    let parent = self.next_int(0L, (i - 1).to_int64()).to_int()
    let mut u = label[parent]
    let mut v = label[i]
    if self.next_int(0L, 1L) == 1L {
      let t = u
      u = v
      v = t
    }
    edges.push((u, v))
  }
  self.shuffle(edges)
  edges
}
