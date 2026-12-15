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

unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.SegmentTree)) do
  defmodule UtilityElixir.SegmentTree do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/segment_tree.ex

    @moduledoc """
    点の置換と区間集約ができる不変のセグメント木。

    - `new/2` に、入力値のリストと集約用の `Monoid` を渡す。
    - `query/3` は 0 始まりの半開区間 `[left, right)` を左から結合し、`set/3` は更新後の木を返す。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.{Monoid, SegmentTree}
    iex> sum = Monoid.new(0, &Kernel.+/2)
    iex> tree = SegmentTree.new([2, 5, 1, 4], sum)
    iex> SegmentTree.query(tree, 1, 3)
    6
    iex> updated = SegmentTree.set(tree, 2, 10)
    iex> SegmentTree.get(updated, 2)
    10
    iex> SegmentTree.all(updated)
    21
    iex> SegmentTree.all(tree)
    12
    ~~~
    """

    alias UtilityElixir.Monoid

    @enforce_keys [:root, :size, :monoid]
    defstruct [:root, :size, :monoid]

    @typep combine(value) :: (value, value -> value)
    @typep tree_node(value) ::
             {:leaf, value} | {:branch, value, tree_node(value), tree_node(value)}

    @opaque t(value) :: %__MODULE__{
              root: tree_node(value) | nil,
              size: non_neg_integer(),
              monoid: Monoid.t(value)
            }

    @doc """
    入力順の値とモノイドからセグ木を構築

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.{Monoid, SegmentTree}
    iex> tree = SegmentTree.new([2, 5, 1], Monoid.new(0, &Kernel.+/2))
    iex> SegmentTree.all(tree)
    8
    ~~~
    """
    @spec new([value], Monoid.t(value)) :: t(value) when value: term()
    def new([], %Monoid{} = monoid) do
      %__MODULE__{root: nil, size: 0, monoid: monoid}
    end

    def new([_ | _] = values, %Monoid{combine: combine} = monoid) do
      size = length(values)
      {root, []} = build(values, size, combine)
      %__MODULE__{root: root, size: size, monoid: monoid}
    end

    @doc "全体の集約値, 空なら単位元"
    @spec all(t(value)) :: value when value: term()
    def all(%__MODULE__{root: nil, monoid: %Monoid{identity: identity}}), do: identity
    def all(%__MODULE__{root: root}), do: aggregate(root)

    @doc "0-indexed の添字の値を返す"
    @spec get(t(value), non_neg_integer()) :: value when value: term
    def get(%__MODULE__{} = tree, index) when is_integer(index) do
      query(tree, index, index + 1)
    end

    @doc "0-indexed の添字を値で置き換え。新しいセグ木を返す"
    @spec set(t(value), non_neg_integer(), value) :: t(value) when value: term()
    def set(%__MODULE__{root: root, size: size, monoid: monoid} = tree, index, value)
        when is_integer(index) and 0 <= index and index < size do
      %{tree | root: set_node(root, size, index, value, monoid.combine)}
    end

    @doc """
    半開区間 `[left, right)` を左から結合、空区間は単位元

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.{Monoid, SegmentTree}
    iex> tree = SegmentTree.new([2, 5, 1], Monoid.new(0, &Kernel.+/2))
    iex> SegmentTree.query(tree, 1, 3)
    6
    ~~~
    """
    @spec query(t(value), non_neg_integer(), non_neg_integer()) :: value when value: term()
    def query(%__MODULE__{root: root, size: size, monoid: monoid}, left, right)
        when is_integer(left) and is_integer(right) and 0 <= left and left <= right and
               right <= size do
      if left == right do
        monoid.identity
      else
        query_node(root, size, left, right, monoid.combine)
      end
    end

    # --------------------- Internal Method ---------------------

    # リストの先頭から`count`個消費し、部分木と残りのリストを返す
    @spec build([value], pos_integer(), combine(value)) :: {tree_node(value), [value]}
          when value: term()
    defp build([value | rest], 1, _combine), do: {{:leaf, value}, rest}

    defp build(values, count, combine) do
      left_count = div(count, 2)
      {left, rest} = build(values, left_count, combine)
      {right, rest} = build(rest, count - left_count, combine)
      {join(left, right, combine), rest}
    end

    # 左右の部分木を結合し、集約値を持つ親ノードを構築
    @spec join(tree_node(value), tree_node(value), combine(value)) :: tree_node(value)
          when value: term()
    defp join(left, right, combine) do
      {:branch, combine.(aggregate(left), aggregate(right)), left, right}
    end

    # ノードに保存した集約値を返す
    @spec aggregate(tree_node(value)) :: value when value: term()
    defp aggregate({:leaf, value}), do: value
    defp aggregate({:branch, value, _left, _right}), do: value

    # 対象の葉までの経路を作り直し、親の集約値を更新
    @spec set_node(tree_node(value), pos_integer(), non_neg_integer(), value, combine(value)) ::
            tree_node(value)
          when value: term()
    defp set_node({:leaf, _old}, 1, 0, value, _combine), do: {:leaf, value}

    defp set_node({:branch, _old, left, right}, size, index, value, combine) do
      mid = div(size, 2)

      if index < mid do
        join(set_node(left, mid, index, value, combine), right, combine)
      else
        join(left, set_node(right, size - mid, index - mid, value, combine), combine)
      end
    end

    # 部分木の先頭を0とする半開区間を集約
    @spec query_node(
            tree_node(value),
            pos_integer(),
            non_neg_integer(),
            pos_integer(),
            combine(value)
          ) :: value
          when value: term()
    defp query_node(node, size, 0, size, _combine), do: aggregate(node)

    defp query_node({:branch, _value, left_node, right_node}, size, left, right, combine) do
      mid = div(size, 2)

      cond do
        right <= mid ->
          query_node(left_node, mid, left, right, combine)

        mid <= left ->
          query_node(right_node, size - mid, left - mid, right - mid, combine)

        true ->
          a = query_node(left_node, mid, left, mid, combine)
          b = query_node(right_node, size - mid, 0, right - mid, combine)
          combine.(a, b)
      end
    end
  end
end
