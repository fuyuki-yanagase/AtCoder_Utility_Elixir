unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.Monoid)) do
  defmodule UtilityElixir.Monoid do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/monoid.ex

    @moduledoc "結合律を満たす二項演算, 単位元"

    @enforce_keys [:identity, :combine]
    defstruct [:identity, :combine]

    @type t(value) :: %__MODULE__{
            identity: value,
            combine: (value, value -> value)
          }

    @doc "単位元, 左, 右 の順で値を結合する関数を登録"
    @spec new(value, (value, value -> value)) :: t(value) when value: term()
    def new(identity, combine) when is_function(combine, 2) do
      %__MODULE__{identity: identity, combine: combine}
    end
  end
end

unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.LazySegmentTreeInt)) do
  defmodule UtilityElixir.LazySegmentTreeInt do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/lazy_segment_tree_int.ex

    @moduledoc "符号付き64ビット整数を格納する、1プロセスで操作する可変遅延セグメント木"

    alias UtilityElixir.Monoid

    @enforce_keys [:size, :base, :data, :lazy, :values, :updates, :mapping]
    defstruct [:size, :base, :data, :lazy, :values, :updates, :mapping]

    @typep mapping() :: (integer(), integer(), pos_integer() -> integer())
    @opaque t() :: %__MODULE__{
              size: non_neg_integer(),
              base: pos_integer(),
              data: :atomics.atomics_ref(),
              lazy: :atomics.atomics_ref(),
              values: Monoid.t(integer()),
              updates: Monoid.t(integer()),
              mapping: mapping()
            }

    @doc "入力値、集約用・更新用モノイド、更新を適用する関数から木を作る。"
    @spec new([integer()], Monoid.t(integer()), Monoid.t(integer()), mapping()) :: t()
    def new(items, %Monoid{} = values, %Monoid{} = updates, mapping)
        when is_list(items) and is_function(mapping, 3) do
      size = length(items)
      base = leaf_base(size, 1)
      data = :atomics.new(2 * base - 1, signed: true)
      lazy = :atomics.new(max(base - 1, 1), signed: true)

      tree = %__MODULE__{
        size: size,
        base: base,
        data: data,
        lazy: lazy,
        values: values,
        updates: updates,
        mapping: mapping
      }

      next_leaf =
        Enum.reduce(items, base, fn value, index ->
          :atomics.put(data, index, value)
          index + 1
        end)

      Enum.each(next_leaf..(2 * base - 1)//1, &:atomics.put(data, &1, values.identity))

      if updates.identity != 0 do
        Enum.each(1..(base - 1)//1, &:atomics.put(lazy, &1, updates.identity))
      end

      Enum.each((base - 1)..1//-1, &pull(tree, &1))
      tree
    end

    @doc "全体の集約値を返す。空の木なら集約用の単位元を返す。"
    @spec all(t()) :: integer()
    def all(%__MODULE__{data: data}), do: :atomics.get(data, 1)

    @doc "0 始まりの添字にある、更新を反映した値を返す。"
    @spec get(t(), non_neg_integer()) :: integer()
    def get(%__MODULE__{} = tree, index) when is_integer(index) do
      query(tree, index, index + 1)
    end

    @doc "指定した添字の値をその場で置き換え、`:ok` を返す。"
    @spec set(t(), non_neg_integer(), integer()) :: :ok
    def set(%__MODULE__{size: size} = tree, index, value)
        when is_integer(index) and 0 <= index and index < size and is_integer(value) do
      set_node(tree, 1, tree.base, index, value)
    end

    @doc "半開区間 `[left, right)` をその場で更新し、`:ok` を返す。"
    @spec update(t(), non_neg_integer(), non_neg_integer(), integer()) :: :ok
    def update(%__MODULE__{size: size} = tree, left, right, action)
        when is_integer(left) and is_integer(right) and is_integer(action) and
               0 <= left and left <= right and right <= size do
      if left == right or action == tree.updates.identity do
        :ok
      else
        update_node(tree, 1, tree.base, left, right, action)
      end
    end

    @doc "半開区間 `[left, right)` の集約値を返す。空区間なら単位元を返す。"
    @spec query(t(), non_neg_integer(), non_neg_integer()) :: integer()
    def query(%__MODULE__{size: size} = tree, left, right)
        when is_integer(left) and is_integer(right) and 0 <= left and left <= right and
               right <= size do
      if left == right do
        tree.values.identity
      else
        query_node(tree, 1, tree.base, left, right)
      end
    end

    # --------------------- Internal Method ---------------------

    # 全要素を収められる最小の2のべき乗を返す。
    @spec leaf_base(non_neg_integer(), pos_integer()) :: pos_integer()
    defp leaf_base(size, base) when size <= base, do: base
    defp leaf_base(size, base), do: leaf_base(size, 2 * base)

    # 左右の子を結合し、親の集約値を書き直す。
    @spec pull(t(), pos_integer()) :: :ok
    defp pull(tree, node) do
      left = :atomics.get(tree.data, 2 * node)
      right = :atomics.get(tree.data, 2 * node + 1)
      :atomics.put(tree.data, node, tree.values.combine.(left, right))
    end

    # ノードの集約値を更新し、内部ノードなら子に渡す更新を合成する。
    @spec apply_to(t(), pos_integer(), pos_integer(), integer()) :: :ok
    defp apply_to(tree, node, width, action) do
      value = :atomics.get(tree.data, node)
      :atomics.put(tree.data, node, tree.mapping.(action, value, width))

      if width > 1 do
        old = :atomics.get(tree.lazy, node)
        :atomics.put(tree.lazy, node, tree.updates.combine.(action, old))
      else
        :ok
      end
    end

    # 保留していた更新を左右の子へ渡し、親の保留を解除する。
    @spec push(t(), pos_integer(), pos_integer()) :: :ok
    defp push(tree, node, width) do
      action = :atomics.get(tree.lazy, node)
      identity = tree.updates.identity

      if action == identity do
        :ok
      else
        half = div(width, 2)
        apply_to(tree, 2 * node, half, action)
        apply_to(tree, 2 * node + 1, half, action)
        :atomics.put(tree.lazy, node, identity)
      end
    end

    # 保留を伝播しながら、部分木内の指定の葉を置き換える。
    @spec set_node(t(), pos_integer(), pos_integer(), non_neg_integer(), integer()) :: :ok
    defp set_node(tree, node, 1, 0, value), do: :atomics.put(tree.data, node, value)

    defp set_node(tree, node, width, index, value) do
      push(tree, node, width)
      half = div(width, 2)

      if index < half do
        set_node(tree, 2 * node, half, index, value)
      else
        set_node(tree, 2 * node + 1, half, index - half, value)
      end

      pull(tree, node)
    end

    # 部分木内の相対区間を更新し、全体が対象なら更新を保留する。
    @spec update_node(
            t(),
            pos_integer(),
            pos_integer(),
            non_neg_integer(),
            pos_integer(),
            integer()
          ) ::
            :ok
    defp update_node(tree, node, width, 0, width, action) do
      apply_to(tree, node, width, action)
    end

    defp update_node(tree, node, width, left, right, action) do
      push(tree, node, width)
      half = div(width, 2)

      cond do
        right <= half ->
          update_node(tree, 2 * node, half, left, right, action)

        half <= left ->
          update_node(tree, 2 * node + 1, half, left - half, right - half, action)

        true ->
          update_node(tree, 2 * node, half, left, half, action)
          update_node(tree, 2 * node + 1, half, 0, right - half, action)
      end

      pull(tree, node)
    end

    # 部分木内の相対区間を集約し、親の保留更新を結果だけに適用する。
    @spec query_node(t(), pos_integer(), pos_integer(), non_neg_integer(), pos_integer()) ::
            integer()
    defp query_node(tree, node, width, 0, width), do: :atomics.get(tree.data, node)

    defp query_node(tree, node, width, left, right) do
      half = div(width, 2)

      result =
        cond do
          right <= half ->
            query_node(tree, 2 * node, half, left, right)

          half <= left ->
            query_node(tree, 2 * node + 1, half, left - half, right - half)

          true ->
            a = query_node(tree, 2 * node, half, left, half)
            b = query_node(tree, 2 * node + 1, half, 0, right - half)
            tree.values.combine.(a, b)
        end

      action = :atomics.get(tree.lazy, node)

      if action == tree.updates.identity,
        do: result,
        else: tree.mapping.(action, result, right - left)
    end
  end
end
