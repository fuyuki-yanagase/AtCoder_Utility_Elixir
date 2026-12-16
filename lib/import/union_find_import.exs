unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.UnionFind)) do
  defmodule UtilityElixir.UnionFind do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/union_find.ex

    @moduledoc """
    頂点を併合し、同じ連結成分に属するかを調べる可変の Union-Find。

    - `new(n)` は `0` から `n - 1` までを別々の集合として初期化する。
    - `unite/3` はその場で併合する。同じ構造体を参照する変数からも更新後の状態が見える。
    - 成分の大きさは `size/2`、全成分は `groups/1` で取得する。
    - 併合は複数の要素を書き換えるので、操作は1プロセスで行う。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.UnionFind, as: UF
    iex> uf = UF.new(4)
    iex> ^uf = UF.unite(uf, 0, 2)
    iex> UF.connected?(uf, 0, 2)
    true
    iex> UF.connected?(uf, 0, 1)
    false
    iex> UF.size(uf, 2)
    2
    iex> UF.groups(uf)
    [[0, 2], [1], [3]]
    ~~~
    """

    @enforce_keys [:size, :parent_or_size]
    defstruct [:size, :parent_or_size]

    @type vertex() :: non_neg_integer()
    @typep parents() :: :atomics.atomics_ref()
    @opaque t() :: %__MODULE__{size: non_neg_integer(), parent_or_size: parents()}

    @doc """
    指定した個数の頂点を、それぞれ独立した集合として初期化する。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.UnionFind, as: UF
    iex> uf = UF.new(4)
    iex> UF.size(uf, 0)
    1
    ~~~
    """
    @spec new(non_neg_integer()) :: t()
    def new(n) when is_integer(n) and n >= 0 do
      %__MODULE__{size: n, parent_or_size: :atomics.new(max(n, 1), signed: true)}
    end

    def new(_n), do: raise(ArgumentError, "頂点数は0以上の整数で指定してください")

    @doc "指定した頂点が属する成分の代表頂点を返す。"
    @spec root(t(), vertex()) :: vertex()
    def root(%__MODULE__{size: n, parent_or_size: parents}, node) do
      root_slot(parents, vertex_slot!(node, n)) - 1
    end

    @doc """
    2頂点の成分をその場で併合し、更新した Union-Find 自身を返す。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.UnionFind, as: UF
    iex> uf = UF.new(3)
    iex> ^uf = UF.unite(uf, 0, 1)
    iex> UF.connected?(uf, 0, 1)
    true
    ~~~
    """
    @spec unite(t(), vertex(), vertex()) :: t()
    def unite(%__MODULE__{size: n, parent_or_size: parents} = uf, u, v) do
      slot_u = vertex_slot!(u, n)
      slot_v = vertex_slot!(v, n)
      ru = compress(parents, slot_u)
      rv = compress(parents, slot_v)

      if ru != rv do
        size_u = negative_size(parents, ru)
        size_v = negative_size(parents, rv)

        # 負のサイズが小さい方が大きい成分。
        {child, parent} = if size_u < size_v, do: {rv, ru}, else: {ru, rv}

        :atomics.put(parents, child, parent)
        :atomics.put(parents, parent, size_u + size_v)
      end

      uf
    end

    @doc "2頂点が同じ成分に属するかを返す。"
    @spec connected?(t(), vertex(), vertex()) :: boolean()
    def connected?(uf, u, v), do: root(uf, u) == root(uf, v)

    @doc "指定した頂点が属する成分の頂点数を返す。"
    @spec size(t(), vertex()) :: pos_integer()
    def size(%__MODULE__{size: n, parent_or_size: parents}, node) do
      slot = root_slot(parents, vertex_slot!(node, n))
      -negative_size(parents, slot)
    end

    @doc "各成分の頂点を昇順に並べ、成分を最小の頂点番号順に返す。"
    @spec groups(t()) :: [[vertex()]]
    def groups(%__MODULE__{size: n} = uf) do
      0..(n - 1)//1
      |> Enum.group_by(&root(uf, &1))
      |> Map.values()
      |> Enum.sort_by(&hd/1)
    end

    # --------------------- Internal Method ---------------------

    # 0 は初期値の単独頂点、負値は根の負の成分サイズ、正値は親の1始まり添字。
    @spec negative_size(parents(), pos_integer()) :: neg_integer()
    defp negative_size(parents, slot), do: min(-1, :atomics.get(parents, slot))

    @spec vertex_slot!(vertex(), non_neg_integer()) :: pos_integer()
    defp vertex_slot!(node, n) when is_integer(node) and 0 <= node and node < n, do: node + 1
    defp vertex_slot!(_node, _n), do: raise(ArgumentError, "頂点番号が範囲外です")

    @spec root_slot(parents(), pos_integer()) :: pos_integer()
    defp root_slot(parents, slot) do
      parent = :atomics.get(parents, slot)
      if parent <= 0, do: slot, else: root_slot(parents, parent)
    end

    @spec compress(parents(), pos_integer()) :: pos_integer()
    defp compress(parents, slot) do
      parent = :atomics.get(parents, slot)

      if parent <= 0 do
        slot
      else
        representative = compress(parents, parent)
        if parent != representative, do: :atomics.put(parents, slot, representative)
        representative
      end
    end
  end
end
