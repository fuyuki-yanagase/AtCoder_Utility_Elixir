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

unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.CoordinateCompression)) do
  defmodule UtilityElixir.CoordinateCompression do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/coordinate_compression.ex

    @moduledoc """
    整数の座標に、昇順で 0 始まりの添字を割り当てる。

    - `new/1` は重複を除いた圧縮表を作る。
    - 入力順の添字も必要なら `with_indices/1` を使う。
    - `range/3` は元の半開区間を圧縮後の半開区間に変換する。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.CoordinateCompression, as: CC
    iex> table = CC.new([50, -10, 50, 20])
    iex> {_table, indices} = CC.with_indices([50, -10, 50, 20])
    iex> indices
    [2, 0, 2, 1]
    iex> CC.index(table, 20)
    1
    iex> CC.get(table, 2)
    50
    iex> CC.size(table)
    3
    iex> CC.lower_bound(table, 30)
    2
    iex> CC.upper_bound(table, 50)
    nil
    iex> CC.range(table, 0, 50)
    {1, 2}
    ~~~
    """

    alias UtilityElixir.BinarySearch

    @enforce_keys [:values, :index_by_value]
    defstruct [:values, :index_by_value]

    @opaque t() :: %__MODULE__{
              values: tuple(),
              index_by_value: %{optional(integer()) => non_neg_integer()}
            }

    @doc """
    座標を昇順に並べ、重複を取り除いて座標圧縮表を構築

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.CoordinateCompression, as: CC
    iex> table = CC.new([50, -10, 50, 20])
    iex> CC.index(table, 20)
    1
    ~~~
    """
    @spec new([integer()]) :: t()
    def new(values) when is_list(values) do
      unique = values |> Enum.sort() |> Enum.dedup()

      %__MODULE__{
        values: List.to_tuple(unique),
        index_by_value: unique |> Enum.with_index() |> Map.new()
      }
    end

    @doc "圧縮表と入力順に並べた圧縮後の添字を返す"
    @spec with_indices([integer()]) :: {t(), [non_neg_integer()]}
    def with_indices(values) do
      table = new(values)
      indices = Enum.map(values, &Map.fetch!(table.index_by_value, &1))
      {table, indices}
    end

    @doc "指定した座標の添字、存在しないなら nil"
    @spec index(t(), integer()) :: non_neg_integer() | nil
    def index(%__MODULE__{index_by_value: indices}, value) when is_integer(value) do
      Map.get(indices, value)
    end

    @doc "添字から元の座標、範囲外なら nil"
    @spec get(t(), integer()) :: integer() | nil
    def get(%__MODULE__{values: values}, index) when is_integer(index) do
      if 0 <= index and index < tuple_size(values), do: elem(values, index), else: nil
    end

    @doc "重複を取り除いた座標の個数"
    @spec size(t()) :: non_neg_integer()
    def size(%__MODULE__{values: values}), do: tuple_size(values)

    @doc "`value` 以上の最初の添字、該当する座標が無ければ nil"
    @spec lower_bound(t(), integer()) :: non_neg_integer() | nil
    def lower_bound(%__MODULE__{values: values}, value) when is_integer(value) do
      BinarySearch.lower_bound(values, value)
    end

    @doc "`value` より大きい最初の添字、該当する座標が無ければ nil"
    @spec upper_bound(t(), integer()) :: non_neg_integer() | nil
    def upper_bound(%__MODULE__{values: values}, value)
        when is_integer(value) do
      BinarySearch.upper_bound(values, value)
    end

    @doc """
    座標の半開区間 `[left, right)` を添え字の半開区間 `{first, last_exclusive}` に変換

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.CoordinateCompression, as: CC
    iex> table = CC.new([50, -10, 20])
    iex> CC.range(table, 0, 50)
    {1, 2}
    ~~~
    """
    @spec range(t(), integer(), integer()) :: {non_neg_integer(), non_neg_integer()}
    def range(table, left, right) when is_integer(left) and is_integer(right) and left <= right do
      count = size(table)
      {lower_bound(table, left) || count, lower_bound(table, right) || count}
    end

    # --------------------- Internal Method ---------------------
  end
end
