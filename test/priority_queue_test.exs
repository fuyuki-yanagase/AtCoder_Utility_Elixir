defmodule UtilityElixir.PriorityQueueTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.PriorityQueue

  @spec init_example() :: PriorityQueue.t(term())
  defp init_example do
    PriorityQueue.new_min()
  end

  test "initialization example" do
    queue = init_example() |> PriorityQueue.push(8) |> PriorityQueue.push(3)
    assert PriorityQueue.peek(queue) == {:ok, 3}
  end

  test "handles an empty queue and distinguishes nil from an empty result" do
    empty = PriorityQueue.new_min()
    assert PriorityQueue.empty?(empty)
    assert PriorityQueue.len(empty) == 0
    assert PriorityQueue.peek(empty) == :empty
    assert PriorityQueue.pop(empty) == :empty

    queue = PriorityQueue.push(empty, nil)
    assert PriorityQueue.empty?(empty)
    assert PriorityQueue.len(queue) == 1
    assert PriorityQueue.peek(queue) == {:ok, nil}
    assert {nil, rest} = PriorityQueue.pop(queue)
    assert PriorityQueue.empty?(rest)
  end

  test "preserves duplicates in both orders and defaults to maximum priority" do
    values = [3, -1, 3, 0, 5]

    cases = [
      {PriorityQueue.new_min(), [-1, 0, 3, 3, 5]},
      {PriorityQueue.new_max(), [5, 3, 3, 0, -1]},
      {PriorityQueue.new(), [5, 3, 3, 0, -1]}
    ]

    for {initial, expected} <- cases do
      queue = Enum.reduce(values, initial, &PriorityQueue.push(&2, &1))
      assert PriorityQueue.len(queue) == length(values)
      assert PriorityQueue.peek(queue) == {:ok, hd(expected)}
      assert drain(queue) == expected
    end
  end

  test "uses custom priority when pushes and pops are interleaved" do
    queue =
      PriorityQueue.new(fn {_, left}, {_, right} -> left < right end)
      |> PriorityQueue.push({:a, 5})
      |> PriorityQueue.push({:z, 1})

    assert PriorityQueue.peek(queue) == {:ok, {:z, 1}}
    assert {{:z, 1}, rest} = PriorityQueue.pop(queue)
    assert PriorityQueue.len(rest) == 1

    updated = PriorityQueue.push(rest, {:m, 0})
    assert drain(updated) == [{:m, 0}, {:a, 5}]
    assert PriorityQueue.peek(queue) == {:ok, {:z, 1}}
  end

  @spec drain(PriorityQueue.t(value)) :: [value] when value: var
  defp drain(queue) do
    queue
    |> Stream.unfold(fn queue ->
      case PriorityQueue.pop(queue) do
        :empty -> nil
        result -> result
      end
    end)
    |> Enum.to_list()
  end
end
