///|
test "generator boundaries and fresh iterators" {
  assert_eq(@linq.range(2147483646, 2).to_array(), [2147483646, 2147483647])
  assert_eq(@linq.range(2147483647, 0).to_array(), [])
  assert_eq(@linq.sequence(5, -2, step=-3).to_array(), [5, 2, -1])
  assert_eq(@linq.sequence(2147483646, 2147483647, step=2).to_array(), [
    2147483646,
  ])
  assert_eq(@linq.sequence(-2147483647, -2147483648, step=-1).to_array(), [
    -2147483647, -2147483648,
  ])
  assert_eq(@linq.sequence(2, 2, step=0).to_array(), [2])
  assert_eq(@linq.sequence(1.0, 2.0, step=0.5).to_array(), [1.0, 1.5, 2.0])
  assert_eq(@linq.sequence(8L, 13L, step=2L).to_array(), [8L, 10L, 12L])
  let q = @linq.infinite_sequence(1L, 2L).skip(2).take(3)
  assert_eq(q.to_array(), [5L, 7L, 9L])
  assert_eq(q.first(), Some(5L))
}

///|
test "chunk, head and tail partitions" {
  let q = @linq.range(1, 5)
  assert_eq(q.chunk(2).to_array(), [[1, 2], [3, 4], [5]])
  assert_eq(q.chunk(5).skip(1).first(), None)
  assert_eq(q.skip_while(n => n < 2).take_while(n => n < 4).to_array(), [2, 3])
  assert_eq(q.skip_last(2).to_array(), [1, 2, 3])
  assert_eq(q.take_last(2).to_array(), [4, 5])
  assert_eq(q.skip_last(8).to_array(), [])
  assert_eq(q.take_last(8).to_array(), [1, 2, 3, 4, 5])
  assert_eq(q.skip_last(-1).count(), 5)
  assert_eq(q.take_last(-1).count(), 0)
  let touched = []
  let stream = @linq.infinite_sequence(1, 1).select(n => {
    touched.push(n)
    n
  })
  assert_eq(stream.skip_last(2).take(2).to_array(), [1, 2])
  assert_eq(touched, [1, 2, 3, 4])
  assert_eq(stream.chunk(2).first(), Some([1, 2]))
  assert_eq(touched, [1, 2, 3, 4, 1, 2])
}

///|
test "composition streams through the first sequence before starting the next" {
  let mut opened = 0
  let tail = @linq.from_iter(() => {
    opened += 1
    [2, 3].iter()
  })
  let combined = @linq.repeat(1, 1).concat(tail).prepend(0).append(4)
  assert_eq(combined.take(2).to_array(), [0, 1])
  assert_eq(opened, 0)
  assert_eq(combined.reverse().to_array(), [4, 3, 2, 1, 0])
  assert_eq(combined.zip(@linq.repeat("x", 2)).to_array(), [(0, "x"), (1, "x")])
  let nested = @linq.from_array([[1, 2], [], [3]])
  assert_eq(nested.select_many(items => items.iter()).index().to_array(), [
    (0, 1),
    (1, 2),
    (2, 3),
  ])
  let odds = @linq.range(1, 4).filter_map(n => {
    if n % 2 == 1 {
      Some(n)
    } else {
      None
    }
  })
  assert_eq(odds.to_array(), [1, 3])
  assert_eq(@linq.empty().default_if_empty(9).to_array(), [9])
  assert_eq(@linq.repeat(None, 1).default_if_empty(Some(9)).to_array(), [None])
}

///|
test "mixed-direction sort computes keys once and preserves complete ties" {
  let rows = [
    ("B", 2, "a"),
    ("A", 1, "b"),
    ("A", 3, "c"),
    ("B", 2, "d"),
    ("A", 3, "e"),
  ]
  let q = @linq.from_array(rows)
  let mut calls = 0
  let ordered = q.order_by(row => {
    calls += 1
    (row.0, @linq.descending(row.1))
  })
  assert_eq(ordered.select(row => row.2).to_array(), ["c", "e", "b", "a", "d"])
  assert_eq(calls, 5)
  assert_eq(q.order_by_descending(row => row.0).first(), Some(rows[0]))
  assert_eq(@linq.range(1, 3).order_descending().to_array(), [3, 2, 1])
  let shuffled = q.shuffle()
  assert_eq(shuffled.order().to_array(), q.order().to_array())
  assert_eq(q.to_array(), rows)
}

///|
test "panic chunk requires a positive size" {
  ignore(@linq.range(1, 1).chunk(0))
}

///|
test "panic range rejects a nonrepresentable last element" {
  ignore(@linq.range(2147483647, 2))
}

///|
test "panic sequence rejects a step away from its endpoint" {
  ignore(@linq.sequence(3, 4, step=-1))
}
