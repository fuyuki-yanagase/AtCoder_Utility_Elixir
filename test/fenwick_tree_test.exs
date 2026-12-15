defmodule UtilityElixir.FenwickTreeTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.FenwickTree, as: FT

  @spec init_example() :: FT.t()
  defp init_example do
    FT.new(5)
  end

  test "initialization example" do
    tree = init_example()
    assert FT.add(tree, 1, 4) == :ok
    assert FT.sum_prefix(tree, 2) == 4
  end

  test "prefix and range sums agree with direct sums after signed point updates" do
    for size <- 0..17 do
      tree = FT.new(size)

      values =
        for index <- 0..(size - 1)//1 do
          delta = rem(index, 7) - 4
          assert FT.add(tree, index, delta) == :ok
          assert FT.add(tree, index, 2) == :ok
          assert FT.get(tree, index) == delta + 2
          delta + 2
        end

      for right <- 0..size do
        expected = values |> Enum.take(right) |> Enum.sum()
        assert FT.sum_prefix(tree, right) == expected
      end

      for left <- 0..size, right <- left..size do
        expected = values |> Enum.slice(left, right - left) |> Enum.sum()
        assert FT.range_sum(tree, left, right) == expected
      end
    end
  end

  test "updates the same tree and keeps separately created trees independent" do
    tree = FT.new(3)
    same_tree = tree
    other_tree = FT.new(3)

    assert FT.add(tree, 2, 5) == :ok
    assert FT.get(same_tree, 2) == 5
    assert FT.sum_prefix(other_tree, 3) == 0
  end

  test "stores both ends of the signed 64-bit range" do
    max_tree = FT.new(1)
    min_tree = FT.new(1)

    assert FT.add(max_tree, 0, 9_223_372_036_854_775_807) == :ok
    assert FT.add(min_tree, 0, -9_223_372_036_854_775_808) == :ok
    assert FT.get(max_tree, 0) == 9_223_372_036_854_775_807
    assert FT.get(min_tree, 0) == -9_223_372_036_854_775_808
  end

  test "rejects invalid indices and intervals" do
    tree = FT.new(2)
    empty = FT.new(0)

    assert_raise FunctionClauseError, fn -> FT.new(-1) end
    assert_raise FunctionClauseError, fn -> FT.add(tree, -1, 3) end
    assert_raise FunctionClauseError, fn -> FT.add(tree, 2, 3) end
    assert_raise FunctionClauseError, fn -> FT.get(empty, 0) end
    assert_raise FunctionClauseError, fn -> FT.sum_prefix(tree, 3) end
    assert_raise FunctionClauseError, fn -> FT.range_sum(tree, 2, 1) end
  end
end
