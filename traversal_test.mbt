///|
test "zip opens the right query only when a left element exists" {
  let mut opened = 0
  let right = @linq.from_iter(() => {
    opened += 1
    [4, 3].iter()
  }).order()
  let left = []
  let pairs = @linq.from_iter(() => left.iter()).zip(right)
  assert_eq(pairs.to_array(), [])
  assert_eq(opened, 0)
  left.push(1)
  left.push(2)
  assert_eq(pairs.to_array(), [(1, 3), (2, 4)])
  assert_eq(opened, 1)
}

///|
test "intersection stops before requesting another left element" {
  let mut visited = 0
  let left = @linq.range(0, 100).select(n => {
    visited += 1
    n
  })
  let keys = @linq.from_array([1, 1, 3])
  assert_eq(left.intersect(keys).to_array(), [1, 3])
  assert_eq(visited, 4)
  let sorted = left.order()
  assert_eq(sorted.intersect(@linq.empty()).to_array(), [])
  assert_eq(visited, 4)
}

///|
test "reverse preserves a live exact count without opening the query" {
  let data = [1, 2]
  let mut visited = 0
  let reversed = @linq.from_array(data)
    .select(n => {
      visited += 1
      n
    })
    .reverse()
  assert_eq(reversed.try_get_count(), Some(2))
  data.push(3)
  assert_eq(reversed.count(), 3)
  assert_eq(visited, 0)
  assert_eq(reversed.to_array(), [3, 2, 1])
}

///|
priv struct CountedKey {
  value : Int32
  comparisons : Ref[Int32]
}

///|
impl Eq for CountedKey with fn equal(a, b) {
  a.value == b.value
}

///|
impl Compare for CountedKey with fn compare(a, b) {
  a.comparisons.val += 1
  a.value.compare(b.value)
}

///|
test "ordered first uses one stable minimum scan" {
  let comparisons = Ref(0)
  let mut evaluations = 0
  let rows = Array::makei(127, i => (i * 19 % 13, i))
  let q = @linq.from_array(rows).order_by(row => {
    evaluations += 1
    CountedKey::{ value: row.0, comparisons, }
  })
  assert_eq(q.first(), Some((0, 0)))
  assert_eq(evaluations, rows.length())
  assert_eq(comparisons.val, rows.length() - 1)
  rows.push((-1, 127))
  assert_eq(q.first(), Some((-1, 127)))
  assert_eq(q.to_array()[0], (-1, 127))
}

///|
test "append keeps shared prefixes and independent traversals" {
  let data = [0]
  let prefix = @linq.from_array(data).append(1)
  let left = prefix.append(2)
  let right = prefix.append(3)
  let first = left.iter()
  assert_eq(first.next(), Some(0))
  assert_eq(right.to_array(), [0, 1, 3])
  assert_eq(first.to_array(), [1, 2])
  data.push(9)
  assert_eq(left.to_array(), [0, 9, 1, 2])
  assert_eq(prefix.to_array(), [0, 9, 1])
}

///|
test "long append chains emit every suffix item in insertion order" {
  let mut q : @linq.Query[Int32] = @linq.empty()
  for n in 0..<10000 {
    q = q.append(n)
  }
  assert_true(q.sequence_equal(@linq.range(0, 10000)))
  assert_eq(q.take(2).to_array(), [0, 1])
}

///|
test "deep concatenations retain order and open the tail on demand" {
  let mut left : @linq.Query[Int32] = @linq.empty()
  let mut right : @linq.Query[Int32] = @linq.empty()
  for n in 0..<10000 {
    left = left.concat(@linq.repeat(n, 1))
    right = @linq.repeat(9999 - n, 1).concat(right)
  }
  let mut opened = 0
  let tail = @linq.from_iter(() => {
    opened += 1
    right.iter()
  })
  let combined = left.concat(tail)
  assert_eq(combined.first(), Some(0))
  assert_true(combined.take(10000).sequence_equal(@linq.range(0, 10000)))
  assert_eq(opened, 0)
  assert_true(combined.skip(10000).sequence_equal(@linq.range(0, 10000)))
  assert_eq(opened, 1)
}

///|
test "empty left set operations skip the right input and recheck on traversal" {
  let data : Array[Int32] = []
  let left = @linq.from_array(data)
  let mut opened = 0
  let keys = @linq.from_iter(() => {
    opened += 1
    [1].iter()
  })
  let common = left.intersect(keys)
  let difference = left.except(keys)
  assert_eq(common.first(), None)
  assert_eq(difference.first(), None)
  assert_eq(opened, 0)
  data.append([1, 2])
  assert_eq(common.to_array(), [1])
  assert_eq(difference.to_array(), [2])
  assert_eq(opened, 2)
}

///|
test "existence and page counts use the live source length" {
  let data : Array[Int32] = []
  let mut evaluated = 0
  let ordered = @linq.from_array(data).order_by(x => {
    evaluated += 1
    x
  })
  let page = ordered.skip(1).take(2)
  assert_false(ordered.any())
  assert_eq(page.try_get_count(), Some(0))
  data.append([3, 1])
  assert_true(ordered.any())
  assert_eq(page.count(), 1)
  data.append([2, 0])
  assert_eq(page.try_get_count(), Some(2))
  assert_eq(ordered.skip(-1).count(), 4)
  assert_eq(evaluated, 0)
  assert_false(ordered.any(predicate=x => x < 0))
  assert_eq(evaluated, 4)
  assert_eq(page.to_array(), [1, 2])
  let unknown = @linq.from_iter(() => data.iter()).take(2)
  assert_eq(unknown.try_get_count(), None)
  assert_true(unknown.any())
}
