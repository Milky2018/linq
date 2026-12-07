///|
pub fn[T] Query::to_list(self : Query[T]) -> @list.List[T] {
  @list.List::from_iter(self.iter())
}

///|
pub fn[T : Hash + Eq] Query::to_hash_set(
  self : Query[T],
) -> @hashset.HashSet[T] {
  @hashset.HashSet::from_iter(self.iter())
}

///|
/// Collects key/value pairs into an insertion-ordered map. Duplicate keys raise DuplicateKey.
pub fn[K : Hash + Eq, V] Query::to_map(
  self : Query[(K, V)],
) -> Map[K, V] raise QueryError {
  let result : Map[K, V] = Map([])
  for pair in self.iter() {
    let (key, value) = pair
    if result.contains(key) {
      raise DuplicateKey
    }
    result[key] = value
  }
  result
}
