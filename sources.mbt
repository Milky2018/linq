///|
/// Builds a reusable query. The factory must return a fresh iterator on each call.
pub fn[T] from_iter(make_iter : () -> Iter[T]) -> Query[T] {
  { make_iter, known_count: None, }
}

///|
pub fn[T] empty() -> Query[T] {
  { make_iter: Iter::empty, known_count: Some(() => 0), }
}

///|
/// Repeats a value a nonnegative number of times.
pub fn[T] repeat(value : T, count : Int32) -> Query[T] {
  guard count >= 0 else { abort("repeat: negative count") }
  {
    make_iter: () => Iter::repeat(value).take(count),
    known_count: Some(() => count),
  }
}

///|
/// Generates count consecutive Int values starting at start.
pub fn range(start : Int32, count : Int32) -> Query[Int32] {
  guard count >= 0 && start.to_int64() + count.to_int64() <= 2147483648L else {
    abort("range: invalid count or endpoint")
  }
  let values = infinite_sequence(start, 1)
  {
    make_iter: () => values.iter().take(count),
    known_count: Some(() => count),
  }
}

///|
/// Generates an inclusive numeric progression. The type's default must be zero.
/// Stops if arithmetic overflows or the next value makes no progress.
pub fn[T : Compare + Add + Default] sequence(
  start : T,
  end_inclusive : T,
  step~ : T,
) -> Query[T] {
  let zero = Default::default()
  let ascending = step > zero
  guard (ascending && start <= end_inclusive) ||
    (step < zero && start >= end_inclusive) ||
    (step == zero && start == end_inclusive) else {
    abort("sequence: step must lead toward the end")
  }
  from_iter(() => {
    let mut pending = Some(start)
    Iter(() => {
      guard pending is Some(current) else { return None }
      if current == end_inclusive {
        pending = None
      } else {
        let next = current + step
        let in_range = if ascending {
          next > current && next <= end_inclusive
        } else {
          next < current && next >= end_inclusive
        }
        pending = if in_range { Some(next) } else { None }
      }
      Some(current)
    })
  })
}

///|
/// Generates successive values using the element type's addition.
pub fn[T : Add] infinite_sequence(start : T, step : T) -> Query[T] {
  from_iter(() => {
    let mut current = start
    let mut first = true
    Iter(() => {
      if first {
        first = false
      } else {
        current = current + step
      }
      Some(current)
    })
  })
}
