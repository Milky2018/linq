# Milky2018/linq

LINQ-style queries over MoonBit arrays and iterators. Import `Milky2018/linq`
in your `moon.pkg` and use `@linq.from_array` to build a reusable query.

```mbt check
///|
priv struct Student {
  name : String
  score : Int32
}

///|
test "list passing students by name" {
  let students : Array[Student] = [
    { name: "Mina", score: 92, },
    { name: "Bo", score: 68, },
    { name: "Ada", score: 85, },
  ]
  let names = @linq.from_array(students)
    .where_(s => s.score >= 80)
    .select(s => s.name)
    .order_by(name => name)
  assert_eq(names.to_array(), ["Ada", "Mina"])
  students.push({ name: "Amy", score: 90, })
  assert_eq(names.iter().take(2).to_array(), ["Ada", "Amy"])
}
```

Each call to `iter()` or `to_array()` starts a fresh traversal of the source
array. Filtering and projection run on demand. Ordering reads its input at the
start of each traversal and preserves input order for equal keys.

To rank groups, count the items per key and sort by a tuple. Here the most
frequent words come first, with alphabetical order breaking ties.

```mbt check
///|
test "rank words by frequency" {
  let ranked = @linq.from_array(["tea", "fig", "tea", "nut", "fig"])
    .count_by(word => word)
    .order_by(row => (@linq.descending(row.1), row.0))
    .take(2)
    .to_array()
  assert_eq(ranked, [("fig", 2), ("tea", 2)])
}
```

For an existing one-shot `Iter`, `where_`, `select`, and `order_by` are also
available as pipeline functions. The standalone `order_by` consumes its
iterator when called.

```mbt check
///|
test "query an iterator" {
  let lengths = ["Mina", "Bo", "Ada"].iter()
    |> @linq.where_(name => name.length() >= 3)
    |> @linq.select(name => name.length())
    |> @linq.order_by(length => length)
    |> Iter::to_array
  assert_eq(lengths, [3, 4])
}
```

The [operator index](OPERATORS.md) maps all .NET 10 LINQ to Objects method names
to MoonBit calls, compositions, and type-system differences.
