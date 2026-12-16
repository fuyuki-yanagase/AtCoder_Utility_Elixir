defmodule UtilityElixir.LongestIncreasingSubsequenceTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.LongestIncreasingSubsequence, as: LIS

  @spec init_example() :: [integer()]
  defp init_example do
    [3, 1, 2, 2, 4]
  end

  test "initialization example distinguishes strict and non-decreasing subsequences" do
    values = init_example()

    assert LIS.increasing_subsequence(values) == [1, 3, 4]
    assert LIS.non_decreasing_subsequence(values) == [1, 2, 3, 4]
    assert LIS.increasing_subsequence_dp(values) == [1, 1, 2, 2, 3]
    assert LIS.non_decreasing_subsequence_dp(values) == [1, 1, 2, 3, 4]
  end

  test "handles empty and single-element inputs" do
    for strict? <- [true, false] do
      assert LIS.lis_core([], strict?) == {[], []}
      assert LIS.lis_core([-7], strict?) == {[0], [1]}
    end
  end

  test "accepts integers outside the atomics range" do
    big = 2 ** 90
    values = [big, -big, 0, big]

    assert LIS.lis_core(values, true) == {[1, 2, 3], [1, 1, 2, 3]}
    assert LIS.lis_core(values, false) == {[1, 2, 3], [1, 1, 2, 3]}
  end

  test "matches quadratic DP and reconstructs valid subsequences" do
    :rand.seed(:exsss, {197, 203, 243})

    for _ <- 1..1_000 do
      size = :rand.uniform(19) - 1
      values = for _ <- 1..size//1, do: :rand.uniform(9) - 5

      for strict? <- [true, false] do
        ordered? = if strict?, do: &Kernel.</2, else: &Kernel.<=/2
        {indices, lengths} = LIS.lis_core(values, strict?)

        assert lengths == quadratic_lengths(values, ordered?)
        assert length(indices) == Enum.max(lengths, fn -> 0 end)
        assert Enum.all?(indices, &(&1 >= 0 and &1 < size))

        for [left, right] <- Enum.chunk_every(indices, 2, 1, :discard) do
          assert left < right
          assert ordered?.(Enum.at(values, left), Enum.at(values, right))
        end
      end
    end
  end

  @spec quadratic_lengths([integer()], (integer(), integer() -> boolean())) :: [pos_integer()]
  defp quadratic_lengths(values, ordered?) do
    values
    |> Enum.reduce([], fn value, previous ->
      longest =
        Enum.reduce(previous, 0, fn {earlier, length}, longest ->
          if ordered?.(earlier, value), do: max(longest, length), else: longest
        end)

      [{value, longest + 1} | previous]
    end)
    |> Enum.reverse()
    |> Enum.map(&elem(&1, 1))
  end
end
