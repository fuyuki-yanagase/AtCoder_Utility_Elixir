defmodule UtilityElixir.SegmentTreeIntTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.{Monoid, SegmentTreeInt}

  @min_i64 -9_223_372_036_854_775_808
  @max_i64 9_223_372_036_854_775_807

  @spec init_example() :: SegmentTreeInt.t()
  defp init_example do
    min = Monoid.new(@max_i64, &Kernel.min/2)
    SegmentTreeInt.new([2, 5, 7], min)
  end

  test "initialization example" do
    tree = init_example()
    assert SegmentTreeInt.set(tree, 0, 8) == :ok
    assert SegmentTreeInt.query(tree, 0, 3) == 5
  end

  test "retains both accumulators when summing half-open ranges" do
    sum = Monoid.new(0, &Kernel.+/2)

    for size <- 0..17 do
      values = Enum.to_list(1..size//1)
      tree = SegmentTreeInt.new(values, sum)
      assert SegmentTreeInt.all(tree) == Enum.sum(values)

      for left <- 0..size, right <- left..size do
        expected = values |> Enum.slice(left, right - left) |> Enum.sum()
        assert SegmentTreeInt.query(tree, left, right) == expected
      end
    end
  end

  test "rebuilds minima and maxima after updating their leaves" do
    min_tree = SegmentTreeInt.new([2, 5, 7], Monoid.new(@max_i64, &Kernel.min/2))
    max_tree = SegmentTreeInt.new([-2, -5, -7], Monoid.new(@min_i64, &Kernel.max/2))

    assert SegmentTreeInt.all(min_tree) == 2
    assert SegmentTreeInt.set(min_tree, 0, 8) == :ok
    assert SegmentTreeInt.query(min_tree, 0, 3) == 5
    assert SegmentTreeInt.add(min_tree, 1, 5) == :ok
    assert SegmentTreeInt.all(min_tree) == 7

    assert SegmentTreeInt.all(max_tree) == -2
    assert SegmentTreeInt.set(max_tree, 0, -8) == :ok
    assert SegmentTreeInt.query(max_tree, 0, 3) == -5
    assert SegmentTreeInt.add(max_tree, 1, -5) == :ok
    assert SegmentTreeInt.all(max_tree) == -7
  end

  test "combines values in input order even when the operation is not commutative" do
    first_nonzero = Monoid.new(0, fn left, right -> if left == 0, do: right, else: left end)
    tree = SegmentTreeInt.new([0, 5, 3, 1, 8], first_nonzero)

    assert SegmentTreeInt.query(tree, 0, 5) == 5
    assert SegmentTreeInt.query(tree, 1, 5) == 5
    assert SegmentTreeInt.query(tree, 2, 5) == 3
    assert SegmentTreeInt.set(tree, 1, 0) == :ok
    assert SegmentTreeInt.query(tree, 0, 5) == 3
  end

  test "updates the same tree and keeps separately created trees independent" do
    sum = Monoid.new(0, &Kernel.+/2)
    tree = SegmentTreeInt.new([1, 2, 3], sum)
    same_tree = tree
    other_tree = SegmentTreeInt.new([1, 2, 3], sum)

    assert SegmentTreeInt.add(tree, 2, -5) == :ok
    assert SegmentTreeInt.get(same_tree, 2) == -2
    assert SegmentTreeInt.query(same_tree, 0, 3) == 1
    assert SegmentTreeInt.all(other_tree) == 6
  end

  test "uses the nonzero identity for empty ranges and rejects out-of-bounds queries" do
    minimum = Monoid.new(@max_i64, &Kernel.min/2)
    empty = SegmentTreeInt.new([], minimum)
    tree = SegmentTreeInt.new([@min_i64], minimum)

    assert SegmentTreeInt.all(empty) == @max_i64
    assert SegmentTreeInt.query(empty, 0, 0) == @max_i64
    assert SegmentTreeInt.query(tree, 1, 1) == @max_i64
    assert SegmentTreeInt.get(tree, 0) == @min_i64
    assert_raise FunctionClauseError, fn -> SegmentTreeInt.get(empty, 0) end
    assert_raise FunctionClauseError, fn -> SegmentTreeInt.set(tree, 1, 0) end
    assert_raise FunctionClauseError, fn -> SegmentTreeInt.query(tree, 0, 2) end
  end
end
