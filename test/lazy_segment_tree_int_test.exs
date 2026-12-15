defmodule UtilityElixir.LazySegmentTreeIntTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.{LazySegmentTreeInt, Monoid}

  test "sums signed additions over half-open ranges in a padded tree" do
    tree = addition_tree([1, 2, 3, 4, 5])

    assert LazySegmentTreeInt.update(tree, 0, 5, 10) == :ok
    assert LazySegmentTreeInt.update(tree, 1, 4, -3) == :ok
    values = [11, 9, 10, 11, 15]

    for left <- 0..5, right <- left..5 do
      expected = values |> Enum.slice(left, right - left) |> Enum.sum()
      assert LazySegmentTreeInt.query(tree, left, right) == expected
    end

    assert LazySegmentTreeInt.all(tree) == 56
  end

  test "overlapping assignments use the latest action even when it is zero" do
    sum = Monoid.new(0, &Kernel.+/2)
    assign = Monoid.new(-1, fn new, old -> if new == -1, do: old, else: new end)
    mapping = fn action, value, width -> if action == -1, do: value, else: action * width end
    tree = LazySegmentTreeInt.new([1, 2, 3, 4], sum, assign, mapping)

    assert LazySegmentTreeInt.query(tree, 1, 3) == 5
    assert LazySegmentTreeInt.update(tree, 0, 4, 9) == :ok
    assert LazySegmentTreeInt.update(tree, 0, 4, 0) == :ok
    assert LazySegmentTreeInt.get(tree, 2) == 0
    assert LazySegmentTreeInt.update(tree, 2, 4, 8) == :ok
    assert LazySegmentTreeInt.update(tree, 1, 3, -1) == :ok
    assert Enum.map(0..3, &LazySegmentTreeInt.get(tree, &1)) == [0, 0, 8, 8]
    assert LazySegmentTreeInt.all(tree) == 16
  end

  test "sets the intended leaf after pending updates and keeps separate trees independent" do
    tree = addition_tree([1, 2, 3, 4])
    same_tree = tree
    other_tree = addition_tree([1, 2, 3, 4])

    assert LazySegmentTreeInt.update(tree, 0, 4, 10) == :ok
    assert LazySegmentTreeInt.set(tree, 2, 99) == :ok
    assert Enum.map(0..3, &LazySegmentTreeInt.get(same_tree, &1)) == [11, 12, 99, 14]
    assert LazySegmentTreeInt.all(same_tree) == 136
    assert LazySegmentTreeInt.all(other_tree) == 10
  end

  test "combines selected subranges from left to right" do
    first_nonzero = Monoid.new(0, fn left, right -> if left == 0, do: right, else: left end)
    assign = Monoid.new(-1, fn new, old -> if new == -1, do: old, else: new end)
    mapping = fn action, value, _width -> if action == -1, do: value, else: action end
    tree = LazySegmentTreeInt.new([0, 5, 3, 1, 8], first_nonzero, assign, mapping)

    assert LazySegmentTreeInt.query(tree, 1, 5) == 5
    assert LazySegmentTreeInt.update(tree, 0, 4, 7) == :ok
    assert LazySegmentTreeInt.update(tree, 0, 3, 0) == :ok
    assert LazySegmentTreeInt.query(tree, 0, 5) == 7
    assert LazySegmentTreeInt.query(tree, 4, 5) == 8
  end

  test "handles empty ranges and rejects invalid bounds" do
    empty = addition_tree([])
    tree = addition_tree([7])

    assert LazySegmentTreeInt.all(empty) == 0
    assert LazySegmentTreeInt.query(empty, 0, 0) == 0
    assert LazySegmentTreeInt.update(empty, 0, 0, 20) == :ok
    assert LazySegmentTreeInt.update(tree, 1, 1, 20) == :ok
    assert LazySegmentTreeInt.all(tree) == 7
    assert_raise FunctionClauseError, fn -> LazySegmentTreeInt.get(empty, 0) end
    assert_raise FunctionClauseError, fn -> LazySegmentTreeInt.set(tree, 1, 0) end
    assert_raise FunctionClauseError, fn -> LazySegmentTreeInt.query(tree, 0, 2) end
    assert_raise FunctionClauseError, fn -> LazySegmentTreeInt.update(tree, 1, 0, 1) end
  end

  @spec addition_tree([integer()]) :: LazySegmentTreeInt.t()
  defp addition_tree(values) do
    sum = Monoid.new(0, &Kernel.+/2)
    mapping = fn delta, total, width -> total + delta * width end
    LazySegmentTreeInt.new(values, sum, sum, mapping)
  end
end
