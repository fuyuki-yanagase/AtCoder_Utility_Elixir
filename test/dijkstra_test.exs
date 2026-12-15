defmodule UtilityElixir.DijkstraTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.Dijkstra

  @spec init_example() :: Dijkstra.graph()
  defp init_example do
    [[{1, 4}, {2, 9}], [{2, 2}], [], []]
  end

  test "initialization example" do
    assert Dijkstra.dijkstra(init_example(), 0) == [0, 4, 6, :infinity]
  end

  test "uses improved distances and marks unreachable vertices" do
    graph = [[{1, 4}, {2, 1}], [{3, 5}], [{1, 2}], [], []]

    assert Dijkstra.dijkstra(graph, 0) == [0, 3, 1, 8, :infinity]
    assert Dijkstra.dijkstra(graph, 2) == [:infinity, 2, 0, 7, :infinity]
  end

  test "handles parallel edges and zero-cost cycles" do
    graph = [[{1, 5}, {1, 0}, {2, 10}], [{0, 0}, {2, 4}], []]

    assert Dijkstra.dijkstra(graph, 0) == [0, 0, 4]
  end

  test "keeps distances larger than a fixed-width integer" do
    cost = Integer.pow(10, 40)
    graph = [[{1, cost}], [{2, cost}], []]

    assert Dijkstra.dijkstra(graph, 0) == [0, cost, 2 * cost]
  end
end
