///|
/// A sequence query that creates an independent iterator for each traversal.
enum Query[T] {
  Source(() -> Iter[T], known_count~ : (() -> Int32)?)
  Ordered(() -> Iter[T], first~ : () -> T?, known_count~ : (() -> Int32)?)
  Concat(Query[T], Query[T])
  Appended(Query[T], @vector.Vector[T])
}

///|
fn[T] Query::count_provider(self : Query[T]) -> (() -> Int32)? {
  match self {
    Source(_, known_count~) | Ordered(_, known_count~, ..) => known_count
    Concat(_, _) | Appended(_, _) => None
  }
}

///|
/// Creates a query over the array. Each traversal reads the current elements.
pub fn[T] from_array(source : Array[T]) -> Query[T] {
  Source(() => source.iter(), known_count=Some(() => source.length()))
}

///|
/// Keeps the elements that satisfy `predicate` on each traversal.
pub fn[T] Query::where_(self : Query[T], predicate : (T) -> Bool) -> Query[T] {
  from_iter(() => where_(self.iter(), predicate))
}

///|
/// Applies `project` to each element on demand.
pub fn[T, U] Query::select(self : Query[T], project : (T) -> U) -> Query[U] {
  Source(() => select(self.iter(), project), known_count=self.count_provider())
}

///|
/// Stably sorts by ascending key when a traversal starts.
pub fn[T, K : Compare] Query::order_by(
  self : Query[T],
  key : (T) -> K,
) -> Query[T] {
  Ordered(
    () => sorted_iter(self.iter(), key),
    first=() => least_by(self.iter(), key, (a, b) => a.compare(b) < 0),
    known_count=self.count_provider(),
  )
}

///|
/// Starts a fresh traversal. Each ordering step buffers its input here.
pub fn[T] Query::iter(self : Query[T]) -> Iter[T] {
  match self {
    Source(open, ..) | Ordered(open, ..) => open()
    Concat(_, _) => concat_iter(self)
    Appended(base, suffix) => base.iter().concat(suffix.iter())
  }
}

///|
/// Executes the query and collects its results in a new array.
pub fn[T] Query::to_array(self : Query[T]) -> Array[T] {
  self.iter().to_array()
}

///|
/// Returns the elements that satisfy `predicate`, evaluating them on demand.
pub fn[T] where_(source : Iter[T], predicate : (T) -> Bool) -> Iter[T] {
  source.filter(predicate)
}

///|
/// Applies `project` to each element as it is requested.
pub fn[T, U] select(source : Iter[T], project : (T) -> U) -> Iter[U] {
  source.map(project)
}

///|
/// On the first request, consumes the source and sorts it by ascending key.
/// Evaluates `key` once per element and preserves input order for equal keys.
pub fn[T, K : Compare] order_by(source : Iter[T], key : (T) -> K) -> Iter[T] {
  let sorted = @lazy.Lazy(() => sorted_iter(source, key))
  Iter(() => sorted.force().next(), size_hint?=source.size_hint())
}

///|
fn[T, K : Compare] sorted_iter(source : Iter[T], key : (T) -> K) -> Iter[T] {
  let keyed = source.map(item => (key(item), item)).to_array()
  keyed.mut_view().stable_sort_by((a, b) => a.0.compare(b.0))
  keyed.iter().map(entry => entry.1)
}
