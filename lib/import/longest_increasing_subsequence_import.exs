unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.BinarySearch)) do
  defmodule UtilityElixir.BinarySearch do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/binary_search.ex

    @moduledoc """
    昇順のタプルや `:array` の境界と、単調な条件を満たす整数を二分探索する。

    - 要素の位置は 0 始まり。該当箇所がなければ `nil` を返す。
    - `first_true/3` は `false` から `true`、`last_true/3` は `true` から `false` へ切り替わる条件を受け取る。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.BinarySearch, as: BS
    iex> values = {1, 3, 3, 5}
    iex> BS.binary_search(values, 3)
    1
    iex> BS.lower_bound(values, 3)
    1
    iex> BS.upper_bound(values, 3)
    3
    iex> BS.less_than_or_equal_max(values, 3)
    2
    iex> array = :array.from_list([1, 3, 3, 5])
    iex> BS.lower_bound_array(array, 3)
    1
    iex> BS.first_true(0, 10, &(&1 >= 4))
    4
    iex> BS.last_true(0, 10, &(&1 <= 4))
    4
    ~~~
    """

    @spec binary_search(tuple(), term()) :: non_neg_integer() | nil
    def binary_search(values, target) when is_tuple(values) do
      case lower_bound(values, target) do
        nil -> nil
        index -> if elem(values, index) == target, do: index, else: nil
      end
    end

    @spec binary_search_array(:array.array(), term()) :: non_neg_integer() | nil
    def binary_search_array(values, target) do
      case lower_bound_array(values, target) do
        nil -> nil
        index -> if :array.get(index, values) == target, do: index, else: nil
      end
    end

    @doc """
    昇順のタプルで、検索値以上の最初の位置を返す。該当する位置がなければ `nil`。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.BinarySearch.lower_bound({1, 3, 3, 5}, 3)
    1
    ~~~
    """
    @spec lower_bound(tuple(), term()) :: non_neg_integer() | nil
    def lower_bound(values, target) when is_tuple(values) do
      first_index(tuple_size(values), fn i -> elem(values, i) >= target end)
    end

    @doc """
    昇順のタプルで、検索値より大きい最初の位置を返す。該当する位置がなければ `nil`。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.BinarySearch.upper_bound({1, 3, 3, 5}, 3)
    3
    ~~~
    """
    @spec upper_bound(tuple(), term()) :: non_neg_integer() | nil
    def upper_bound(values, target) when is_tuple(values) do
      first_index(tuple_size(values), fn i -> elem(values, i) > target end)
    end

    @spec lower_bound_array(:array.array(), term()) :: non_neg_integer() | nil
    def lower_bound_array(values, target) do
      first_index(:array.size(values), fn i -> :array.get(i, values) >= target end)
    end

    @spec upper_bound_array(:array.array(), term()) :: non_neg_integer() | nil
    def upper_bound_array(values, target) do
      first_index(:array.size(values), fn i -> :array.get(i, values) > target end)
    end

    @spec less_than_max(tuple(), term()) :: non_neg_integer() | nil
    def less_than_max(values, target) when is_tuple(values) do
      previous_index(lower_bound(values, target), tuple_size(values))
    end

    @spec less_than_or_equal_max(tuple(), term()) :: non_neg_integer() | nil
    def less_than_or_equal_max(values, target) when is_tuple(values) do
      previous_index(upper_bound(values, target), tuple_size(values))
    end

    @spec less_than_max_array(:array.array(), term()) :: non_neg_integer() | nil
    def less_than_max_array(values, target) do
      previous_index(lower_bound_array(values, target), :array.size(values))
    end

    @spec less_than_or_equal_max_array(:array.array(), term()) :: non_neg_integer() | nil
    def less_than_or_equal_max_array(values, target) do
      previous_index(upper_bound_array(values, target), :array.size(values))
    end

    @doc """
    半開区間 `[left, right)` で最初に `true` となる整数を返す。条件は `false` から `true` へ切り替わる。

    該当する整数がなければ `nil` を返す。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.BinarySearch.first_true(0, 10, &(&1 >= 4))
    4
    ~~~
    """
    @spec first_true(integer(), integer(), (integer() -> boolean())) ::
            integer() | nil
    def first_true(left, right, matches?)
        when is_integer(left) and is_integer(right) and
               left <= right and is_function(matches?, 1) do
      case search(left, right, matches?) do
        ^right -> nil
        index -> index
      end
    end

    @doc """
    半開区間 `[left, right)` で最後に `true` となる整数を返す。条件は `true` から `false` へ切り替わる。

    該当する整数がなければ `nil` を返す。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.BinarySearch.last_true(0, 10, &(&1 <= 4))
    4
    ~~~
    """
    @spec last_true(integer(), integer(), (integer() -> boolean())) ::
            integer() | nil
    def last_true(left, right, matches?)
        when is_integer(left) and is_integer(right) and
               left <= right and is_function(matches?, 1) do
      # 最初に false となる位置を探索
      boundary = search(left, right, fn i -> not matches?.(i) end)

      # その1つ手前が最後に true となる位置
      if boundary > left, do: boundary - 1, else: nil
    end

    # --------------------- Internal Method ---------------------

    @spec first_index(non_neg_integer(), (non_neg_integer() -> boolean())) ::
            non_neg_integer() | nil
    defp first_index(size, matches?) do
      case search(0, size, matches?) do
        ^size -> nil
        index -> index
      end
    end

    # 二分探索
    @spec search(integer(), integer(), (integer() -> boolean())) :: integer()
    defp search(left, right, _matches?) when left == right, do: left

    defp search(left, right, matches?) do
      mid = left + div(right - left, 2)

      if matches?.(mid) do
        search(left, mid, matches?)
      else
        search(mid + 1, right, matches?)
      end
    end

    @spec previous_index(non_neg_integer() | nil, non_neg_integer()) :: non_neg_integer() | nil
    defp previous_index(boundary, size) do
      index = boundary || size
      if index > 0, do: index - 1, else: nil
    end
  end
end

unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.LongestIncreasingSubsequence)) do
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
end
