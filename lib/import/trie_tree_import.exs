unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.ByteTrie)) do
  defmodule UtilityElixir.ByteTrie do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/trie_tree.ex

    @moduledoc """
    バイト列の完全一致と前方一致を数える不変の Trie 木。

    - `new/0` は空の木を作る。
    - `insert/2` と `remove/2` は新しい木を返し、同じ語を複数回登録した場合は件数を保持する。
    - `max_lcp_with_other/2` は登録済みの語と他の登録語との最長共通接頭辞をバイト数で返す。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.ByteTrie, as: Trie
    iex> trie = Trie.new() |> Trie.insert("abc") |> Trie.insert("abd") |> Trie.insert("abc")
    iex> Trie.count_word(trie, "abc")
    2
    iex> Trie.count_prefix(trie, "ab")
    3
    iex> {true, trie} = Trie.remove(trie, "abc")
    iex> Trie.contains?(trie, "abc")
    true
    iex> Trie.max_lcp_with_other(trie, "abc")
    2
    ~~~
    """

    @empty_node {0, 0, %{}}
    defstruct root: @empty_node

    # ノード -> {このノードを通る個数, ここで終わる個数, 子ノードのマップ}
    @typep trie_node() ::
             {non_neg_integer(), non_neg_integer(), %{optional(byte()) => trie_node()}}
    @opaque t() :: %__MODULE__{root: trie_node()}

    @doc """
    空の Trie 木を作る。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.ByteTrie, as: Trie
    iex> trie = Trie.new() |> Trie.insert("abc")
    iex> Trie.count_prefix(trie, "ab")
    1
    ~~~
    """
    @spec new() :: t()
    def new, do: %__MODULE__{}

    @spec insert(t(), binary()) :: t()
    def insert(%__MODULE__{root: root} = trie, word) do
      %{trie | root: insert_node(root, word)}
    end

    @spec remove(t(), binary()) :: {boolean(), t()}
    def remove(%__MODULE__{root: root} = trie, word) do
      case remove_node(root, word) do
        {:ok, updated} -> {true, %{trie | root: updated}}
        :error -> {false, trie}
      end
    end

    @spec count_word(t(), binary()) :: non_neg_integer()
    def count_word(%__MODULE__{root: root}, word) do
      case find_node(root, word) do
        {:ok, {_, count, _}} -> count
        :error -> 0
      end
    end

    @spec count_prefix(t(), binary()) :: non_neg_integer()
    def count_prefix(%__MODULE__{root: root}, prefix) do
      case find_node(root, prefix) do
        {:ok, {count, _, _}} -> count
        :error -> 0
      end
    end

    @spec contains?(t(), binary()) :: boolean()
    def contains?(trie, word), do: count_word(trie, word) > 0

    @spec starts_with?(t(), binary()) :: boolean()
    def starts_with?(trie, prefix), do: count_prefix(trie, prefix) > 0

    @spec len(t()) :: non_neg_integer()
    def len(%__MODULE__{root: {count, _, _}}), do: count

    @spec empty?(t()) :: boolean()
    def empty?(trie), do: len(trie) == 0

    @doc "登録済みのwordと他の登録語との最長共通接頭辞のバイト数"
    @spec max_lcp_with_other(t(), binary()) :: non_neg_integer()
    def max_lcp_with_other(%__MODULE__{root: root}, word) do
      shared_prefix(root, word, 0)
    end

    # --------------------- Internal Method ---------------------

    # doc "1件追加"
    @spec insert_node(trie_node(), binary()) :: trie_node()
    defp insert_node({pass, ends, children}, <<>>), do: {pass + 1, ends + 1, children}

    defp insert_node({pass, ends, children}, <<byte, rest::binary>>) do
      child = Map.get(children, byte, @empty_node)
      updated = insert_node(child, rest)
      {pass + 1, ends, Map.put(children, byte, updated)}
    end

    # 再帰的に1件削除
    @spec remove_node(trie_node(), binary()) :: {:ok, trie_node()} | :error
    defp remove_node({pass, ends, children}, <<>>) when ends > 0 do
      {:ok, {pass - 1, ends - 1, children}}
    end

    defp remove_node(_, <<>>), do: :error

    defp remove_node({pass, ends, children}, <<byte, rest::binary>>) do
      with {:ok, child} <- Map.fetch(children, byte),
           {:ok, {remaining, _, _} = updated} <- remove_node(child, rest) do
        children =
          if remaining == 0 do
            Map.delete(children, byte)
          else
            Map.put(children, byte, updated)
          end

        {:ok, {pass - 1, ends, children}}
      end
    end

    # 再帰的に検索
    @spec find_node(trie_node(), binary()) :: {:ok, trie_node()} | :error
    defp find_node(node, <<>>), do: {:ok, node}

    defp find_node({_, _, children}, <<byte, rest::binary>>) do
      case Map.fetch(children, byte) do
        {:ok, child} -> find_node(child, rest)
        :error -> :error
      end
    end

    @spec shared_prefix(trie_node(), binary(), non_neg_integer()) :: non_neg_integer()
    defp shared_prefix(_, <<>>, depth), do: depth

    defp shared_prefix({_, _, children}, <<byte, rest::binary>>, depth) do
      case Map.get(children, byte) do
        {count, _, _} = child when count >= 2 -> shared_prefix(child, rest, depth + 1)
        _ -> depth
      end
    end
  end
end
