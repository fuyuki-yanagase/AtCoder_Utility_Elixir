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

unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.LazySegmentTree)) do
  defmodule UtilityElixir.LazySegmentTree do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/lazy_segment_tree.ex

    @moduledoc """
    点の置換・区間更新・区間集約ができる不変のセグメント木。

    - `new/4` に葉の値、集約用モノイド、更新用モノイド、`mapping.(更新, 集約値)` を渡す。
    - 更新の合成は `combine.(新しい更新, 古い更新)` の順。
    - 区間は 0 始まりの半開区間で、更新関数は新しい木を返す。
    - 更新の合成が可換なら `update_commutative/4` も使える。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.{LazySegmentTree, Monoid}
    iex> sum = Monoid.new({0, 0}, fn {a, n}, {b, m} -> {a + b, n + m} end)
    iex> add = Monoid.new(0, &Kernel.+/2)
    iex> mapping = fn delta, {total, count} -> {total + delta * count, count} end
    iex> tree = LazySegmentTree.new([{2, 1}, {5, 1}, {1, 1}], sum, add, mapping)
    iex> updated = LazySegmentTree.update(tree, 1, 3, 4)
    iex> LazySegmentTree.query(updated, 1, 3)
    {14, 2}
    iex> updated = LazySegmentTree.set(updated, 2, {7, 1})
    iex> LazySegmentTree.get(updated, 2)
    {7, 1}
    iex> LazySegmentTree.all(tree)
    {8, 3}
    ~~~
    """

    alias UtilityElixir.Monoid

    @enforce_keys [:root, :size, :values, :updates, :mapping]
    defstruct [:root, :size, :values, :updates, :mapping]

    @typep tree_node(v, u) ::
             {:leaf, v} | {:branch, v, :none | {:pending, u}, tree_node(v, u), tree_node(v, u)}

    @opaque t(v, u) :: %__MODULE__{
              root: tree_node(v, u) | nil,
              size: non_neg_integer(),
              values: Monoid.t(v),
              updates: Monoid.t(u),
              mapping: (u, v -> v)
            }

    @doc """
    入力値、集約用・更新用のモノイド、更新を適用する関数から木を作る

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.{LazySegmentTree, Monoid}
    iex> sum = Monoid.new({0, 0}, fn {a, n}, {b, m} -> {a + b, n + m} end)
    iex> add = Monoid.new(0, &Kernel.+/2)
    iex> mapping = fn delta, {total, count} -> {total + delta * count, count} end
    iex> tree = LazySegmentTree.new([{2, 1}, {5, 1}], sum, add, mapping)
    iex> LazySegmentTree.all(tree)
    {7, 2}
    ~~~
    """
    @spec new([v], Monoid.t(v), Monoid.t(u), (u, v -> v)) :: t(v, u) when v: term(), u: term()
    def new(items, %Monoid{} = values, %Monoid{} = updates, mapping)
        when is_list(items) and is_function(mapping, 2) do
      size = length(items)
      {root, []} = build(items, size, values.combine)
      %__MODULE__{root: root, size: size, values: values, updates: updates, mapping: mapping}
    end

    @doc "全体の集約値を返す、空なら単位元"
    @spec all(t(v, u)) :: v when v: term(), u: term()
    def all(%__MODULE__{root: nil, values: values}), do: values.identity
    def all(%__MODULE__{root: root}), do: aggregate(root)

    @doc "0-indexed 番目の更新後の値を返す"
    @spec get(t(v, u), non_neg_integer()) :: v when v: term(), u: term()
    def get(%__MODULE__{} = tree, index) when is_integer(index) do
      query(tree, index, index + 1)
    end

    @doc "0-indexed 指定した添字の値を置き換えて新しい木を返す"
    @spec set(t(v, u), non_neg_integer(), v) :: t(v, u) when v: term(), u: term()
    def set(%__MODULE__{root: root, size: size} = tree, index, value)
        when is_integer(index) and 0 <= index and index < size do
      %{tree | root: set_node(root, 0, size, index, value, tree)}
    end

    @doc "0-indexed 半開区間 `[left, right)` に更新を適用した新しい木を返す"
    @spec update(t(v, u), non_neg_integer(), non_neg_integer(), u) :: t(v, u)
          when v: term(), u: term()
    def update(%__MODULE__{root: root, size: size} = tree, left, right, action)
        when is_integer(left) and is_integer(right) and 0 <= left and left <= right and
               right <= size do
      if left == right do
        tree
      else
        %{tree | root: update_node(root, 0, size, left, right, action, tree)}
      end
    end

    @doc "0-indexed 半開区間 `[left, right)` を左から結合、空区間なら単位元"
    @spec query(t(v, u), non_neg_integer(), non_neg_integer()) :: v when v: term(), u: term()
    def query(%__MODULE__{root: root, size: size} = tree, left, right)
        when is_integer(left) and is_integer(right) and 0 <= left and left <= right and
               right <= size do
      if left == right do
        tree.values.identity
      else
        query_node(root, 0, size, left, right, tree)
      end
    end

    # --------------------- Internal Method ---------------------

    # リストの先頭から`count`個を使って部分木を構築
    @spec build([v], non_neg_integer(), (v, v -> v)) :: {tree_node(v, none()) | nil, [v]}
          when v: term
    defp build(items, 0, _combine), do: {nil, items}
    defp build([value | rest], 1, _combine), do: {{:leaf, value}, rest}

    defp build(items, count, combine) do
      mid = div(count, 2)
      {left, rest} = build(items, mid, combine)
      {right, rest} = build(rest, count - mid, combine)
      {join(left, right, combine), rest}
    end

    # 左右の子を結合し、保留の更新が無い親を構築
    @spec join(tree_node(v, u), tree_node(v, u), (v, v -> v)) :: tree_node(v, u)
          when v: term(), u: term()
    defp join(left, right, combine) do
      {:branch, combine.(aggregate(left), aggregate(right)), :none, left, right}
    end

    # ノードに保存されている集約値を返す
    @spec aggregate(tree_node(v, u)) :: v when v: term(), u: term()
    defp aggregate({:leaf, value}), do: value
    defp aggregate({:branch, value, _pending, _left, _right}), do: value

    # 集約値に更新を反映し、枝では子に渡す更新をまとめる
    @spec apply_to(tree_node(v, u), u, t(v, u)) :: tree_node(v, u)
          when v: term(), u: term()
    defp apply_to({:leaf, value}, action, tree), do: {:leaf, tree.mapping.(action, value)}

    defp apply_to({:branch, value, pending, left, right}, action, tree) do
      combined =
        case pending do
          :none -> action
          {:pending, old} -> tree.updates.combine.(action, old)
        end

      {:branch, tree.mapping.(action, value), {:pending, combined}, left, right}
    end

    # 保留中の更新を反映した左右の子を返す
    @spec children(tree_node(v, u), t(v, u)) :: {tree_node(v, u), tree_node(v, u)}
          when v: term(), u: term()
    defp children({:branch, _value, :none, left, right}, _tree), do: {left, right}

    defp children({:branch, _value, {:pending, action}, left, right}, tree) do
      {apply_to(left, action, tree), apply_to(right, action, tree)}
    end

    # 保留中の更新を子に渡しながら対象の葉を置き換える
    @spec set_node(
            tree_node(v, u),
            non_neg_integer(),
            pos_integer(),
            non_neg_integer(),
            v,
            t(v, u)
          ) ::
            tree_node(v, u)
          when v: term(), u: term()
    defp set_node({:leaf, _old}, _start, _stop, _index, value, _tree), do: {:leaf, value}

    defp set_node(node, start, stop, index, value, tree) do
      {l, r} = children(node, tree)
      mid = div(start + stop, 2)
      combine = tree.values.combine

      if index < mid do
        join(set_node(l, start, mid, index, value, tree), r, combine)
      else
        join(l, set_node(r, mid, stop, index, value, tree), combine)
      end
    end

    # 完全に覆われた部分木は、集約値と保留中の更新だけを書き換え
    @spec update_node(
            tree_node(v, u),
            non_neg_integer(),
            pos_integer(),
            non_neg_integer(),
            non_neg_integer(),
            u,
            t(v, u)
          ) :: tree_node(v, u)
          when v: term(), u: term()
    defp update_node(node, start, stop, left, right, _action, _tree)
         when right <= start or stop <= left, do: node

    defp update_node(node, start, stop, left, right, action, tree)
         when left <= start and stop <= right, do: apply_to(node, action, tree)

    defp update_node(node, start, stop, left, right, action, tree) do
      {l, r} = children(node, tree)
      mid = div(start + stop, 2)
      l = update_node(l, start, mid, left, right, action, tree)
      r = update_node(r, mid, stop, left, right, action, tree)
      join(l, r, tree.values.combine)
    end

    # 必要な部分木を集計して 左->右 の順で結合
    @spec query_node(
            tree_node(v, u),
            non_neg_integer(),
            pos_integer(),
            non_neg_integer(),
            non_neg_integer(),
            t(v, u)
          ) :: v
          when v: term(), u: term()
    defp query_node(_node, start, stop, left, right, tree)
         when right <= start or stop <= left, do: tree.values.identity

    defp query_node(node, start, stop, left, right, _tree)
         when left <= start and stop <= right, do: aggregate(node)

    defp query_node(node, start, stop, left, right, tree) do
      {l, r} = children(node, tree)
      mid = div(start + stop, 2)
      a = query_node(l, start, mid, left, right, tree)
      b = query_node(r, mid, stop, left, right, tree)
      tree.values.combine.(a, b)
    end
  end
end
