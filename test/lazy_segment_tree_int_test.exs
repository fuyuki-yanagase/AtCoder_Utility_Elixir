defmodule UtilityElixir.LazySegmentTreeIntTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.{LazySegmentTreeInt, Monoid}

  @min_i64 -9_223_372_036_854_775_808
  @max_i64 9_223_372_036_854_775_807

  @spec init_example() :: LazySegmentTreeInt.t()
  defp init_example do
    LazySegmentTreeInt.new([2, 5, 1, 4], :add, :min)
  end

  test "initialization example" do
    tree = init_example()
    assert LazySegmentTreeInt.update(tree, 1, 3, 10) == :ok
    assert LazySegmentTreeInt.query(tree, 1, 3) == 11
  end

  test "the six presets agree with direct calculations through overlapping updates" do
    initial = [7, -2, 5, 1, 6]
    updates = [{0, 5, 4}, {0, 4, 7}, {1, 2, -3}, {2, 4, 0}, {1, 5, -1}, {2, 2, 9}]

    for mode <- [:add, :assign], aggregation <- [:min, :max, :sum] do
      tree = LazySegmentTreeInt.new(initial, mode, aggregation)

      values =
        Enum.reduce(updates, initial, fn {left, right, action}, values ->
          assert LazySegmentTreeInt.update(tree, left, right, action) == :ok

          updated =
            values
            |> Enum.with_index()
            |> Enum.map(fn {value, index} ->
              cond do
                index < left or index >= right -> value
                mode == :add -> value + action
                mode == :assign -> action
              end
            end)

          for l <- 0..5, r <- l..5 do
            expected = expected_aggregate(Enum.slice(updated, l, r - l), aggregation)
            assert LazySegmentTreeInt.query(tree, l, r) == expected
          end

          updated
        end)

      assert LazySegmentTreeInt.set(tree, 3, -9) == :ok
      assert LazySegmentTreeInt.get(tree, 3) == -9

      assert LazySegmentTreeInt.all(tree) ==
               expected_aggregate(List.replace_at(values, 3, -9), aggregation)

      empty = LazySegmentTreeInt.new([], mode, aggregation)
      assert LazySegmentTreeInt.update(empty, 0, 0, -1) == :ok
      assert LazySegmentTreeInt.all(empty) == expected_aggregate([], aggregation)
    end
  end

  test "assigns signed 64-bit extremes and both zero and negative one" do
    for aggregation <- [:min, :max] do
      tree = LazySegmentTreeInt.new([1, 2, 3, 4], :assign, aggregation)

      for value <- [@min_i64, @max_i64, 0, -1] do
        assert LazySegmentTreeInt.update(tree, 0, 4, value) == :ok
        assert LazySegmentTreeInt.get(tree, 2) == value
        assert LazySegmentTreeInt.all(tree) == value
      end
    end
  end

  test "add-sum handles large aggregate changes that leave the stored sum in range" do
    value = div(@max_i64, 2)
    tree = LazySegmentTreeInt.new([value, value], :add, :sum)

    assert LazySegmentTreeInt.update(tree, 0, 2, -value - 2) == :ok
    assert LazySegmentTreeInt.all(tree) == -4
    assert LazySegmentTreeInt.get(tree, 0) == -2
  end

  test "update_add_min supports presets and the custom min/add configuration" do
    min = Monoid.new(@max_i64, &Kernel.min/2)
    add = Monoid.new(0, &Kernel.+/2)
    mapping = fn delta, value, _width -> value + delta end
    values = [2, 5, 1, 4]
    preset = LazySegmentTreeInt.new(values, :add, :min)
    custom = LazySegmentTreeInt.new(values, min, add, mapping)

    for tree <- [preset, custom] do
      assert LazySegmentTreeInt.update_add_min(tree, 0, 4, 10) == :ok
      assert LazySegmentTreeInt.update_add_min(tree, 2, 4, 3) == :ok
      assert LazySegmentTreeInt.query(tree, 1, 4) == 14
      assert LazySegmentTreeInt.all(tree) == 12
    end
  end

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

  @spec expected_aggregate([integer()], LazySegmentTreeInt.aggregation()) :: integer()
  defp expected_aggregate(values, :min), do: Enum.min(values, fn -> @max_i64 end)
  defp expected_aggregate(values, :max), do: Enum.max(values, fn -> @min_i64 end)
  defp expected_aggregate(values, :sum), do: Enum.sum(values)
end
