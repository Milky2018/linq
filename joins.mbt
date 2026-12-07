///|
/// Pairs each left item with a read-only view of all matching right items.
pub fn[L, R, K : Hash + Eq] Query::group_join(
  self : Query[L],
  other : Query[R],
  left_key~ : (L) -> K,
  right_key~ : (R) -> K,
) -> Query[(L, ArrayView[R])] {
  from_iter(() => {
    let lookup = @lazy.Lazy(() => other.to_lookup(right_key))
    self.iter().map(left => (left, lookup.force().items(left_key(left))))
  })
}

///|
/// Emits one pair per match, in left order then right order.
pub fn[L, R, K : Hash + Eq] Query::join(
  self : Query[L],
  other : Query[R],
  left_key~ : (L) -> K,
  right_key~ : (R) -> K,
) -> Query[(L, R)] {
  from_iter(() => {
    let source = self.iter()
    guard source.next() is Some(first) else { return Iter::empty() }
    let lookup = other.to_lookup(right_key)
    guard lookup.count() > 0 else { return Iter::empty() }
    Iter::singleton(first)
    .concat(source)
    .flat_map(left => {
      lookup.items(left_key(left)).iter().map(right => (left, right))
    })
  })
}

///|
pub fn[L, R, K : Hash + Eq] Query::left_join(
  self : Query[L],
  other : Query[R],
  left_key~ : (L) -> K,
  right_key~ : (R) -> K,
) -> Query[(L, R?)] {
  self
  .group_join(other, left_key~, right_key~)
  .select_many(pair => {
    let (left, matches) = pair
    if matches.is_empty() {
      Iter::singleton((left, None))
    } else {
      matches.iter().map(right => (left, Some(right)))
    }
  })
}

///|
pub fn[L, R, K : Hash + Eq] Query::right_join(
  self : Query[L],
  other : Query[R],
  left_key~ : (L) -> K,
  right_key~ : (R) -> K,
) -> Query[(L?, R)] {
  other
  .left_join(self, left_key=right_key, right_key=left_key)
  .select_pair((right, left) => (left, right))
}
