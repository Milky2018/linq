///|
/// Builds a lookup in first-key order. Each group retains source order.
pub fn[T, K : Hash + Eq] Query::to_lookup(
  self : Query[T],
  key : (T) -> K,
) -> Map[K, Array[T]] {
  let groups : Map[K, Array[T]] = Map([])
  for item in self.iter() {
    groups.get_or_init(key(item), () => []).push(item)
  }
  groups
}

///|
pub fn[T, K : Hash + Eq] Query::group_by(
  self : Query[T],
  key : (T) -> K,
) -> Query[(K, Array[T])] {
  from_iter(() => self.to_lookup(key).iter())
}

///|
/// Initializes an accumulator once per key on each traversal.
pub fn[T, K : Hash + Eq, A] Query::aggregate_by(
  self : Query[T],
  key : (T) -> K,
  init~ : (K) -> A,
  combine : (A, T) -> A,
) -> Query[(K, A)] {
  from_iter(() => {
    let groups : Map[K, A] = Map([])
    for item in self.iter() {
      let k = key(item)
      let acc = groups.get(k).unwrap_or_else(() => init(k))
      groups[k] = combine(acc, item)
    }
    groups.iter()
  })
}

///|
pub fn[T, K : Hash + Eq] Query::count_by(
  self : Query[T],
  key : (T) -> K,
) -> Query[(K, Int32)] {
  self.aggregate_by(key, init=_ => 0, (count, _) => count + 1)
}
