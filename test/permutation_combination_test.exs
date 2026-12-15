defmodule UtilityElixir.PermutationCombinationTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.PermutationCombination, as: PC

  @spec init_example() :: PC.t()
  defp init_example do
    PC.new(10, 998_244_353)
  end

  test "initialization example" do
    table = init_example()
    assert PC.ncr(table, 5, 2) == 10
    assert PC.npr(table, 5, 2) == 20
  end

  test "precomputed and direct results agree with exact factorials" do
    for {max_n, modulus} <- [{0, 2}, {16, 17}, {4, 25}] do
      table = PC.new(max_n, modulus)

      for n <- 0..max_n, r <- 0..n do
        permutations = div(factorial(n), factorial(n - r))
        combinations = div(permutations, factorial(r))

        assert PC.npr(table, n, r) == rem(permutations, modulus)
        assert PC.npr_direct(n, r, modulus) == rem(permutations, modulus)
        assert PC.ncr(table, n, r) == rem(combinations, modulus)
        assert PC.ncr_direct(n, r, modulus) == rem(combinations, modulus)
      end
    end
  end

  test "invalid selections return zero" do
    table = PC.new(5, 7)

    for r <- [-1, 6] do
      assert PC.npr(table, 5, r) == 0
      assert PC.ncr(table, 5, r) == 0
      assert PC.npr_direct(5, r, 7) == 0
      assert PC.ncr_direct(5, r, 7) == 0
    end

    assert PC.npr_direct(-1, 0, 7) == 0
    assert PC.ncr_direct(-1, 0, 7) == 0
  end

  test "direct queries can exceed the modulus" do
    assert PC.ncr_direct(100, 1, 7) == 2
    assert PC.ncr_direct(100, 99, 7) == 2
    assert PC.ncr_direct(10, 2, 8) == nil
    assert PC.npr_direct(10, 2, 8) == 2
  end

  test "rejects unavailable precomputation and out-of-range queries" do
    assert_raise ArgumentError, fn -> PC.new(2, 8) end
    assert_raise FunctionClauseError, fn -> PC.new(7, 7) end

    table = PC.new(5, 7)
    assert_raise ArgumentError, fn -> PC.ncr(table, 6, 2) end
    assert_raise ArgumentError, fn -> PC.npr(table, 6, 2) end
  end

  @spec factorial(non_neg_integer()) :: pos_integer()
  defp factorial(n), do: Enum.product(1..n//1)
end
