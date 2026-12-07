///|
/// Projects matching elements and skips None results.
pub fn[T, U] Query::filter_map(
  self : Query[T],
  project : (T) -> U?,
) -> Query[U] {
  from_iter(() => self.iter().filter_map(project))
}

///|
/// Projects a pair with a separate parameter for each side.
pub fn[A, B, R] Query::select_pair(
  self : Query[(A, B)],
  project : (A, B) -> R,
) -> Query[R] {
  self.select(pair => {
    let (left, right) = pair
    project(left, right)
  })
}

///|
/// Flattens the iterator produced for each item.
pub fn[T, U] Query::select_many(
  self : Query[T],
  project : (T) -> Iter[U],
) -> Query[U] {
  from_iter(() => self.iter().flat_map(project))
}

///|
pub fn[T] Query::index(self : Query[T]) -> Query[(Int32, T)] {
  from_iter(() => self.iter().mapi((i, item) => (i, item)))
}

///|
pub fn[T] Query::concat(self : Query[T], other : Query[T]) -> Query[T] {
  Concat(self, other)
}

///|
fn[T] concat_iter(root : Query[T]) -> Iter[T] {
  let pending = [root]
  let parts : Iter[Iter[T]] = Iter(() => {
    while pending.pop() is Some(part) {
      match part {
        Concat(left, right) => {
          pending.push(right)
          pending.push(left)
        }
        Appended(base, suffix) => {
          pending.push(from_iter(() => suffix.iter()))
          pending.push(base)
        }
        Source(open, ..) | Ordered(open, ..) => break Some(open())
      }
    } nobreak {
      None
    }
  })
  parts.flatten()
}

///|
pub fn[T] Query::append(self : Query[T], value : T) -> Query[T] {
  match self {
    Appended(base, suffix) => Appended(base, suffix.push(value))
    _ => Appended(self, @vector.Vector::singleton(value))
  }
}

///|
pub fn[T] Query::prepend(self : Query[T], value : T) -> Query[T] {
  repeat(value, 1).concat(self)
}

///|
pub fn[T, U] Query::zip(self : Query[T], other : Query[U]) -> Query[(T, U)] {
  from_iter(() => {
    let right = @lazy.Lazy(() => other.iter())
    let deferred = Iter(
      () => right.force().next(),
      size_hint?=other.try_get_count(),
    )
    self.iter().zip(deferred)
  })
}

///|
pub fn[T] Query::reverse(self : Query[T]) -> Query[T] {
  Source(() => self.to_array().rev_iter(), known_count=self.count_provider())
}

///|
pub fn[T] Query::shuffle(self : Query[T]) -> Query[T] {
  from_iter(() => {
    let items = self.to_array()
    @random.shuffle(length=items.length(), (i, j) => items.swap(i, j))
    items.iter()
  })
}

///|
pub fn[T] Query::default_if_empty(self : Query[T], value : T) -> Query[T] {
  from_iter(() => {
    let source = self.iter()
    let mut first = true
    Iter(() => {
      if first {
        first = false
        Some(source.next().unwrap_or(value))
      } else {
        source.next()
      }
    })
  })
}
