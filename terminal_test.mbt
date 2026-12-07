///|
test "cardinality and exact counts never consume a source to probe its length" {
  let data = [2, 3]
  let mut visits = 0
  let q = @linq.from_array(data)
    .select(x => {
      visits += 1
      x
    })
    .order()
  assert_eq(q.try_get_count(), Some(2))
  data.push(4)
  assert_eq(q.count(), 3)
  assert_eq(q.long_count(), 3L)
  let filtered = q.where_(x => x > 2)
  assert_eq(filtered.try_get_count(), None)
  assert_eq(visits, 0)
  assert_eq(filtered.count(), 2)
  assert_eq(visits, 3)
  let mut opened = false
  let factory = @linq.from_iter(() => {
    opened = true
    [1].iter()
  })
  assert_eq(factory.try_get_count(), None)
  assert_eq(factory.order().take(0).first(), None)
  assert_false(opened)
}

///|
test "element queries distinguish no item, a null-like item and excess items" {
  let none : @linq.Query[Int32?] = @linq.empty()
  assert_eq(none.single(), None)
  assert_eq(none.first(), None)
  assert_eq(none.last(), None)
  assert_eq(none.element_at(0), None)
  let one : @linq.Query[Int32?] = @linq.repeat(None, 1)
  assert_eq(one.single(), Some(None))
  let q = @linq.range(5, 3)
  assert_eq(q.first(), Some(5))
  assert_eq(q.last(), Some(7))
  assert_eq(q.element_at(1), Some(6))
  assert_eq(q.element_at(-1), None)
  assert_eq(q.element_at(3), None)
  let many = Ok(q.single()) catch { e => Err(e) }
  assert_true(many is Err(@linq.MultipleElements))
}

///|
test "quantifiers short circuit and sequence equality checks both lengths" {
  let short = @linq.infinite_sequence(0, 1)
  assert_true(short.any(predicate=n => n == 2))
  assert_false(short.all(n => n < 3))
  assert_true(short.contains(4))
  let none : @linq.Query[Int32] = @linq.empty()
  assert_false(none.any())
  assert_true(none.all(_ => false))
  let a = @linq.range(1, 2)
  let b = a.append(3)
  assert_true(a.sequence_equal(@linq.from_array([1, 2])))
  assert_false(a.sequence_equal(b))
  assert_false(b.sequence_equal(a))
  assert_false(a.sequence_equal(@linq.from_array([1, 3])))
}

///|
test "numeric and keyed aggregates handle empty input and ties" {
  let q = @linq.range(1, 4)
  assert_eq(q.sum(), 10)
  assert_eq(q.fold(init=1, (a, b) => a * b), 24)
  assert_eq(q.reduce((a, b) => a + b), Some(10))
  assert_eq(q.select(n => n.to_double()).average(), Some(2.5))
  assert_eq(q.min(), Some(1))
  assert_eq(q.max(), Some(4))
  let words = @linq.from_array(["cc", "a", "d", "bb"])
  assert_eq(words.min_by(s => s.length()), Some("a"))
  assert_eq(words.max_by(s => s.length()), Some("cc"))
  let none : @linq.Query[Int32] = @linq.empty()
  assert_eq(none.sum(), 0)
  assert_eq(none.reduce((a, b) => a + b), None)
  assert_eq(none.min_by(n => n), None)
  assert_eq(@linq.empty().average(), None)
}

///|
test "collection terminals preserve list order and reject ambiguous map entries" {
  let q = @linq.from_array([3, 1, 3])
  assert_eq(q.to_list().iter().to_array(), [3, 1, 3])
  let set = q.to_hash_set()
  assert_eq(set.length(), 2)
  assert_true(set.contains(3))
  let map = q.distinct().select(n => (n, n + 1)).to_map()
  assert_eq(map.iter().to_array(), [(3, 4), (1, 2)])
  let duplicates = Ok(q.select(n => (n, n)).to_map()) catch { e => Err(e) }
  assert_true(duplicates is Err(@linq.DuplicateKey))
}
