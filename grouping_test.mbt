///|
test "set operations keep the first representative in source order" {
  let left = @linq.from_array([3, 1, 3, 2])
  let right = @linq.from_array([2, 4, 2])
  assert_eq(left.distinct().to_array(), [3, 1, 2])
  assert_eq(left.union(right).to_array(), [3, 1, 2, 4])
  assert_eq(left.intersect(right).to_array(), [2])
  assert_eq(left.except(right).to_array(), [3, 1])
  let words = @linq.from_array(["bb", "a", "cc", "ddd"])
  let others = @linq.from_array(["c", "eeee"])
  let key = (s : String) => s.length()
  assert_eq(words.distinct_by(key).to_array(), ["bb", "a", "ddd"])
  assert_eq(words.union_by(others, key).to_array(), ["bb", "a", "ddd", "eeee"])
  let keys = @linq.from_array([3, 2, 2])
  let common = words.intersect_by(keys, key)
  assert_eq(common.to_array(), ["bb", "ddd"])
  assert_eq(common.to_array(), ["bb", "ddd"])
  assert_eq(words.except_by(keys, key).to_array(), ["a"])
}

///|
test "groups retain key order, element order and distinct seeds" {
  let q = @linq.from_array(["ab", "c", "de", "f"])
  let key = (s : String) => s.length()
  let grouped = q.group_by(key).select(g => (g.key, g.items.to_owned()))
  assert_eq(grouped.to_array(), [(2, ["ab", "de"]), (1, ["c", "f"])])
  assert_eq(q.count_by(key).to_array(), [(2, 2), (1, 2)])
  let seeds = []
  let groups = q.aggregate_by(
    key,
    init=k => {
      seeds.push(k)
      []
    },
    (acc, s) => {
      acc.push(s)
      acc
    },
  )
  assert_eq(seeds, [])
  assert_eq(groups.to_array(), [(2, ["ab", "de"]), (1, ["c", "f"])])
  assert_eq(groups.to_array(), [(2, ["ab", "de"]), (1, ["c", "f"])])
  assert_eq(seeds, [2, 1, 2, 1])
  let lookup = q.to_lookup(key)
  assert_eq(lookup.items(3).to_owned(), [])
  assert_eq(lookup.items(1).to_owned(), ["c", "f"])
  assert_eq(lookup.count(), 2)
  assert_eq(lookup.iter().map(g => g.key).to_array(), [2, 1])
}

///|
test "group_by_with retains the first key and rebuilds groups on each traversal" {
  let words : Array[String] = []
  let grouped = @linq.from_array(words).group_by_with(word => word, by=word => {
    word.length()
  })
  assert_eq(grouped.count(), 0)
  words.append(["Tea", "fig", "kiwi", "TEA"])
  let first = grouped.first().unwrap()
  assert_eq(first.key, "Tea")
  assert_eq(first.items.to_owned(), ["Tea", "fig", "TEA"])
  words.push("pear")
  let counts = grouped.select(g => (g.key, g.count())).to_array()
  assert_eq(counts, [("Tea", 3), ("kiwi", 2)])
}

///|
test "normalized counts and folds retain the first key per traversal" {
  let words : Array[String] = []
  let source = @linq.from_array(words)
  let counts = source.count_by_with(word => word, by=word => word.to_lower())
  let seeds = []
  let folded = source.aggregate_by_with(
    word => word,
    by=word => word.to_lower(),
    init=word => {
      seeds.push(word)
      ""
    },
    (acc, word) => acc + word,
  )
  assert_eq(folded.to_array(), [])
  assert_eq(counts.to_array(), [])
  words.append(["Tea", "fig", "TEA", "FIG", "tea"])
  assert_eq(counts.to_array(), [("Tea", 3), ("fig", 2)])
  assert_eq(folded.to_array(), [("Tea", "TeaTEAtea"), ("fig", "figFIG")])
  words[0] = "TEA"
  assert_eq(folded.to_array(), [("TEA", "TEATEAtea"), ("fig", "figFIG")])
  assert_eq(seeds, ["Tea", "fig", "TEA", "fig"])
}

///|
test "relational joins preserve driving order, duplicate matches and missing sides" {
  let left = @linq.from_array([(1, "A"), (2, "B"), (1, "C")])
  let right = @linq.from_array([(1, 10), (3, 30), (1, 11)])
  let lk = (row : (Int32, String)) => row.0
  let rk = (row : (Int32, Int32)) => row.0
  let pairs = left.join(right, left_key=lk, right_key=rk)
  assert_eq(pairs.select_pair((left, right) => (left.1, right.1)).to_array(), [
    ("A", 10),
    ("A", 11),
    ("C", 10),
    ("C", 11),
  ])
  let groups = left.group_join(right, left_key=lk, right_key=rk)
  assert_eq(
    groups
    .select_pair((left, matches) => (left.1, matches.map(r => r.1)))
    .to_array(),
    [("A", [10, 11]), ("B", []), ("C", [10, 11])],
  )
  let lj = left.left_join(right, left_key=lk, right_key=rk)
  assert_eq(
    lj.select_pair((left, right) => (left.1, right.map(r => r.1))).to_array(),
    [
      ("A", Some(10)),
      ("A", Some(11)),
      ("B", None),
      ("C", Some(10)),
      ("C", Some(11)),
    ],
  )
  let rj = left.right_join(right, left_key=lk, right_key=rk)
  assert_eq(
    rj.select_pair((left, right) => (left.map(l => l.1), right.1)).to_array(),
    [
      (Some("A"), 10),
      (Some("C"), 10),
      (None, 30),
      (Some("A"), 11),
      (Some("C"), 11),
    ],
  )
}

///|
test "empty join avoids opening an unused input" {
  let mut opened = 0
  let right = @linq.from_iter(() => {
    opened += 1
    [1].iter()
  })
  let left : @linq.Query[Int32] = @linq.empty()
  assert_eq(left.join(right, left_key=x => x, right_key=x => x).to_array(), [])
  assert_eq(
    left.group_join(right, left_key=x => x, right_key=x => x).count(),
    0,
  )
  assert_eq(opened, 0)
  assert_eq(
    @linq.infinite_sequence(1, 1)
    .join(left, left_key=x => x, right_key=x => x)
    .first(),
    None,
  )
}
