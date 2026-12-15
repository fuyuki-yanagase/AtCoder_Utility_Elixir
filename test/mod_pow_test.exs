defmodule UtilityElixir.ModPowTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.ModPow

  @spec init_example() :: pos_integer()
  defp init_example do
    1_000
  end

  test "initialization example" do
    assert ModPow.mod_pow(2, 10, init_example()) == 24
  end

  test "mod_pow agrees with integer exponentiation for small inputs" do
    for base <- -12..12, exponent <- 0..12, modulus <- 1..20 do
      expected = Integer.mod(Integer.pow(base, exponent), modulus)
      assert ModPow.mod_pow(base, exponent, modulus) == expected
    end
  end

  test "mod_pow handles large exponents" do
    assert ModPow.mod_pow(2, 1_000_000_000_000_000_000, 7) == 2
  end

  test "mod_inv handles signed values and composite moduli" do
    assert ModPow.mod_inv(3, 11) == 4
    assert ModPow.mod_inv(-3, 11) == 7
    assert ModPow.mod_inv(3, 8) == 3
    assert ModPow.mod_inv(2, 8) == nil
    assert ModPow.mod_inv(0, 7) == nil
    assert ModPow.mod_inv(3, 1) == nil
  end

  test "mod_div applies the inverse when it exists" do
    assert ModPow.mod_div(5, 3, 8) == 7
    assert ModPow.mod_div(-5, 3, 8) == 1
    assert ModPow.mod_div(5, -3, 8) == 1
    assert ModPow.mod_div(0, 3, 8) == 0
    assert ModPow.mod_div(5, 2, 8) == nil
    assert ModPow.mod_div(5, 3, 1) == nil
  end

  test "rejects nonpositive moduli and negative exponents" do
    for modulus <- [0, -1] do
      assert_raise FunctionClauseError, fn -> ModPow.mod_pow(2, 3, modulus) end
      assert_raise FunctionClauseError, fn -> ModPow.mod_inv(2, modulus) end
      assert_raise FunctionClauseError, fn -> ModPow.mod_div(2, 3, modulus) end
    end

    assert_raise FunctionClauseError, fn -> ModPow.mod_pow(2, -1, 7) end
  end
end
