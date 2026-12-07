///|
pub fn[T, K : Hash + Eq] Query::distinct_by(
  self : Query[T],
  key : (T) -> K,
) -> Query[T] {
  from_iter(() => {
    let seen = @hashset.HashSet([])
    self.iter().filter(item => seen.insert_and_check(key(item)))
  })
}

///|
pub fn[T : Hash + Eq] Query::distinct(self : Query[T]) -> Query[T] {
  self.distinct_by(item => item)
}

///|
pub fn[T, K : Hash + Eq] Query::union_by(
  self : Query[T],
  other : Query[T],
  key : (T) -> K,
) -> Query[T] {
  self.concat(other).distinct_by(key)
}

///|
pub fn[T : Hash + Eq] Query::union(
  self : Query[T],
  other : Query[T],
) -> Query[T] {
  self.union_by(other, item => item)
}

///|
/// Yields the first item for each key also present in keys.
pub fn[T, K : Hash + Eq] Query::intersect_by(
  self : Query[T],
  keys : Query[K],
  key : (T) -> K,
) -> Query[T] {
  from_iter(() => {
    guard self.try_get_count() != Some(0) else { return Iter::empty() }
    let remaining = keys.to_hash_set()
    guard !remaining.is_empty() else { return Iter::empty() }
    let matches = self
      .iter()
      .filter(item => remaining.remove_and_check(key(item)))
    Iter(() => if remaining.is_empty() { None } else { matches.next() })
  })
}

///|
pub fn[T : Hash + Eq] Query::intersect(
  self : Query[T],
  other : Query[T],
) -> Query[T] {
  self.intersect_by(other, item => item)
}

///|
/// Yields the first item for each key absent from keys.
pub fn[T, K : Hash + Eq] Query::except_by(
  self : Query[T],
  keys : Query[K],
  key : (T) -> K,
) -> Query[T] {
  from_iter(() => {
    guard self.try_get_count() != Some(0) else { return Iter::empty() }
    let seen = keys.to_hash_set()
    self.iter().filter(item => seen.insert_and_check(key(item)))
  })
}

///|
pub fn[T : Hash + Eq] Query::except(
  self : Query[T],
  other : Query[T],
) -> Query[T] {
  self.except_by(other, item => item)
}
