///|
/// Returns an exact count when available without opening the query.
pub fn[T] Query::try_get_count(self : Query[T]) -> Int32? {
  self.count_provider().map(get => get())
}

///|
pub fn[T] Query::count(self : Query[T]) -> Int32 {
  self.try_get_count().unwrap_or_else(() => self.iter().count())
}

///|
pub fn[T] Query::long_count(self : Query[T]) -> Int64 {
  match self.try_get_count() {
    Some(count) => count.to_int64()
    None => self.iter().fold(init=0L, (n, _) => n + 1L)
  }
}

///|
pub fn[T, A] Query::fold(
  self : Query[T],
  init~ : A,
  combine : (A, T) -> A raise?,
) -> A raise? {
  self.iter().fold(init~, combine)
}

///|
pub fn[T] Query::reduce(
  self : Query[T],
  combine : (T, T) -> T raise?,
) -> T? raise? {
  let source = self.iter()
  guard source.next() is Some(init) else { return None }
  Some(source.fold(init~, combine))
}

///|
/// Sums using the element type's addition. Empty input returns its default value.
pub fn[T : Add + Default] Query::sum(self : Query[T]) -> T {
  self.reduce((a, b) => a + b).unwrap_or_default()
}

///|
/// Computes the arithmetic mean of Double values, or None for empty input.
pub fn Query::average(self : Query[Double]) -> Double? {
  let mut total = 0.0
  let mut count = 0L
  for x in self.iter() {
    total += x
    count += 1L
  }
  if count == 0L {
    None
  } else {
    Some(total / count.to_double())
  }
}

///|
pub fn[T : Compare] Query::min(self : Query[T]) -> T? {
  self.iter().minimum()
}

///|
pub fn[T : Compare] Query::max(self : Query[T]) -> T? {
  self.iter().maximum()
}

///|
/// Returns the first item with the smallest key.
pub fn[T, K : Compare] Query::min_by(self : Query[T], key : (T) -> K) -> T? {
  least_by(self.iter(), key, (a, b) => a < b)
}

///|
fn[T, K] least_by(
  source : Iter[T],
  key : (T) -> K,
  less : (K, K) -> Bool,
) -> T? {
  guard source.next() is Some(first) else { return None }
  let mut best = first
  let mut best_key = key(first)
  for item in source {
    let candidate = key(item)
    if less(candidate, best_key) {
      best = item
      best_key = candidate
    }
  }
  Some(best)
}

///|
pub fn[T, K : Compare] Query::max_by(self : Query[T], key : (T) -> K) -> T? {
  self.min_by(item => descending(key(item)))
}
