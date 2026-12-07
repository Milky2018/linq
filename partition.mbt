///|
pub fn[T] Query::take(self : Query[T], count : Int32) -> Query[T] {
  if count <= 0 {
    empty()
  } else {
    Source(
      () => self.iter().take(count),
      known_count=self.count_provider().map(get => () => get().min(count)),
    )
  }
}

///|
pub fn[T] Query::skip(self : Query[T], count : Int32) -> Query[T] {
  if count <= 0 {
    return self
  }
  Source(
    () => self.iter().drop(count),
    known_count=self.count_provider().map(get => () => (get() - count).max(0)),
  )
}

///|
pub fn[T] Query::take_while(
  self : Query[T],
  predicate : (T) -> Bool,
) -> Query[T] {
  from_iter(() => self.iter().take_while(predicate))
}

///|
pub fn[T] Query::skip_while(
  self : Query[T],
  predicate : (T) -> Bool,
) -> Query[T] {
  from_iter(() => self.iter().drop_while(predicate))
}

///|
/// Streams all but the final count items, buffering at most count items between yields.
pub fn[T] Query::skip_last(self : Query[T], count : Int32) -> Query[T] {
  if count <= 0 {
    return self
  }
  from_iter(() => {
    let source = self.iter()
    let pending = @queue.Queue([])
    Iter(() => {
      for item in source {
        pending.push(item)
        if pending.length() > count {
          break pending.pop()
        }
      } nobreak {
        None
      }
    })
  })
}

///|
pub fn[T] Query::take_last(self : Query[T], count : Int32) -> Query[T] {
  if count <= 0 {
    return empty()
  }
  from_iter(() => {
    let tail = @queue.Queue([])
    for item in self.iter() {
      if tail.length() == count {
        ignore(tail.pop())
      }
      tail.push(item)
    }
    tail.iter()
  })
}

///|
/// Splits the input into nonempty arrays of at most size items. Requires size > 0.
pub fn[T] Query::chunk(self : Query[T], size : Int32) -> Query[Array[T]] {
  guard size > 0 else { abort("chunk: size must be positive") }
  from_iter(() => {
    let source = self.iter()
    Iter(() => {
      guard source.next() is Some(first) else { return None }
      let items = [first]
      for _ in 1..<size {
        guard source.next() is Some(item) else { break }
        items.push(item)
      }
      Some(items)
    })
  })
}
