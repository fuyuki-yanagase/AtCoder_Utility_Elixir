defmodule UtilityElixir.Dijkstra do
  # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/dijkstra.ex

  @moduledoc "重みが0以上のグラフの最短距離を求める"

  alias UtilityElixir.PriorityQueue, as: PQ

  @type vertex() :: non_neg_integer()
  @type cost() :: non_neg_integer()
  @type distance() :: cost() | :infinity
  @type graph() :: [[{vertex(), cost()}]]

  @typep distances() :: :array.array(distance())
  @typep queue() :: PQ.t({cost(), vertex()})
  @typep state() :: {distances(), queue()}

  @doc "頂点番号は0-indexed, 到達不能なら :infinity"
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
