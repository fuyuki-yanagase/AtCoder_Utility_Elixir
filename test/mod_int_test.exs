defmodule UtilityElixir.ModIntTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.ModInt

  @spec init_example() :: {ModInt.t(), ModInt.t()}
  defp init_example do
    {ModInt.new(-2, 7), ModInt.new(3, 7)}
  end

  test "initialization example" do
    {a, b} = init_example()
    assert ModInt.val(a) == 5
    assert ModInt.val(ModInt.add(a, b)) == 1
    assert ModInt.val(ModInt.div(a, b)) == 4
  end
end
