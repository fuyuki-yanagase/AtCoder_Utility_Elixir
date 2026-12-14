unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.FenwickTree)) do
  defmodule UtilityElixir.FenwickTree do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/fenwick_tree.ex

    @moduledoc "整数の点加算と半開区間の区間和を扱う可変 Fenwick Tree。内部の部分和は符号付き64ビットに収まる必要があります。"

    import Bitwise, only: [band: 2]

    @enforce_keys [:size, :data]
    defstruct [:size, :data]

    @opaque t() :: %__MODULE__{
              size: non_neg_integer(),
              data: :atomics.atomics_ref()
            }

    @doc "指定した要素数で全要素が0の木を構築"
    @spec new(non_neg_integer()) :: t()
    def new(size) when is_integer(size) and 0 <= size do
      %__MODULE__{size: size, data: :atomics.new(max(size, 1), signed: true)}
    end

    @doc "0 始まりの `index` に `delta` を加え、その場で木を更新して `:ok` を返す。"
    @spec add(t(), non_neg_integer(), integer()) :: :ok
    def add(%__MODULE__{size: size, data: data}, index, delta)
        when is_integer(index) and 0 <= index and index < size and is_integer(delta) do
      add_at(data, index + 1, size, delta)
    end

    @doc "半開区間 `[0, right)` の合計を返す。"
    @spec sum_prefix(t(), non_neg_integer()) :: integer()
    def sum_prefix(%__MODULE__{size: size, data: data}, right)
        when is_integer(right) and 0 <= right and right <= size do
      accumulate(data, right, 0)
    end

    @doc "半開区間`[left, right)`の合計"
    @spec range_sum(t(), non_neg_integer(), non_neg_integer()) :: integer()
    def range_sum(%__MODULE__{size: size} = tree, left, right)
        when is_integer(left) and is_integer(right) and 0 <= left and left <= right and
               right <= size do
      sum_prefix(tree, right) - sum_prefix(tree, left)
    end

    @doc "0-indexedで値を参照"
    @spec get(t(), non_neg_integer()) :: integer()
    def get(%__MODULE__{} = tree, index) when is_integer(index) do
      range_sum(tree, index, index + 1)
    end

    # --------------------- Internal Method ---------------------

    # `index`を含む内部区間を順に更新
    @spec add_at(:atomics.atomics_ref(), pos_integer(), non_neg_integer(), integer()) :: :ok
    defp add_at(_data, index, size, _delta) when size < index, do: :ok

    defp add_at(data, index, size, delta) do
      :atomics.add(data, index, delta)
      add_at(data, index + lowbit(index), size, delta)
    end

    # 右端から内部区間を重複なく足していく
    @spec accumulate(:atomics.atomics_ref(), non_neg_integer(), integer()) :: integer()
    defp accumulate(_data, 0, result), do: result

    defp accumulate(data, index, result) do
      accumulate(data, index - lowbit(index), result + :atomics.get(data, index))
    end

    # 一番下に立っている 1 の位置の値 2^d
    @spec lowbit(pos_integer()) :: pos_integer()
    defp lowbit(index), do: band(index, -index)
  end
end
