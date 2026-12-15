defmodule UtilityElixir.GcdLcmTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.GcdLcm

  @spec init_example() :: {integer(), integer()}
  defp init_example do
    {12, 18}
  end

  test "initialization example" do
    {a, b} = init_example()
    assert GcdLcm.gcd(a, b) == 6
    assert GcdLcm.lcm(a, b) == 36
  end
end
