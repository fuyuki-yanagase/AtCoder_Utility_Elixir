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
