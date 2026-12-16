defmodule UtilityElixir.LongestIncreasingSubsequence do
  # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/longest_increasing_subsequence.ex

  @moduledoc """
  入力順を保って選べる最長増加部分列を O(N log N) で求める。

  - 狭義増加では `a < b`、広義増加では `a <= b` を使う。
  - 部分列を構成する添字は 0 始まり。最長の候補が複数あるときは、そのうち1つを返す。
  - `lis_core/2` は部分列の添字に加え、各位置で終わる最長部分列の長さも返す。

  ## 使用例

  ~~~elixir
  iex> alias UtilityElixir.LongestIncreasingSubsequence, as: LIS
  iex> LIS.increasing_subsequence([3, 1, 2, 2, 4])
  [1, 3, 4]
  iex> LIS.non_decreasing_subsequence([3, 1, 2, 2, 4])
  [1, 2, 3, 4]
  ~~~
  """

  alias UtilityElixir.BinarySearch

  @doc """
  最長部分列の添字と、各位置で終わる最長部分列の長さを返す。

  ## 使用例

  ~~~elixir
  iex> alias UtilityElixir.LongestIncreasingSubsequence, as: LIS
  iex> LIS.lis_core([3, 1, 2, 2, 4], true)
  {[1, 3, 4], [1, 1, 2, 2, 3]}
  ~~~
  """

  @spec lis_core([integer()], boolean()) :: {[non_neg_integer()], [pos_integer()]}
  def lis_core([], strict?) when is_boolean(strict?), do: {[], []}

  def lis_core(values, strict?) when is_list(values) and is_boolean(strict?) do
    data = List.to_tuple(values)
    n = tuple_size(data)
    tails = :atomics.new(n, signed: false)
    previous = :atomics.new(n, signed: false)

    {longest, lengths} =
      Enum.reduce(1..n, {0, []}, fn current, {longest, lengths} ->
        value = elem(data, current - 1)

        # 既存の末尾を置き換える位置を探す。なければ末尾に追加する。
        position =
          BinarySearch.first_true(1, longest + 1, fn length ->
            tail_slot = :atomics.get(tails, length)
            tail_value = elem(data, tail_slot - 1)
            if strict?, do: tail_value >= value, else: tail_value > value
          end) || longest + 1

        if position > 1 do
          :atomics.put(previous, current, :atomics.get(tails, position - 1))
        end

        :atomics.put(tails, position, current)
        {max(longest, position), [position | lengths]}
      end)

    last = :atomics.get(tails, longest)
    {restore(previous, last, []), Enum.reverse(lengths)}
  end

  @doc "狭義増加する最長部分列を構成する添字を返す。"
  @spec increasing_subsequence([integer()]) :: [non_neg_integer()]
  def increasing_subsequence(values), do: values |> lis_core(true) |> elem(0)

  @doc "広義増加する最長部分列を構成する添字を返す。"
  @spec non_decreasing_subsequence([integer()]) :: [non_neg_integer()]
  def non_decreasing_subsequence(values), do: values |> lis_core(false) |> elem(0)

  @doc "各位置で終わる狭義増加部分列の最大長を返す。"
  @spec increasing_subsequence_dp([integer()]) :: [pos_integer()]
  def increasing_subsequence_dp(values), do: values |> lis_core(true) |> elem(1)

  @doc "各位置で終わる広義増加部分列の最大長を返す。"
  @spec non_decreasing_subsequence_dp([integer()]) :: [pos_integer()]
  def non_decreasing_subsequence_dp(values), do: values |> lis_core(false) |> elem(1)

  # 1 始まりの位置で直前の要素をたどり、0 始まりの添字に戻す。
  @spec restore(:atomics.atomics_ref(), non_neg_integer(), [non_neg_integer()]) ::
          [non_neg_integer()]
  defp restore(_previous, 0, indices), do: indices

  defp restore(previous, current, indices) do
    restore(previous, :atomics.get(previous, current), [current - 1 | indices])
  end
end
