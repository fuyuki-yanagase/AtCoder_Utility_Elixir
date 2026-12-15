defmodule UtilityElixir.SegmentTreeTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.{Monoid, SegmentTree}

  @spec init_example() :: SegmentTree.t(integer())
  defp init_example do
    SegmentTree.new([2, 5, 1, 4], Monoid.new(0, &Kernel.+/2))
  end

  test "initialization example" do
    tree = init_example()
    assert SegmentTree.query(tree, 1, 3) == 6
    assert tree |> SegmentTree.set(2, 10) |> SegmentTree.all() == 21
  end

  test "half-open queries agree with direct sums" do
    sum = Monoid.new(0, &Kernel.+/2)

    for size <- 0..17 do
      values = Enum.to_list(1..size//1)
      tree = SegmentTree.new(values, sum)
      assert SegmentTree.all(tree) == Enum.sum(values)

      for left <- 0..size, right <- left..size do
        expected = values |> Enum.slice(left, right - left) |> Enum.sum()
        assert SegmentTree.query(tree, left, right) == expected
      end
    end
  end

  test "point updates on both sides retain earlier versions" do
    original = SegmentTree.new([2, 5, 1, 4, 3], Monoid.new(0, &Kernel.+/2))
    first = SegmentTree.set(original, 1, -2)
    second = SegmentTree.set(first, 4, 11)

    assert SegmentTree.get(original, 1) == 5
    assert SegmentTree.get(first, 1) == -2
    assert SegmentTree.get(first, 4) == 3
    assert SegmentTree.get(second, 4) == 11
    assert SegmentTree.all(original) == 15
    assert SegmentTree.all(first) == 8
    assert SegmentTree.all(second) == 16
    assert SegmentTree.query(second, 1, 5) == 14
  end

  test "combines overlapping subtrees in input order" do
    concat = Monoid.new("", &Kernel.<>/2)
    tree = SegmentTree.new(["a", "b", "c", "d", "e"], concat)

    assert SegmentTree.query(tree, 1, 4) == "bcd"
    assert SegmentTree.query(tree, 5, 5) == ""
    assert tree |> SegmentTree.set(1, "X") |> SegmentTree.all() == "aXcde"
  end

  test "rejects out-of-bounds indices and invalid intervals" do
    sum = Monoid.new(0, &Kernel.+/2)
    empty = SegmentTree.new([], sum)
    tree = SegmentTree.new([4, 7], sum)

    assert_raise FunctionClauseError, fn -> SegmentTree.get(empty, 0) end
    assert_raise FunctionClauseError, fn -> SegmentTree.set(tree, 2, 10) end
    assert_raise FunctionClauseError, fn -> SegmentTree.query(tree, -1, 1) end
    assert_raise FunctionClauseError, fn -> SegmentTree.query(tree, 2, 1) end
    assert_raise FunctionClauseError, fn -> SegmentTree.query(tree, 1, 3) end
  end
end
