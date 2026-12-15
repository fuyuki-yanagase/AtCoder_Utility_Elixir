defmodule UtilityElixir.EratosTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.Eratos

  @spec init_example() :: pos_integer()
  defp init_example do
    11
  end

  test "initialization example" do
    assert Eratos.eratos(init_example()) == [2, 3, 5, 7, 11]
  end

  test "handles limits around the first primes" do
    for n <- [-10, 0, 1] do
      assert Eratos.eratos(n) == []
    end

    assert Eratos.eratos(2) == [2]
    assert Eratos.eratos(3) == [2, 3]
    assert Eratos.eratos(4) == [2, 3]
    assert Eratos.eratos(5) == [2, 3, 5]
    assert Eratos.eratos(6) == [2, 3, 5]
    assert Eratos.eratos(7) == [2, 3, 5, 7]
  end

  test "returns primes in order and excludes prime squares at the limit" do
    assert Eratos.eratos(30) == [2, 3, 5, 7, 11, 13, 17, 19, 23, 29]
    assert Eratos.eratos(49) == Eratos.eratos(48)
    assert Eratos.eratos(121) == Eratos.eratos(120)
  end

  test "keeps the correct primes across a segment boundary" do
    near_boundary = Enum.filter(Eratos.eratos(262_200), &(&1 >= 262_130))

    assert near_boundary == [262_133, 262_139, 262_147, 262_151, 262_153, 262_187, 262_193]
    refute 262_151 in Eratos.eratos(262_150)
    assert List.last(Eratos.eratos(262_151)) == 262_151
  end

  test "matches the known prime count below one million" do
    primes = Eratos.eratos(1_000_000)

    assert length(primes) == 78_498
    assert List.last(primes) == 999_983
  end
end
