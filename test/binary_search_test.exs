defmodule UtilityElixir.BinarySearchTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.BinarySearch, as: BS

  @spec init_example() :: {tuple(), :array.array(integer())}
  defp init_example do
    {{1, 3, 3, 5}, :array.from_list([1, 3, 3, 5])}
  end

  test "initialization example" do
    {tuple, array} = init_example()
    assert BS.lower_bound(tuple, 3) == 1
    assert BS.upper_bound_array(array, 3) == 3
  end

  test "finds the first equal index and skips absent values" do
    tuple = {1, 3, 3, 5}
    array = :array.from_list([1, 3, 3, 5])

    assert BS.binary_search(tuple, 3) == 1
    assert BS.binary_search_array(array, 3) == 1
    assert BS.binary_search(tuple, 4) == nil
    assert BS.binary_search_array(array, 4) == nil
    assert BS.binary_search(tuple, 6) == nil
    assert BS.binary_search_array(array, 6) == nil
  end

  test "returns both bounds for repeated values and handles the ends" do
    tuple = {1, 3, 3, 5}
    array = :array.fix(:array.from_list([1, 3, 3, 5]))

    assert BS.lower_bound(tuple, 3) == 1
    assert BS.lower_bound_array(array, 3) == 1
    assert BS.upper_bound(tuple, 3) == 3
    assert BS.upper_bound_array(array, 3) == 3
    assert BS.lower_bound(tuple, 0) == 0
    assert BS.lower_bound_array(array, 0) == 0
    assert BS.upper_bound(tuple, 5) == nil
    assert BS.upper_bound_array(array, 5) == nil
  end

  test "finds the last index below or at most the target" do
    tuple = {1, 3, 3, 5}
    array = :array.from_list([1, 3, 3, 5])

    for {target, less, at_most} <- [{0, nil, nil}, {1, nil, 0}, {3, 0, 2}, {6, 3, 3}] do
      assert BS.less_than_max(tuple, target) == less
      assert BS.less_than_max_array(array, target) == less
      assert BS.less_than_or_equal_max(tuple, target) == at_most
      assert BS.less_than_or_equal_max_array(array, target) == at_most
    end
  end

  test "returns nil on empty tuples and arrays" do
    for name <- [
          :binary_search,
          :lower_bound,
          :upper_bound,
          :less_than_max,
          :less_than_or_equal_max
        ] do
      assert apply(BS, name, [{}, 3]) == nil
    end

    for name <- [
          :binary_search_array,
          :lower_bound_array,
          :upper_bound_array,
          :less_than_max_array,
          :less_than_or_equal_max_array
        ] do
      assert apply(BS, name, [:array.new(0, fixed: true), 3]) == nil
    end
  end

  test "first_true finds where a predicate changes from false to true" do
    assert BS.first_true(-5, 3, &(&1 >= -2)) == -2
    assert BS.first_true(-5, 3, &(&1 >= 2)) == 2
    assert BS.first_true(-5, 3, &(&1 >= -5)) == -5
    assert BS.first_true(-5, 3, &(&1 >= 3)) == nil
    assert BS.first_true(-1, 0, &(&1 == -1)) == -1
  end

  test "last_true finds the last index before the predicate turns false" do
    assert BS.last_true(-5, 3, &(&1 <= -2)) == -2
    assert BS.last_true(-5, 3, &(&1 <= -5)) == -5
    assert BS.last_true(-5, 3, &(&1 <= 2)) == 2
    assert BS.last_true(-5, 3, &(&1 < -5)) == nil
    assert BS.last_true(-1, 0, &(&1 == -1)) == -1
  end

  test "empty ranges return nil without calling the predicate" do
    predicate = fn _ -> flunk("the predicate must not be called for an empty range") end

    assert BS.first_true(-2, -2, predicate) == nil
    assert BS.last_true(-2, -2, predicate) == nil
  end
end
