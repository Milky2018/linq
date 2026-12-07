///|
/// Reverses comparison for a single sort key, including within a tuple.
#derive(Eq)
struct Descending[T](T)

///|
pub fn[T] descending(key : T) -> Descending[T] {
  Descending(key)
}

///|
pub impl[T : Compare] Compare for Descending[T] with fn compare(self, other) {
  other.0.compare(self.0)
}

///|
pub fn[T : Compare] Query::order(self : Query[T]) -> Query[T] {
  self.order_by(item => item)
}

///|
pub fn[T : Compare] Query::order_descending(self : Query[T]) -> Query[T] {
  self.order_by(descending)
}

///|
pub fn[T, K : Compare] Query::order_by_descending(
  self : Query[T],
  key : (T) -> K,
) -> Query[T] {
  self.order_by(item => descending(key(item)))
}
