unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.UnionFind)) do
  defmodule UtilityElixir.UnionFind do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/union_find.ex

    @moduledoc """
    頂点を併合し、同じ連結成分に属するかを調べる不変の Union-Find。

    - `new(n)` は `0` から `n - 1` までを別々の集合として初期化する。
    - `unite/3` の戻り値を次の操作に渡す。
    - 成分の大きさは `size/2`、全成分は `groups/1` で取得する。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.UnionFind, as: UF
    iex> uf = UF.new(4)
    iex> uf = UF.unite(uf, 0, 2)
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

    @enforce_keys [:parent_or_size]
    defstruct [:parent_or_size]

    @type vertex() :: non_neg_integer()
    @typep parents() :: :array.array(integer())
    @opaque t() :: %__MODULE__{parent_or_size: parents()}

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
    def new(n) do
      %__MODULE__{parent_or_size: :array.new(n, default: -1, fixed: true)}
    end

    # 頂点 -> 根
    @spec root(t(), vertex()) :: vertex()
    def root(%__MODULE__{parent_or_size: parents} = uf, node) do
      parent = :array.get(node, parents)
      if parent < 0, do: node, else: root(uf, parent)
    end

    # u, vを結合
    @spec unite(t(), vertex(), vertex()) :: t()
    def unite(%__MODULE__{parent_or_size: parents} = uf, u, v) do
      {ru, parents} = compress(parents, u)
      {rv, parents} = compress(parents, v)

      parents =
        if ru == rv do
          parents
        else
          size_u = :array.get(ru, parents)
          size_v = :array.get(rv, parents)

          # サイズは負の値で保持するので小さい方が大きい集合
          {child, parent} = if size_u < size_v, do: {rv, ru}, else: {ru, rv}

          parents = :array.set(child, parent, parents)
          :array.set(parent, size_u + size_v, parents)
        end

      %{uf | parent_or_size: parents}
    end

    @spec connected?(t(), vertex(), vertex()) :: boolean()
    def connected?(uf, u, v), do: root(uf, u) == root(uf, v)

    @spec size(t(), vertex()) :: pos_integer()
    def size(%__MODULE__{parent_or_size: parents} = uf, node) do
      -:array.get(root(uf, node), parents)
    end

    @spec groups(t()) :: [[vertex()]]
    def groups(%__MODULE__{parent_or_size: parents} = uf) do
      last = :array.size(parents) - 1

      0..last//1
      |> Enum.group_by(&root(uf, &1))
      |> Map.values()
      |> Enum.sort_by(&hd/1)
    end

    # --------------------- Internal Method ---------------------

    @spec compress(parents(), vertex()) :: {vertex(), parents()}
    defp compress(parents, node) do
      parent = :array.get(node, parents)

      if parent < 0 do
        {node, parents}
      else
        {representative, parents} = compress(parents, parent)

        if parent == representative do
          {representative, parents}
        else
          {representative, :array.set(node, representative, parents)}
        end
      end
    end
  end
end
