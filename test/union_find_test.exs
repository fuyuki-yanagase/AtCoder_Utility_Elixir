defmodule UtilityElixir.UnionFindTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.UnionFind, as: UF

  @spec init_example() :: UF.t()
  defp init_example do
    UF.new(4)
  end

  test "initialization example" do
    uf = init_example()
    assert ^uf = UF.unite(uf, 0, 2)
    assert UF.connected?(uf, 0, 2)
    assert UF.size(uf, 2) == 2
  end

  test "starts with isolated vertices and accepts zero vertices" do
    assert UF.groups(UF.new(0)) == []

    uf = UF.new(3)
    assert UF.groups(uf) == [[0], [1], [2]]
    assert UF.root(uf, 1) == 1
    assert UF.size(uf, 1) == 1
    refute UF.connected?(uf, 0, 1)
  end

  test "keeps the root of the larger component in either argument order" do
    for {u, v} <- [{0, 2}, {2, 0}] do
      uf = UF.new(3) |> UF.unite(0, 1)
      larger_root = UF.root(uf, 0)
      merged = UF.unite(uf, u, v)

      assert UF.root(merged, 2) == larger_root
      assert UF.size(merged, 2) == 3
      assert UF.connected?(merged, 1, 2)
    end
  end

  test "lists components in vertex order and preserves sizes across repeated unions" do
    initial = UF.new(6)

    merged =
      initial
      |> UF.unite(1, 4)
      |> UF.unite(0, 3)
      |> UF.unite(3, 5)

    updated = merged |> UF.unite(5, 0) |> UF.unite(4, 4)

    assert UF.groups(updated) == [[0, 3, 5], [1, 4], [2]]
    assert UF.size(updated, 0) == 3
    assert UF.size(updated, 4) == 2
    assert UF.groups(initial) == [[0, 3, 5], [1, 4], [2]]
  end

  test "rejects vertices outside the configured size" do
    empty = UF.new(0)
    assert_raise ArgumentError, fn -> UF.root(empty, 0) end

    uf = UF.new(2)
    assert_raise ArgumentError, fn -> UF.size(uf, -1) end
    assert_raise ArgumentError, fn -> UF.unite(uf, 0, 2) end
    assert UF.groups(uf) == [[0], [1]]
  end
end
