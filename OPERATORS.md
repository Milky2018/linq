# LINQ to Objects in MoonBit

This index follows the 74 distinct method names on [.NET 10 Enumerable](https://github.com/dotnet/runtime/blob/v10.0.0/src/libraries/System.Linq/ref/System.Linq.cs). The [generated interface](pkg.generated.mbti) lists the exact MoonBit signatures. Operations in the table are methods on `Query[T]` unless shown with `@linq`.

| .NET operation | MoonBit API and behavior |
| --- | --- |
| `AsEnumerable` | A query already supports `.iter()`. Start one with `@linq.from_array(xs)` or `@linq.from_iter(() => xs.iter())`. The latter calls the factory once per traversal. |
| `Empty`, `Range`, `Repeat` | `@linq.empty()`, `@linq.range(start, count)`, `@linq.repeat(value, count)`. Counts must be nonnegative, and the final range element must fit in an `Int`. |
| `Sequence`, `InfiniteSequence` | `@linq.sequence(start, end_inclusive, step~)` supports ascending and descending numeric progressions on ordered additive types whose default is zero. The step must lead toward the endpoint. Equal endpoints yield one item. `@linq.infinite_sequence(start, step)` works for any `Add` type. |
| `Where`, `Select`, `SelectMany`, `Index` | `where_`, `select`, `select_many`, `index`. Flatten with `select_many(row => row.items.iter())`. For indexed predicates and projections, start with `index()`, which yields `(index, item)`. |
| `Cast`, `OfType` | MoonBit sequences have a static element type. Use `select` for explicit conversions and `filter_map` with a pattern match for variant selection. There is no CLR-style runtime cast. |
| `Take`, `Skip`, `TakeWhile`, `SkipWhile` | `take`, `skip`, `take_while`, `skip_while`. Page with `skip(offset).take(limit)`. Nonpositive counts take nothing or skip nothing. |
| `TakeLast`, `SkipLast`, `Chunk` | `take_last`, `skip_last`, `chunk`. The tail operations keep a bounded queue. `chunk(size)` requires a positive size and includes a shorter final chunk. |
| `Append`, `Prepend`, `Concat`, `Zip` | `append`, `prepend`, `concat`, `zip`. Zip yields pairs and stops at the shorter input. Apply `select` to project a result. |
| `DefaultIfEmpty`, `Reverse`, `Shuffle` | `default_if_empty(value)`, `reverse()`, `shuffle()`. Reversing and shuffling use a fresh buffer per traversal. |
| `Order`, `OrderDescending`, `OrderBy`, `OrderByDescending` | `order`, `order_descending`, `order_by`, `order_by_descending`. Sorting is stable. Each keyed sort evaluates the key once per item. Calling `first()` directly on an ordered query finds the first item in one scan. |
| `ThenBy`, `ThenByDescending` | Supply one lexicographic key, for example `order_by(s => (s.department, @linq.descending(s.score), s.name))`. The direction of each component is independent. |
| `Distinct`, `DistinctBy`, `Union`, `UnionBy` | `distinct`, `distinct_by`, `union`, `union_by`. These keep the first representative in encounter order. |
| `Intersect`, `IntersectBy`, `Except`, `ExceptBy` | `intersect`, `intersect_by`, `except`, `except_by`. The keyed forms take a query of keys as their second input. Results are distinct by key. Intersection stops once all candidate keys have matched. |
| `GroupBy`, `CountBy`, `AggregateBy` | `group_by`, `count_by`, `aggregate_by` yield key/value pairs in first-key order. Groups preserve element order. `aggregate_by` accepts a seed factory per key, so mutable accumulators can be independent. |
| `Join`, `GroupJoin`, `LeftJoin`, `RightJoin` | `join`, `group_join`, `left_join`, `right_join` take `left_key~` and `right_key~`. They return pairs in driving-side order. A group join pairs each left item with an `ArrayView` of matches. An outer join wraps the potentially missing side in `Option`. |
| `First`, `FirstOrDefault`, `Last`, `LastOrDefault`, `ElementAt`, `ElementAtOrDefault` | `first()`, `last()`, `element_at(index)` return `T?`. Use `unwrap_or(value)` for a chosen default. Apply `where_` first to restrict candidates. |
| `Single`, `SingleOrDefault` | `single()` returns `None` for an empty sequence and raises `MultipleElements` for a second match. This preserves both outcomes even when `T` itself is an option. |
| `Any`, `All`, `Contains`, `SequenceEqual` | `any()`, `any(predicate=...)`, `all(predicate)`, `contains(value)`, `sequence_equal(other)`. These stop as soon as the answer is known. |
| `Count`, `LongCount`, `TryGetNonEnumeratedCount` | `count()` returns `Int`, `long_count()` returns `Int64`, and `try_get_count()` returns an exact `Int?` without opening the source. Arrays report their current length. Empty, range and repeat sources also expose counts. Projection, ordering and reversal preserve known counts. |
| `Aggregate`, `Sum`, `Average` | `fold(init~, combine)` and `reduce(combine)` handle seeded and seedless aggregation. `sum()` uses MoonBit addition and returns the element type's default on empty input. `average()` on `Query[Double]` returns `Double?`. For integer inputs use `select(n => n.to_double()).average()`. |
| `Min`, `Max`, `MinBy`, `MaxBy` | `min`, `max`, `min_by`, `max_by` return an option. Keyed extrema keep the first item on ties. |
| `ToArray`, `ToList`, `ToHashSet`, `ToDictionary`, `ToLookup` | `to_array`, `to_list`, `to_hash_set`, `to_map`, `to_lookup`. Collect key/value pairs with `to_map()`. Duplicate keys raise `DuplicateKey`. Use `to_lookup(key)` to collect every value per key in an array. |

Equality and hashing use MoonBit's `Eq` and `Hash` implementations, and ordering uses `Compare`. A key selector can normalize values before comparison. Numeric operations use MoonBit arithmetic and conversions. Predicates, key projections and subsequent `select` calls cover many of the C# overloads. This library operates on in-memory sequences. Database providers and expression trees belong to .NET's separate `Queryable` API.
