unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.BinarySearch)) do
  defmodule UtilityElixir.BinarySearch do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/binary_search.ex

    @moduledoc "昇順のタプルと :array を対象にした二分探索。0 始まりの位置を返し、該当する要素がなければ nil を返す。"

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

    @spec lower_bound(tuple(), term()) :: non_neg_integer() | nil
    def lower_bound(values, target) when is_tuple(values) do
      first_index(tuple_size(values), fn i -> elem(values, i) >= target end)
    end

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
    @spec search(non_neg_integer(), non_neg_integer(), (non_neg_integer() -> boolean())) ::
            non_neg_integer()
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

    @moduledoc "整数の座標を昇順に並べ、重複を除いて 0 始まりの添字に変換"

    alias UtilityElixir.BinarySearch

    @enforce_keys [:values, :index_by_value]
    defstruct [:values, :index_by_value]

    @opaque t() :: %__MODULE__{
              values: tuple(),
              index_by_value: %{optional(integer()) => non_neg_integer()}
            }

    @doc "座標を昇順に並べ、重複を取り除いて座標圧縮表を構築"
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

    @doc "座標の半開区間 `[left, right)` を添え字の半開区間 `{first, last_exclusive}` に変換"
    @spec range(t(), integer(), integer()) :: {non_neg_integer(), non_neg_integer()}
    def range(table, left, right) when is_integer(left) and is_integer(right) and left <= right do
      count = size(table)
      {lower_bound(table, left) || count, lower_bound(table, right) || count}
    end

    # --------------------- Internal Method ---------------------
  end
end
