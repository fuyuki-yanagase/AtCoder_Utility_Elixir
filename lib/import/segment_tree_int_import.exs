unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.Monoid)) do
  defmodule UtilityElixir.Monoid do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/monoid.ex

    @moduledoc """
    結合律を満たす二項演算と、その左右の単位元をまとめる。

    - `new(identity, combine)` に単位元と2引数の関数を渡す。
    - セグメント木の集約では `combine.(左, 右)` の順で使うため、左右を交換すると結果が変わる演算も指定できる。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.Monoid
    iex> sum = Monoid.new(0, &Kernel.+/2)
    iex> sum.combine.(sum.identity, 4)
    4
    iex> concat = Monoid.new("", &Kernel.<>/2)
    iex> concat.combine.("ab", "cd")
    "abcd"
    ~~~
    """

    @enforce_keys [:identity, :combine]
    defstruct [:identity, :combine]

    @type t(value) :: %__MODULE__{
            identity: value,
            combine: (value, value -> value)
          }

    @doc """
    単位元, 左, 右 の順で値を結合する関数を登録

    ## 使用例

    ~~~elixir
    iex> sum = UtilityElixir.Monoid.new(0, &Kernel.+/2)
    iex> sum.combine.(sum.identity, 4)
    4
    ~~~
    """
    @spec new(value, (value, value -> value)) :: t(value) when value: term()
    def new(identity, combine) when is_function(combine, 2) do
      %__MODULE__{identity: identity, combine: combine}
    end
  end
end

unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.SegmentTreeInt)) do
  defmodule UtilityElixir.SegmentTreeInt do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/segment_tree_int.ex

    @moduledoc """
    符号付き64ビット整数を格納する可変セグメント木。

    - `new/2` に入力値と集約用の `Monoid` を渡す。
    - `set/3` と `add/3` はその場で更新して `:ok` を返す。
    - 集約区間は 0 始まりの半開区間。
    - 最小値には64ビットの最大値、最大値には最小値を単位元に使える。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.{Monoid, SegmentTreeInt}
    iex> min = Monoid.new(9_223_372_036_854_775_807, &Kernel.min/2)
    iex> tree = SegmentTreeInt.new([2, 5, 7], min)
    iex> SegmentTreeInt.set(tree, 0, 8)
    :ok
    iex> SegmentTreeInt.query(tree, 0, 3)
    5
    iex> SegmentTreeInt.add(tree, 2, -4)
    :ok
    iex> SegmentTreeInt.get(tree, 2)
    3
    iex> SegmentTreeInt.all(tree)
    3
    ~~~
    """

    alias UtilityElixir.Monoid

    @enforce_keys [:size, :base, :data, :monoid]
    defstruct [:size, :base, :data, :monoid]

    @typep combine() :: (integer(), integer() -> integer())
    @opaque t() :: %__MODULE__{
              size: non_neg_integer(),
              base: pos_integer(),
              data: :atomics.atomics_ref(),
              monoid: Monoid.t(integer())
            }

    @doc """
    入力順の値とモノイドから木を作り、余った葉は単位元で埋める

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.{Monoid, SegmentTreeInt}
    iex> tree = SegmentTreeInt.new([2, 5, 1], Monoid.new(0, &Kernel.+/2))
    iex> SegmentTreeInt.all(tree)
    8
    ~~~
    """
    @spec new([integer()], Monoid.t(integer())) :: t()
    def new(values, %Monoid{identity: identity, combine: combine} = monoid)
        when is_list(values) and is_integer(identity) do
      size = length(values)
      base = leaf_base(size, 1)
      data = :atomics.new(2 * base - 1, signed: true)

      next_leaf =
        Enum.reduce(values, base, fn value, index ->
          :atomics.put(data, index, value)
          index + 1
        end)

      Enum.each(next_leaf..(2 * base - 1)//1, &:atomics.put(data, &1, identity))
      Enum.each((base - 1)..1//-1, &pull(data, &1, combine))

      %__MODULE__{size: size, base: base, data: data, monoid: monoid}
    end

    @doc "0-indexed indexの値を返す"
    @spec get(t(), non_neg_integer()) :: integer()
    def get(%__MODULE__{size: size, base: base, data: data}, index)
        when is_integer(index) and 0 <= index and index < size do
      :atomics.get(data, base + index)
    end

    @doc "全体の集約値, 空なら単位元"
    @spec all(t()) :: integer()
    def all(%__MODULE__{data: data}), do: :atomics.get(data, 1)

    @doc "0-indexed indexの要素を更新"
    @spec set(t(), non_neg_integer(), integer()) :: :ok
    def set(%__MODULE__{size: size, base: base, data: data, monoid: monoid}, index, value)
        when is_integer(index) and 0 <= index and index < size and is_integer(value) do
      leaf = base + index
      :atomics.put(data, leaf, value)
      rebuild(data, div(leaf, 2), monoid.combine)
    end

    @doc "指定した添字に`delta`を加える"
    @spec add(t(), non_neg_integer(), integer()) :: :ok
    def add(%__MODULE__{} = tree, index, delta) when is_integer(delta) do
      set(tree, index, get(tree, index) + delta)
    end

    @doc """
    半開区間 `[left, right)` を左から結合、空なら単位元

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.{Monoid, SegmentTreeInt}
    iex> tree = SegmentTreeInt.new([2, 5, 1], Monoid.new(0, &Kernel.+/2))
    iex> SegmentTreeInt.set(tree, 1, 7)
    :ok
    iex> SegmentTreeInt.query(tree, 1, 3)
    8
    ~~~
    """
    @spec query(t(), non_neg_integer(), non_neg_integer()) :: integer()
    def query(%__MODULE__{size: size, base: base, data: data, monoid: monoid}, left, right)
        when is_integer(left) and is_integer(right) and 0 <= left and left <= right and
               right <= size do
      identity = monoid.identity
      query_nodes(data, base + left, base + right, identity, identity, monoid.combine)
    end

    # --------------------- Internal Method ---------------------

    # 全要素を収められる最小の葉の段
    @spec leaf_base(non_neg_integer(), pos_integer()) :: pos_integer()
    defp leaf_base(size, base) when size <= base, do: base
    defp leaf_base(size, base), do: leaf_base(size, base * 2)

    # 左右の子を結合して親に書く
    @spec pull(:atomics.atomics_ref(), pos_integer(), combine()) :: :ok
    defp pull(data, node, combine) do
      left = :atomics.get(data, 2 * node)
      right = :atomics.get(data, 2 * node + 1)
      :atomics.put(data, node, combine.(left, right))
    end

    # 変更した葉から根までの集約値を更新
    @spec rebuild(:atomics.atomics_ref(), non_neg_integer(), combine) :: :ok
    defp rebuild(_data, 0, _combine), do: :ok

    defp rebuild(data, node, combine) do
      pull(data, node, combine)
      rebuild(data, div(node, 2), combine)
    end

    # 左右から集約し、最後に左側の結果と右側の結果を結合
    @spec query_nodes(
            :atomics.atomics_ref(),
            pos_integer(),
            pos_integer(),
            integer(),
            integer(),
            combine()
          ) :: integer()
    defp query_nodes(_data, edge, edge, left_acc, right_acc, combine) do
      combine.(left_acc, right_acc)
    end

    defp query_nodes(data, left, right, left_acc, right_acc, combine) do
      {left, left_acc} =
        if rem(left, 2) == 1 do
          {left + 1, combine.(left_acc, :atomics.get(data, left))}
        else
          {left, left_acc}
        end

      {right, right_acc} =
        if rem(right, 2) == 1 do
          {right - 1, combine.(:atomics.get(data, right - 1), right_acc)}
        else
          {right, right_acc}
        end

      query_nodes(data, div(left, 2), div(right, 2), left_acc, right_acc, combine)
    end
  end
end
