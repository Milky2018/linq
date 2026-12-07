///|
#derive(Debug)
pub suberror QueryError {
  MultipleElements
  DuplicateKey
}

///|
pub fn[T] Query::first(self : Query[T]) -> T? {
  match self {
    Ordered(_, first~, ..) => first()
    _ => self.iter().next()
  }
}

///|
pub fn[T] Query::last(self : Query[T]) -> T? {
  self.iter().last()
}

///|
pub fn[T] Query::element_at(self : Query[T], index : Int32) -> T? {
  if index < 0 {
    None
  } else {
    self.iter().nth(index)
  }
}

///|
/// Returns None for empty input and raises MultipleElements for two or more items.
pub fn[T] Query::single(self : Query[T]) -> T? raise QueryError {
  let source = self.iter()
  guard source.next() is Some(item) else { return None }
  if source.next() is Some(_) {
    raise MultipleElements
  }
  Some(item)
}

///|
pub fn[T] Query::any(self : Query[T], predicate? : (T) -> Bool) -> Bool {
  match predicate {
    Some(test_item) => self.iter().any(test_item)
    None =>
      match self.try_get_count() {
        Some(count) => count > 0
        None => self.iter().next() is Some(_)
      }
  }
}

///|
pub fn[T] Query::all(self : Query[T], predicate : (T) -> Bool) -> Bool {
  self.iter().all(predicate)
}

///|
pub fn[T : Eq] Query::contains(self : Query[T], item : T) -> Bool {
  self.iter().contains(item)
}

///|
pub fn[T : Eq] Query::sequence_equal(self : Query[T], other : Query[T]) -> Bool {
  let left = self.iter()
  let right = other.iter()
  for item in left {
    if right.next() != Some(item) {
      return false
    }
  }
  right.next() is None
}
