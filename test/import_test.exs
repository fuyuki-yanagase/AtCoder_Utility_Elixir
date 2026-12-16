defmodule UtilityElixir.ImportTest do
  use ExUnit.Case

  @spec init_example() :: UtilityElixir.PriorityQueue.t(term())
  defp init_example do
    path = Path.expand("../lib/import/priority_queue_import.exs", __DIR__)
    assert Code.ensure_loaded?(UtilityElixir.PriorityQueue)
    assert Code.compile_file(path) == []
    UtilityElixir.PriorityQueue.new_min()
  end

  test "initialization example with a loaded standalone import" do
    queue = init_example()

    assert queue |> UtilityElixir.PriorityQueue.push(3) |> UtilityElixir.PriorityQueue.peek() ==
             {:ok, 3}
  end

  test "the standalone copies retain their library modules" do
    modules = [
      {"binary_search", UtilityElixir.BinarySearch},
      {"eratos", UtilityElixir.Eratos},
      {"fast_scanner", UtilityElixir.FastScanner},
      {"fast_writer", UtilityElixir.FastWriter},
      {"fenwick_tree", UtilityElixir.FenwickTree},
      {"gcd_lcm", UtilityElixir.GcdLcm},
      {"mod_int", UtilityElixir.ModInt},
      {"mod_pow", UtilityElixir.ModPow},
      {"prime_factorize", UtilityElixir.PrimeFactorize},
      {"priority_queue", UtilityElixir.PriorityQueue},
      {"trie_tree", UtilityElixir.ByteTrie},
      {"union_find", UtilityElixir.UnionFind}
    ]

    for {name, module} <- modules do
      standalone = read_source!(Path.expand("../lib/import/#{name}_import.exs", __DIR__))
      assert standalone == guarded_source(name, module)
    end
  end

  test "the standalone Dijkstra copy includes the namespaced priority queue" do
    standalone = read_source!(Path.expand("../lib/import/dijkstra_import.exs", __DIR__))

    queue = guarded_source("priority_queue", UtilityElixir.PriorityQueue)
    solver = guarded_source("dijkstra", UtilityElixir.Dijkstra)
    assert standalone == queue <> "\n" <> solver
  end

  test "the standalone coordinate compression copy includes BinarySearch" do
    path = Path.expand("../lib/import/coordinate_compression_import.exs", __DIR__)
    standalone = read_source!(path)

    search = guarded_source("binary_search", UtilityElixir.BinarySearch)
    compression = guarded_source("coordinate_compression", UtilityElixir.CoordinateCompression)
    assert standalone == search <> "\n" <> compression
    assert Code.ensure_loaded?(UtilityElixir.BinarySearch)
    assert Code.ensure_loaded?(UtilityElixir.CoordinateCompression)
    assert Code.compile_file(path) == []
  end

  test "the standalone longest increasing subsequence copy includes BinarySearch" do
    path = Path.expand("../lib/import/longest_increasing_subsequence_import.exs", __DIR__)
    standalone = read_source!(path)

    search = guarded_source("binary_search", UtilityElixir.BinarySearch)

    lis =
      guarded_source("longest_increasing_subsequence", UtilityElixir.LongestIncreasingSubsequence)

    assert standalone == search <> "\n" <> lis
    assert Code.ensure_loaded?(UtilityElixir.BinarySearch)
    assert Code.ensure_loaded?(UtilityElixir.LongestIncreasingSubsequence)
    assert Code.compile_file(path) == []
  end

  test "the standalone permutation and combination copy includes ModPow" do
    path = Path.expand("../lib/import/permutation_combination_import.exs", __DIR__)
    standalone = read_source!(path)

    mod_pow = guarded_source("mod_pow", UtilityElixir.ModPow)
    combination = guarded_source("permutation_combination", UtilityElixir.PermutationCombination)
    assert standalone == mod_pow <> "\n" <> combination
    assert Code.ensure_loaded?(UtilityElixir.ModPow)
    assert Code.ensure_loaded?(UtilityElixir.PermutationCombination)
    assert Code.compile_file(path) == []
  end

  test "the standalone segment tree copy includes Monoid" do
    path = Path.expand("../lib/import/segment_tree_import.exs", __DIR__)
    standalone = read_source!(path)

    monoid = guarded_source("monoid", UtilityElixir.Monoid)
    segment_tree = guarded_source("segment_tree", UtilityElixir.SegmentTree)
    assert standalone == monoid <> "\n" <> segment_tree
    assert Code.ensure_loaded?(UtilityElixir.Monoid)
    assert Code.ensure_loaded?(UtilityElixir.SegmentTree)
    assert Code.compile_file(path) == []
  end

  test "the standalone integer segment tree copy includes Monoid" do
    path = Path.expand("../lib/import/segment_tree_int_import.exs", __DIR__)
    standalone = read_source!(path)

    monoid = guarded_source("monoid", UtilityElixir.Monoid)
    segment_tree = guarded_source("segment_tree_int", UtilityElixir.SegmentTreeInt)
    assert standalone == monoid <> "\n" <> segment_tree
    assert Code.ensure_loaded?(UtilityElixir.Monoid)
    assert Code.ensure_loaded?(UtilityElixir.SegmentTreeInt)
    assert Code.compile_file(path) == []
  end

  test "the standalone lazy segment tree copy includes Monoid" do
    path = Path.expand("../lib/import/lazy_segment_tree_import.exs", __DIR__)
    standalone = read_source!(path)

    monoid = guarded_source("monoid", UtilityElixir.Monoid)
    lazy_segment_tree = guarded_source("lazy_segment_tree", UtilityElixir.LazySegmentTree)
    assert standalone == monoid <> "\n" <> lazy_segment_tree
    assert Code.ensure_loaded?(UtilityElixir.Monoid)
    assert Code.ensure_loaded?(UtilityElixir.LazySegmentTree)
    assert Code.compile_file(path) == []
  end

  test "the standalone integer lazy segment tree copy includes Monoid" do
    path = Path.expand("../lib/import/lazy_segment_tree_int_import.exs", __DIR__)
    standalone = read_source!(path)

    monoid = guarded_source("monoid", UtilityElixir.Monoid)
    segment_tree = guarded_source("lazy_segment_tree_int", UtilityElixir.LazySegmentTreeInt)
    assert standalone == monoid <> "\n" <> segment_tree
    assert Code.ensure_loaded?(UtilityElixir.Monoid)
    assert Code.ensure_loaded?(UtilityElixir.LazySegmentTreeInt)
    assert Code.compile_file(path) == []
  end

  test "the standalone copy reuses modules already compiled by Mix" do
    path = Path.expand("../lib/import/dijkstra_import.exs", __DIR__)

    assert Code.ensure_loaded?(UtilityElixir.PriorityQueue)
    assert Code.ensure_loaded?(UtilityElixir.Dijkstra)
    assert Code.compile_file(path) == []
  end

  @spec read_source!(Path.t()) :: String.t()
  defp read_source!(path) do
    path |> File.read!() |> String.replace("\r\n", "\n")
  end

  @spec guarded_source(String.t(), module()) :: String.t()
  defp guarded_source(name, module) do
    body =
      "../lib/library/#{name}.ex"
      |> Path.expand(__DIR__)
      |> read_source!()
      |> String.split("\n")
      |> Enum.map_join("\n", fn
        "" -> ""
        line -> "  " <> line
      end)

    wrapper =
      "unless match?({:module, _}, Code.ensure_compiled(#{inspect(module)})) do\n" <>
        body <> "end\n"

    formatted = wrapper |> Code.format_string!() |> IO.iodata_to_binary()
    formatted <> "\n"
  end
end
