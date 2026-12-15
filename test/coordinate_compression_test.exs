defmodule UtilityElixir.CoordinateCompressionTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.CoordinateCompression, as: CC

  @spec init_example() :: {CC.t(), [non_neg_integer()]}
  defp init_example do
    CC.with_indices([50, -10, 50, 20])
  end

  test "initialization example" do
    {table, indices} = init_example()
    assert indices == [2, 0, 2, 1]
    assert CC.get(table, 2) == 50
  end

  test "compresses signed coordinates and preserves input order in the indices" do
    {table, indices} = CC.with_indices([50, -10, 50, 20])

    assert CC.size(table) == 3
    assert indices == [2, 0, 2, 1]

    for {value, index} <- [{-10, 0}, {20, 1}, {50, 2}] do
      assert CC.index(table, value) == index
      assert CC.get(table, index) == value
    end

    assert CC.index(table, 30) == nil
    assert CC.get(table, -1) == nil
    assert CC.get(table, 3) == nil
  end

  test "bounds return the first matching index or nil" do
    table = CC.new([50, -10, 20, 20])

    for {value, lower, upper} <- [
          {-11, 0, 0},
          {-10, 0, 1},
          {20, 1, 2},
          {30, 2, 2},
          {50, 2, nil},
          {51, nil, nil}
        ] do
      assert CC.lower_bound(table, value) == lower
      assert CC.upper_bound(table, value) == upper
    end
  end

  test "maps half-open ranges to numeric indices, including unregistered endpoints" do
    table = CC.new([50, -10, 20])

    assert CC.range(table, -10, 20) == {0, 1}
    assert CC.range(table, 0, 50) == {1, 2}
    assert CC.range(table, 0, 51) == {1, 3}
    assert CC.range(table, 60, 80) == {3, 3}
    assert CC.range(table, 5, 5) == {1, 1}
    assert_raise FunctionClauseError, fn -> CC.range(table, 20, 0) end
  end

  test "supports an empty compression table" do
    {table, indices} = CC.with_indices([])

    assert indices == []
    assert CC.size(table) == 0
    assert CC.index(table, 0) == nil
    assert CC.get(table, 0) == nil
    assert CC.lower_bound(table, 0) == nil
    assert CC.upper_bound(table, 0) == nil
    assert CC.range(table, -10, 10) == {0, 0}
  end
end
