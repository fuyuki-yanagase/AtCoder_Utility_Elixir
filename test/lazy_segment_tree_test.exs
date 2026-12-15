defmodule UtilityElixir.LazySegmentTreeTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.{LazySegmentTree, Monoid}

  @spec init_example() :: LazySegmentTree.t({integer(), non_neg_integer()}, integer())
  defp init_example do
    sum = Monoid.new({0, 0}, fn {a, n}, {b, m} -> {a + b, n + m} end)
    add = Monoid.new(0, &Kernel.+/2)
    mapping = fn delta, {total, count} -> {total + delta * count, count} end
    LazySegmentTree.new([{2, 1}, {5, 1}, {1, 1}], sum, add, mapping)
  end

  test "initialization example" do
    tree = init_example()
    updated = LazySegmentTree.update(tree, 1, 3, 4)
    assert LazySegmentTree.query(updated, 1, 3) == {14, 2}
  end

  test "sets the correct leaf in the right subtree after a pending update" do
    add = Monoid.new(0, &Kernel.+/2)
    mapping = fn delta, {sum, count} -> {sum + delta * count, count} end
    original = sum_tree([1, 2, 3, 4], add, mapping)
    pending = LazySegmentTree.update(original, 0, 4, 10)
    changed = LazySegmentTree.set(pending, 2, {99, 1})

    assert Enum.map(0..3, &LazySegmentTree.get(changed, &1)) == [
             {11, 1},
             {12, 1},
             {99, 1},
             {14, 1}
           ]

    assert LazySegmentTree.all(changed) == {136, 4}
    assert LazySegmentTree.get(pending, 2) == {13, 1}
    assert LazySegmentTree.all(pending) == {50, 4}
    assert LazySegmentTree.all(original) == {10, 4}
  end

  test "composes overlapping affine updates in chronological order" do
    affine = Monoid.new({1, 0}, fn {a, b}, {c, d} -> {a * c, a * d + b} end)
    mapping = fn {a, b}, {sum, count} -> {a * sum + b * count, count} end
    initial = [1, 2, 3, 4, 5]
    actions = [{0, 5, {2, 3}}, {0, 5, {3, -2}}, {1, 4, {0, 7}}, {2, 5, {-1, 2}}]

    {tree, values} =
      Enum.reduce(actions, {sum_tree(initial, affine, mapping), initial}, fn
        {left, right, {a, b} = action}, {tree, values} ->
          updated =
            values
            |> Enum.with_index()
            |> Enum.map(fn {value, index} ->
              if left <= index and index < right, do: a * value + b, else: value
            end)

          {LazySegmentTree.update(tree, left, right, action), updated}
      end)

    for left <- 0..5, right <- left..5 do
      slice = Enum.slice(values, left, right - left)
      assert LazySegmentTree.query(tree, left, right) == {Enum.sum(slice), right - left}
    end
  end

  test "combines range results from left to right" do
    concat = Monoid.new("", &Kernel.<>/2)
    uppercase = Monoid.new(false, fn new, old -> new or old end)
    mapping = fn apply?, text -> if apply?, do: String.upcase(text), else: text end
    original = LazySegmentTree.new(["a", "b", "c", "d", "e"], concat, uppercase, mapping)
    updated = LazySegmentTree.update(original, 1, 4, true)

    assert LazySegmentTree.query(updated, 1, 5) == "BCDe"
    assert LazySegmentTree.all(updated) == "aBCDe"
    assert LazySegmentTree.all(original) == "abcde"
  end

  test "accepts nil as a pending action" do
    assign = Monoid.new(:keep, fn new, old -> if new == :keep, do: old, else: new end)

    mapping = fn
      :keep, value -> value
      nil, {_sum, count} -> {0, count}
      replacement, {_sum, count} -> {replacement * count, count}
    end

    updated =
      sum_tree([5, 6, 7], assign, mapping)
      |> LazySegmentTree.update(0, 3, 9)
      |> LazySegmentTree.update(0, 3, nil)
      |> LazySegmentTree.update(1, 3, 4)

    assert LazySegmentTree.get(updated, 0) == {0, 1}
    assert LazySegmentTree.query(updated, 1, 3) == {8, 2}
    assert LazySegmentTree.all(updated) == {8, 3}
  end

  test "handles empty ranges and rejects invalid bounds" do
    add = Monoid.new(0, &Kernel.+/2)
    mapping = fn delta, {sum, count} -> {sum + delta * count, count} end
    empty = sum_tree([], add, mapping)
    tree = sum_tree([7], add, mapping)

    assert LazySegmentTree.all(empty) == {0, 0}
    assert LazySegmentTree.query(empty, 0, 0) == {0, 0}
    assert LazySegmentTree.update(empty, 0, 0, 20) == empty
    assert LazySegmentTree.query(tree, 1, 1) == {0, 0}
    assert LazySegmentTree.update(tree, 1, 1, 20) == tree
    assert_raise FunctionClauseError, fn -> LazySegmentTree.get(empty, 0) end
    assert_raise FunctionClauseError, fn -> LazySegmentTree.query(tree, 0, 2) end
    assert_raise FunctionClauseError, fn -> LazySegmentTree.update(tree, 1, 0, 1) end
  end

  @spec sum_tree([integer()], Monoid.t(u), (u, {integer(), non_neg_integer()} ->
                                              {integer(), non_neg_integer()})) ::
          LazySegmentTree.t({integer(), non_neg_integer()}, u)
        when u: term()
  defp sum_tree(values, updates, mapping) do
    sum = Monoid.new({0, 0}, fn {a, n}, {b, m} -> {a + b, n + m} end)
    LazySegmentTree.new(Enum.map(values, &{&1, 1}), sum, updates, mapping)
  end
end
