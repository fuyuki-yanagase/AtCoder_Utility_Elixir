defmodule UtilityElixir.ByteTrieTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.ByteTrie, as: Trie

  @spec init_example() :: Trie.t()
  defp init_example do
    Trie.new()
  end

  test "initialization example" do
    trie = init_example() |> Trie.insert("abc") |> Trie.insert("abd")
    assert Trie.count_prefix(trie, "ab") == 2
  end

  test "counts duplicates and distinguishes exact words from prefixes" do
    trie = Trie.new() |> Trie.insert("app") |> Trie.insert("apple") |> Trie.insert("app")

    assert Trie.len(trie) == 3
    assert Trie.count_word(trie, "app") == 2
    assert Trie.count_prefix(trie, "app") == 3
    assert Trie.contains?(trie, "app")
    assert Trie.starts_with?(trie, "ap")
    refute Trie.contains?(trie, "ap")
    refute Trie.starts_with?(trie, "bat")
  end

  test "removes one copy at a time and retains shared prefixes" do
    original = Trie.new() |> Trie.insert("app") |> Trie.insert("apple") |> Trie.insert("app")

    assert Trie.remove(original, "ap") == {false, original}
    assert {true, trie} = Trie.remove(original, "app")
    assert Trie.count_word(trie, "app") == 1
    assert {true, trie} = Trie.remove(trie, "app")
    assert Trie.count_word(trie, "app") == 0
    assert Trie.count_prefix(trie, "app") == 1
    assert Trie.len(trie) == 1

    assert {true, trie} = Trie.remove(trie, "apple")
    assert Trie.empty?(trie)
    refute Trie.starts_with?(trie, "app")
    assert Trie.count_word(original, "app") == 2
  end

  test "handles the empty word and the empty prefix" do
    empty = Trie.new()
    refute Trie.starts_with?(empty, "")
    assert Trie.remove(empty, "") == {false, empty}

    trie = empty |> Trie.insert("") |> Trie.insert("x")
    assert Trie.count_word(trie, "") == 1
    assert Trie.count_prefix(trie, "") == 2

    assert {true, trie} = Trie.remove(trie, "")
    refute Trie.contains?(trie, "")
    assert Trie.count_prefix(trie, "") == 1
    assert Trie.contains?(trie, "x")
  end

  test "measures common prefixes in bytes and counts duplicate words as other entries" do
    single = Trie.new() |> Trie.insert("猫")
    assert Trie.max_lcp_with_other(single, "猫") == 0

    trie = Trie.insert(single, "猫舌")
    assert Trie.max_lcp_with_other(trie, "猫舌") == byte_size("猫")

    bytes = <<255, 0>>
    trie = Trie.new() |> Trie.insert(bytes) |> Trie.insert(bytes)
    assert Trie.count_prefix(trie, <<255>>) == 2
    assert Trie.max_lcp_with_other(trie, bytes) == byte_size(bytes)
  end
end
