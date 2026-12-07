///|
test "each traversal of an ordered query evaluates the current input" {
  let source = [3, 2]
  let keys = []
  let query = @linq.from_array(source).order_by(n => {
    keys.push(n)
    n
  })
  assert_eq(keys, [])
  source.push(1)
  let first = query.iter()
  assert_eq(keys, [3, 2, 1])
  source.push(0)
  assert_eq(query.to_array(), [0, 1, 2, 3])
  assert_eq(keys, [3, 2, 1, 3, 2, 1, 0])
  assert_eq(first.to_array(), [1, 2, 3])
}

///|
test "two unsorted traversals advance independently and on demand" {
  let visited = []
  let projected = []
  let query = @linq.from_array([1, 2, 3, 4])
    .where_(n => {
      visited.push(n)
      n % 2 == 0
    })
    .select(n => {
      projected.push(n)
      n * 10
    })
  let first = query.iter()
  let second = query.iter()
  assert_eq(visited, [])
  assert_eq(projected, [])
  assert_eq(first.next(), Some(20))
  assert_eq(second.next(), Some(20))
  assert_eq(visited, [1, 2, 1, 2])
  assert_eq(projected, [2, 2])
  assert_eq(first.next(), Some(40))
}

///|
test "where_ and select evaluate only the elements requested" {
  let visited = []
  let projected = []
  let query = [1, 2, 3, 4].iter()
    |> @linq.where_(n => {
      visited.push(n)
      n % 2 == 0
    })
    |> @linq.select(n => {
      projected.push(n)
      n * 10
    })
  assert_eq(visited, [])
  assert_eq(projected, [])
  assert_eq(query.take(1).to_array(), [20])
  assert_eq(visited, [1, 2])
  assert_eq(projected, [2])
}

///|
test "order_by computes each key once and preserves ties" {
  let seen = []
  let sorted = ["kiwi", "fig", "pear", "plum", "pea"].iter()
    |> @linq.order_by(word => {
      seen.push(word)
      word.length()
    })
  assert_eq(seen, ["kiwi", "fig", "pear", "plum", "pea"])
  assert_eq(sorted.to_array(), ["fig", "pea", "kiwi", "pear", "plum"])
}
