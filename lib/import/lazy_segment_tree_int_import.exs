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

unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.LazySegmentTreeInt)) do
  defmodule UtilityElixir.LazySegmentTreeInt do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/lazy_segment_tree_int.ex

    @moduledoc """
    1プロセスで操作する可変遅延セグメント木。値・集約値・保留中の更新は符号付き64ビットに収める。

    - `new/3` は更新に `:add`（加算）か `:assign`（代入）、集約に `:min`・`:max`・`:sum` を受け取る。
    - `update/4` は選んだ更新を 0 始まりの半開区間に適用し、`set/3` は1要素を置き換える。
    - 区間加算・最小値には `update_add_min/4` も使える。
    - 独自の演算には `new/4` に集約用モノイド、更新用モノイド、`mapping.(更新, 集約値, 区間長)` を渡す。
    - 更新の合成は `combine.(新しい更新, 古い更新)` の順。

    ## 使用例

    ### 区間加算と最小値

    ~~~elixir
    iex> alias UtilityElixir.LazySegmentTreeInt
    iex> tree = LazySegmentTreeInt.new([2, 5, 1, 4], :add, :min)
    iex> LazySegmentTreeInt.update(tree, 1, 3, 10)
    :ok
    iex> LazySegmentTreeInt.query(tree, 1, 3)
    11
    iex> LazySegmentTreeInt.set(tree, 2, 3)
    :ok
    iex> LazySegmentTreeInt.get(tree, 2)
    3
    iex> LazySegmentTreeInt.update_add_min(tree, 2, 4, -1)
    :ok
    iex> LazySegmentTreeInt.query(tree, 2, 4)
    2
    ~~~

    ### 区間代入と区間和

    ~~~elixir
    iex> alias UtilityElixir.LazySegmentTreeInt
    iex> assigned = LazySegmentTreeInt.new([2, 5, 1, 4], :assign, :sum)
    iex> LazySegmentTreeInt.update(assigned, 1, 3, 7)
    :ok
    iex> LazySegmentTreeInt.all(assigned)
    20
    ~~~

    ### モノイドを直接指定

    ~~~elixir
    iex> alias UtilityElixir.{LazySegmentTreeInt, Monoid}
    iex> sum = Monoid.new(0, &Kernel.+/2)
    iex> mapping = fn delta, total, width -> total + delta * width end
    iex> custom = LazySegmentTreeInt.new([2, 5], sum, sum, mapping)
    iex> LazySegmentTreeInt.update(custom, 0, 2, 3)
    :ok
    iex> LazySegmentTreeInt.all(custom)
    13
    ~~~
    """

    alias UtilityElixir.Monoid

    @enforce_keys [:size, :base, :data, :lazy, :values, :updates, :mapping]
    defstruct [
      :size,
      :base,
      :data,
      :lazy,
      :values,
      :updates,
      :mapping,
      :assignment_flags,
      preset: :custom
    ]

    @type aggregation() :: :min | :max | :sum
    @typep preset() :: :custom | {:add | :assign, aggregation()}
    @typep mapping() :: (integer(), integer(), pos_integer() -> integer())
    @opaque t() :: %__MODULE__{
              size: non_neg_integer(),
              base: pos_integer(),
              data: :atomics.atomics_ref(),
              lazy: :atomics.atomics_ref(),
              values: Monoid.t(integer()),
              updates: Monoid.t(integer()) | nil,
              mapping: mapping(),
              assignment_flags: :atomics.atomics_ref() | nil,
              preset: preset()
            }

    @min_i64 -9_223_372_036_854_775_808
    @max_i64 9_223_372_036_854_775_807
    @compile {:inline,
              combine_preset: 3, uniform_aggregate: 3, add_to_aggregate: 3, pending_action: 2}

    @doc """
    区間加算 `:add` または区間代入 `:assign` と、集約 `:min`・`:max`・`:sum` を指定して木を作る。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.LazySegmentTreeInt, as: Tree
    iex> tree = Tree.new([2, 5, 1], :add, :min)
    iex> Tree.all(tree)
    1

    iex> alias UtilityElixir.LazySegmentTreeInt, as: Tree
    iex> tree = Tree.new([2, 5, 1], :assign, :sum)
    iex> Tree.all(tree)
    8
    ~~~
    """
    @spec new([integer()], :add | :assign, aggregation()) :: t()
    def new(items, :add, aggregation) when is_list(items) and aggregation in [:min, :max, :sum] do
      mapping = fn delta, value, width -> value + uniform_aggregate(aggregation, delta, width) end

      build(
        items,
        value_monoid(aggregation),
        Monoid.new(0, &Kernel.+/2),
        mapping,
        {:add, aggregation}
      )
    end

    def new(items, :assign, aggregation)
        when is_list(items) and aggregation in [:min, :max, :sum] do
      mapping = fn value, _old, width -> uniform_aggregate(aggregation, value, width) end
      build(items, value_monoid(aggregation), nil, mapping, {:assign, aggregation})
    end

    @doc """
    入力値、集約用・更新用モノイド、更新を適用する関数から木を作る。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.{LazySegmentTreeInt, Monoid}
    iex> sum = Monoid.new(0, &Kernel.+/2)
    iex> mapping = fn delta, total, width -> total + delta * width end
    iex> tree = LazySegmentTreeInt.new([2, 5], sum, sum, mapping)
    iex> LazySegmentTreeInt.all(tree)
    7
    ~~~
    """
    @spec new([integer()], Monoid.t(integer()), Monoid.t(integer()), mapping()) :: t()
    def new(items, %Monoid{} = values, %Monoid{} = updates, mapping)
        when is_list(items) and is_function(mapping, 3) do
      build(items, values, updates, mapping, :custom)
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

    @doc """
    半開区間 `[left, right)` に構築時に指定した更新を適用し、`:ok` を返す。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.LazySegmentTreeInt, as: Tree
    iex> tree = Tree.new([2, 5, 1], :assign, :sum)
    iex> Tree.update(tree, 1, 3, 4)
    :ok
    iex> Tree.all(tree)
    10
    ~~~
    """
    @spec update(t(), non_neg_integer(), non_neg_integer(), integer()) :: :ok
    def update(%__MODULE__{size: size}, left, left, action)
        when is_integer(left) and 0 <= left and left <= size and is_integer(action), do: :ok

    def update(%__MODULE__{size: size} = tree, left, right, action)
        when is_integer(left) and is_integer(right) and is_integer(action) and
               0 <= left and left <= right and right <= size do
      case tree do
        %__MODULE__{updates: %Monoid{identity: ^action}} ->
          :ok

        %__MODULE__{preset: {:add, aggregation}} ->
          update_add_node(tree, 1, tree.base, left, right, action, aggregation)
          :ok

        _ ->
          update_node(tree, 1, tree.base, left, right, action)
      end
    end

    @doc """
    区間加算・最小値の木を高速に更新する。`new/4` で作る場合も同じ演算と更新単位元 `0` を使う。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.LazySegmentTreeInt, as: Tree
    iex> tree = Tree.new([2, 5, 1], :add, :min)
    iex> Tree.update_add_min(tree, 1, 3, 10)
    :ok
    iex> Tree.query(tree, 1, 3)
    11
    ~~~
    """
    @spec update_add_min(t(), non_neg_integer(), non_neg_integer(), integer()) :: :ok
    def update_add_min(
          %__MODULE__{size: size, preset: preset, updates: %Monoid{identity: 0}} = tree,
          left,
          right,
          delta
        )
        when preset in [:custom, {:add, :min}] and is_integer(left) and is_integer(right) and
               is_integer(delta) and 0 <= left and left <= right and right <= size do
      if left < right and delta != 0 do
        update_add_node(tree, 1, tree.base, left, right, delta, :min)
      end

      :ok
    end

    @doc """
    半開区間 `[left, right)` の集約値を返す。空区間なら単位元を返す。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.LazySegmentTreeInt, as: Tree
    iex> tree = Tree.new([2, 5, 1, 4], :add, :min)
    iex> Tree.update(tree, 1, 3, 10)
    :ok
    iex> Tree.query(tree, 1, 3)
    11
    ~~~
    """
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

    # 入力を葉に格納し、残りを単位元で埋めて下から集約する。
    @spec build([integer()], Monoid.t(integer()), Monoid.t(integer()) | nil, mapping(), preset()) ::
            t()
    defp build(items, values, updates, mapping, preset) do
      size = length(items)
      base = leaf_base(size, 1)
      data = :atomics.new(2 * base - 1, signed: true)
      lazy = :atomics.new(max(base - 1, 1), signed: true)

      assignment_flags =
        if match?({:assign, _}, preset), do: :atomics.new(max(base - 1, 1), signed: false)

      tree = %__MODULE__{
        size: size,
        base: base,
        data: data,
        lazy: lazy,
        values: values,
        updates: updates,
        mapping: mapping,
        assignment_flags: assignment_flags,
        preset: preset
      }

      next_leaf =
        Enum.reduce(items, base, fn value, index ->
          :atomics.put(data, index, value)
          index + 1
        end)

      Enum.each(next_leaf..(2 * base - 1)//1, &:atomics.put(data, &1, values.identity))

      case updates do
        %Monoid{identity: identity} when identity != 0 ->
          Enum.each(1..(base - 1)//1, &:atomics.put(lazy, &1, identity))

        _ ->
          :ok
      end

      Enum.each((base - 1)..1//-1, &pull(tree, &1))
      tree
    end

    # 集約ごとの単位元と結合演算を返す。
    @spec value_monoid(aggregation()) :: Monoid.t(integer())
    defp value_monoid(:min), do: Monoid.new(@max_i64, &Kernel.min/2)
    defp value_monoid(:max), do: Monoid.new(@min_i64, &Kernel.max/2)
    defp value_monoid(:sum), do: Monoid.new(0, &Kernel.+/2)

    # 区間の各要素が同じ値の場合の集約値を求める。
    @spec uniform_aggregate(aggregation(), integer(), pos_integer()) :: integer()
    defp uniform_aggregate(:sum, value, width), do: value * width
    defp uniform_aggregate(_aggregation, value, _width), do: value

    # 加算の専用経路で左右の集約値を結合する。
    @spec combine_preset(aggregation(), integer(), integer()) :: integer()
    defp combine_preset(:min, left, right), do: min(left, right)
    defp combine_preset(:max, left, right), do: max(left, right)
    defp combine_preset(:sum, left, right), do: left + right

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
    defp apply_to(%__MODULE__{preset: {:assign, aggregation}} = tree, node, width, action) do
      :atomics.put(tree.data, node, uniform_aggregate(aggregation, action, width))

      if width > 1 do
        :atomics.put(tree.lazy, node, action)
        :atomics.put(tree.assignment_flags, node, 1)
      else
        :ok
      end
    end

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
      case pending_action(tree, node) do
        nil ->
          :ok

        action ->
          half = div(width, 2)
          apply_to(tree, 2 * node, half, action)
          apply_to(tree, 2 * node + 1, half, action)

          if tree.assignment_flags == nil do
            :atomics.put(tree.lazy, node, tree.updates.identity)
          else
            :atomics.put(tree.assignment_flags, node, 0)
          end
      end
    end

    # 保留中の更新を取得する。代入値とは別のフラグで保留の有無を判定する。
    @spec pending_action(t(), pos_integer()) :: integer() | nil
    defp pending_action(%__MODULE__{assignment_flags: nil, lazy: lazy, updates: updates}, node) do
      action = :atomics.get(lazy, node)
      if action != updates.identity, do: action
    end

    defp pending_action(%__MODULE__{assignment_flags: flags, lazy: lazy}, node) do
      if :atomics.get(flags, node) != 0, do: :atomics.get(lazy, node)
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

    # 可換な加算は親の保留を残したまま更新し、更新後の集約値を呼び出し元へ返す。
    @spec update_add_node(
            t(),
            pos_integer(),
            pos_integer(),
            non_neg_integer(),
            pos_integer(),
            integer(),
            aggregation()
          ) ::
            integer()
    defp update_add_node(tree, node, width, 0, width, delta, aggregation) do
      if width > 1, do: :atomics.add(tree.lazy, node, delta)
      add_to_aggregate(tree.data, node, uniform_aggregate(aggregation, delta, width))
    end

    defp update_add_node(tree, node, width, left, right, delta, aggregation) do
      half = div(width, 2)
      left_node = 2 * node
      right_node = left_node + 1

      {a, b} =
        cond do
          right <= half ->
            {update_add_node(tree, left_node, half, left, right, delta, aggregation),
             :atomics.get(tree.data, right_node)}

          half <= left ->
            {:atomics.get(tree.data, left_node),
             update_add_node(
               tree,
               right_node,
               half,
               left - half,
               right - half,
               delta,
               aggregation
             )}

          true ->
            {update_add_node(tree, left_node, half, left, half, delta, aggregation),
             update_add_node(tree, right_node, half, 0, right - half, delta, aggregation)}
        end

      pending = :atomics.get(tree.lazy, node)
      value = combine_preset(aggregation, a, b) + uniform_aggregate(aggregation, pending, width)
      :atomics.put(tree.data, node, value)
      value
    end

    # 和の増分だけが64ビットの範囲外になる場合も、最終値を計算して書く。
    @spec add_to_aggregate(:atomics.atomics_ref(), pos_integer(), integer()) :: integer()
    defp add_to_aggregate(data, node, delta) when delta < @min_i64 or delta > @max_i64 do
      value = :atomics.get(data, node) + delta
      :atomics.put(data, node, value)
      value
    end

    defp add_to_aggregate(data, node, delta), do: :atomics.add_get(data, node, delta)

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

      case pending_action(tree, node) do
        nil -> result
        action -> tree.mapping.(action, result, right - left)
      end
    end
  end
end
