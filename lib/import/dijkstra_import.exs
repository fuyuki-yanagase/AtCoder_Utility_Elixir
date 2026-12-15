unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.PriorityQueue)) do
  defmodule UtilityElixir.PriorityQueue do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/priority_queue.ex

    @moduledoc """
    比較関数で優先順位を指定できる不変の優先度付きキュー。

    - `new/0` と `new_max/0` は大きい値を、`new_min/0` は小さい値を優先する。
    - `new(compare)` は `compare.(a, b)` が `true` のとき `a` を優先する。
    - `push/2` と `pop/1` の戻り値から更新後のキューを受け取る。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.PriorityQueue, as: PQ
    iex> queue = PQ.new_min() |> PQ.push(8) |> PQ.push(3)
    iex> PQ.peek(queue)
    {:ok, 3}
    iex> {3, queue} = PQ.pop(queue)
    iex> PQ.len(queue)
    1
    iex> jobs = PQ.new(fn {a, _}, {b, _} -> a < b end)
    iex> PQ.peek(PQ.push(jobs, {2, :task}))
    {:ok, {2, :task}}
    ~~~
    """

    @enforce_keys [:compare]
    defstruct [:compare, root: nil, size: 0]

    @typep heap(value) :: nil | {pos_integer(), value, heap(value), heap(value)}
    @type compare(value) :: (value, value -> boolean())

    @opaque t(value) :: %__MODULE__{
              compare: compare(value),
              root: heap(value),
              size: non_neg_integer()
            }

    @doc """
    大きい値を優先する空のキューを作る。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.PriorityQueue, as: PQ
    iex> queue = PQ.new() |> PQ.push(8) |> PQ.push(3)
    iex> PQ.peek(queue)
    {:ok, 8}
    ~~~
    """
    @spec new() :: t(term())
    def new, do: new_max()

    @doc """
    compare.(a,b) == true ならaを優先

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.PriorityQueue, as: PQ
    iex> queue = PQ.new(fn {a, _}, {b, _} -> a < b end)
    iex> queue = queue |> PQ.push({2, :second}) |> PQ.push({1, :first})
    iex> PQ.peek(queue)
    {:ok, {1, :first}}
    ~~~
    """
    @spec new(compare(value)) :: t(value) when value: var
    def new(compare) when is_function(compare, 2), do: %__MODULE__{compare: compare}

    @spec new_max() :: t(term())
    def new_max, do: new(&Kernel.>/2)

    @spec new_min() :: t(term())
    def new_min, do: new(&Kernel.</2)

    @spec len(t(term())) :: non_neg_integer()
    def len(%__MODULE__{size: size}), do: size

    @spec empty?(t(term())) :: boolean()
    def empty?(queue), do: len(queue) == 0

    @spec peek(t(value)) :: {:ok, value} | :empty when value: var
    def peek(%__MODULE__{root: nil}), do: :empty
    def peek(%__MODULE__{root: {_, value, _, _}}), do: {:ok, value}

    @spec push(t(value), value) :: t(value) when value: var
    def push(%__MODULE__{} = queue, value) do
      root = merge(queue.root, {1, value, nil, nil}, queue.compare)
      %{queue | root: root, size: queue.size + 1}
    end

    @spec pop(t(value)) :: {value, t(value)} | :empty when value: var
    def pop(%__MODULE__{root: nil}), do: :empty

    def pop(%__MODULE__{root: {_, value, left, right}} = queue) do
      root = merge(left, right, queue.compare)
      {value, %{queue | root: root, size: queue.size - 1}}
    end

    # --------------------- Internal Method ---------------------

    # 優先度の高い根を残し、その右部分木に一方を併合
    @spec merge(heap(value), heap(value), compare(value)) :: heap(value) when value: var
    defp merge(nil, right, _compare), do: right
    defp merge(left, nil, _compare), do: left

    defp merge({_, a, a_left, a_right} = first, {_, b, b_left, b_right} = second, compare) do
      if compare.(a, b) do
        make_node(a, a_left, merge(a_right, second, compare))
      else
        make_node(b, b_left, merge(first, b_right, compare))
      end
    end

    # ランクは最寄りの空の子までの距離。左のランクが右以上になるように並べる。
    @spec make_node(value, heap(value), heap(value)) :: heap(value) when value: var
    defp make_node(value, left, right) do
      left_rank = rank(left)
      right_rank = rank(right)

      if left_rank >= right_rank do
        {right_rank + 1, value, left, right}
      else
        {left_rank + 1, value, right, left}
      end
    end

    @spec rank(heap(term())) :: non_neg_integer()
    defp rank(nil), do: 0
    defp rank({rank, _, _, _}), do: rank
  end
end

unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.Dijkstra)) do
  defmodule UtilityElixir.Dijkstra do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/dijkstra.ex

    @moduledoc """
    非負の辺重みを持つグラフで、始点から各頂点への最短距離を求める。

    - グラフは頂点番号順の隣接リストで、各辺を `{行き先, 重み}` として渡す。
    - 頂点番号は 0 始まりで、到達できない頂点の距離は `:infinity`。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.Dijkstra
    iex> graph = [[{1, 4}, {2, 9}], [{2, 2}], [], []]
    iex> Dijkstra.dijkstra(graph, 0)
    [0, 4, 6, :infinity]
    ~~~
    """

    alias UtilityElixir.PriorityQueue, as: PQ

    @type vertex() :: non_neg_integer()
    @type cost() :: non_neg_integer()
    @type distance() :: cost() | :infinity
    @type graph() :: [[{vertex(), cost()}]]

    @typep distances() :: :array.array(distance())
    @typep queue() :: PQ.t({cost(), vertex()})
    @typep state() :: {distances(), queue()}

    @doc """
    頂点番号は0-indexed, 到達不能なら :infinity

    ## 使用例

    ~~~elixir
    iex> graph = [[{1, 4}, {2, 9}], [{2, 2}], [], []]
    iex> UtilityElixir.Dijkstra.dijkstra(graph, 0)
    [0, 4, 6, :infinity]
    ~~~
    """
    @spec dijkstra(graph(), vertex()) :: [distance()]
    def dijkstra(graph, start) do
      graph = List.to_tuple(graph)
      distances = :array.new(tuple_size(graph), default: :infinity, fixed: true)
      distances = :array.set(start, 0, distances)
      queue = PQ.new_min() |> PQ.push({0, start})

      graph |> search(distances, queue) |> :array.to_list()
    end

    # --------------------- Internal Method ---------------------

    @spec search(tuple(), distances(), queue()) :: distances()
    defp search(graph, distances, queue) do
      case PQ.pop(queue) do
        :empty ->
          distances

        {{distance, vertex}, queue} ->
          # 短い経路が見つかったので古い候補を飛ばす
          {distances, queue} =
            if distance == :array.get(vertex, distances) do
              Enum.reduce(elem(graph, vertex), {distances, queue}, fn {to, cost}, state ->
                relax(state, to, distance + cost)
              end)
            else
              {distances, queue}
            end

          search(graph, distances, queue)
      end
    end

    # 緩和1回分
    @spec relax(state(), vertex(), cost()) :: state()
    defp relax({distances, queue} = state, to, candidate) do
      current = :array.get(to, distances)

      if current == :infinity or candidate < current do
        {:array.set(to, candidate, distances), PQ.push(queue, {candidate, to})}
      else
        state
      end
    end
  end
end
