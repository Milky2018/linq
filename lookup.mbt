///|
/// A read-only index of groups, in first-key order.
struct Lookup[K, T] {
  groups : Map[K, Array[T]]
}

///|
/// Indexes the current traversal and keeps the source order within each group.
pub fn[T, K : Hash + Eq] Query::to_lookup(
  self : Query[T],
  key : (T) -> K,
) -> Lookup[K, T] {
  let groups : Map[K, Array[T]] = Map([])
  for item in self.iter() {
    groups.get_or_init(key(item), () => []).push(item)
  }
  { groups, }
}

///|
/// Returns all matches, or an empty view when the key is absent.
pub fn[K : Hash + Eq, T] Lookup::items(
  self : Lookup[K, T],
  key : K,
) -> ArrayView[T] {
  match self.groups.get(key) {
    Some(items) => items[:]
    None => []
  }
}

///|
/// Returns the number of distinct keys.
pub fn[K, T] Lookup::count(self : Lookup[K, T]) -> Int32 {
  self.groups.length()
}

///|
pub fn[K, T] Lookup::iter(self : Lookup[K, T]) -> Iter[Group[K, T]] {
  self.groups
  .iter()
  .map(entry => {
    let (key, items) = entry
    Group::{ key, items: items[:], }
  })
}
