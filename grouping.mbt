///|
/// A group in source order, identified by its first key.
pub struct Group[K, T] {
  key : K
  items : ArrayView[T]
}

///|
pub fn[K, T] Group::count(self : Group[K, T]) -> Int32 {
  self.items.length()
}

///|
pub fn[T, K : Hash + Eq] Query::group_by(
  self : Query[T],
  key : (T) -> K,
) -> Query[Group[K, T]] {
  from_iter(() => self.to_lookup(key).iter())
}

///|
/// Groups keys by the value of `by`, exposing the first original key in each group.
pub fn[T, K, H : Hash + Eq] Query::group_by_with(
  self : Query[T],
  key : (T) -> K,
  by~ : (K) -> H,
) -> Query[Group[K, T]] {
  from_iter(() => {
    let groups : Map[H, (K, Array[T])] = Map([])
    for item in self.iter() {
      let k = key(item)
      let (_, items) = groups.get_or_init(by(k), () => (k, []))
      items.push(item)
    }
    groups
    .values()
    .map(entry => {
      let (key, items) = entry
      Group::{ key, items: items[:], }
    })
  })
}

///|
/// Initializes an accumulator once per key on each traversal.
pub fn[T, K : Hash + Eq, A] Query::aggregate_by(
  self : Query[T],
  key : (T) -> K,
  init~ : (K) -> A,
  combine : (A, T) -> A,
) -> Query[(K, A)] {
  self.aggregate_by_with(key, by=k => k, init~, combine)
}

///|
/// Seeds each accumulator with the first original key for its normalized value.
pub fn[T, K, H : Hash + Eq, A] Query::aggregate_by_with(
  self : Query[T],
  key : (T) -> K,
  by~ : (K) -> H,
  init~ : (K) -> A,
  combine : (A, T) -> A,
) -> Query[(K, A)] {
  from_iter(() => {
    let groups : Map[H, (K, Ref[A])] = Map([])
    for item in self.iter() {
      let k = key(item)
      let (_, acc) = groups.get_or_init(by(k), () => (k, Ref(init(k))))
      acc.val = combine(acc.val, item)
    }
    groups
    .values()
    .map(entry => {
      let (key, acc) = entry
      (key, acc.val)
    })
  })
}

///|
pub fn[T, K : Hash + Eq] Query::count_by(
  self : Query[T],
  key : (T) -> K,
) -> Query[(K, Int32)] {
  self.aggregate_by(key, init=_ => 0, (count, _) => count + 1)
}

///|
/// Counts by normalized key and returns the first original key with its count.
pub fn[T, K, H : Hash + Eq] Query::count_by_with(
  self : Query[T],
  key : (T) -> K,
  by~ : (K) -> H,
) -> Query[(K, Int32)] {
  self.aggregate_by_with(key, by~, init=_ => 0, (count, _) => count + 1)
}
