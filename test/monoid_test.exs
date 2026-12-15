defmodule UtilityElixir.MonoidTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.Monoid

  @spec init_example() :: Monoid.t(integer())
  defp init_example do
    Monoid.new(0, &Kernel.+/2)
  end

  test "initialization example" do
    sum = init_example()
    assert sum.combine.(sum.identity, 4) == 4
    assert sum.combine.(4, sum.identity) == 4
  end
end
