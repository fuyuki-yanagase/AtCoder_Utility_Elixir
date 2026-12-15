defmodule UtilityElixir.PrimeFactorizeTest do
  use ExUnit.Case, async: true

  alias UtilityElixir.PrimeFactorize, as: PF

  @spec init_example() :: pos_integer()
  defp init_example do
    84
  end

  test "initialization example" do
    assert PF.prime_factorize(init_example()) == [2, 2, 3, 7]
  end

  test "agrees with trial division on small integers" do
    for n <- -2..1_000 do
      expected = trial_factors(n, 2)
      assert PF.prime_factorize(n) == expected
      assert PF.is_prime(n) == (expected == [n])
    end
  end

  test "recovers a proper divisor from a batch and retries a failed cycle" do
    assert PF.prime_factorize(41 * 43) == [41, 43]
    assert PF.prime_factorize(41 * 41) == [41, 41]
  end

  test "handles large primes, pseudoprimes, and composites in the i64 range" do
    prime = 2_305_843_009_213_693_951
    assert PF.is_prime(prime)
    assert PF.prime_factorize(prime) == [prime]

    pseudoprime = 341_550_071_728_321
    refute PF.is_prime(pseudoprime)
    assert PF.prime_factorize(pseudoprime) == [10_670_053, 32_010_157]

    assert PF.prime_factorize(1_000_000_007 * 1_000_000_009) ==
             [1_000_000_007, 1_000_000_009]

    assert PF.prime_factorize(9_223_372_036_854_775_807) ==
             [7, 7, 73, 127, 337, 92_737, 649_657]
  end

  test "rejects integers above the supported limit" do
    n = 9_223_372_036_854_775_808

    assert_raise ArgumentError, fn -> PF.is_prime(n) end
    assert_raise ArgumentError, fn -> PF.prime_factorize(n) end
  end

  @spec trial_factors(integer(), pos_integer()) :: [pos_integer()]
  defp trial_factors(n, _) when n <= 1, do: []
  defp trial_factors(n, divisor) when divisor * divisor > n, do: [n]

  defp trial_factors(n, divisor) when rem(n, divisor) == 0 do
    [divisor | trial_factors(div(n, divisor), divisor)]
  end

  defp trial_factors(n, divisor), do: trial_factors(n, divisor + 1)
end
