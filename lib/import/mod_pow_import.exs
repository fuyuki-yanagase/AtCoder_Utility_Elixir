unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.ModPow)) do
  defmodule UtilityElixir.ModPow do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/mod_pow.ex

    @moduledoc """
    整数のまま使える剰余演算。

    - 各関数に法を渡す。
    - `mod_inv/2` と `mod_div/3` は逆元を求められない場合に `nil` を返す。
    - `mod_div_prime/3` には素数の法を渡す。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.ModPow
    iex> ModPow.mod_normalize(-3, 7)
    4
    iex> ModPow.mod_mul(-2, 3, 7)
    1
    iex> ModPow.mod_pow(2, 10, 1_000)
    24
    iex> ModPow.mod_inv(3, 8)
    3
    iex> ModPow.mod_div(5, 3, 8)
    7
    iex> ModPow.mod_div(5, 2, 8)
    nil
    iex> ModPow.mod_div_prime(10, 2, 11)
    5
    ~~~
    """

    @doc """
    累乗の剰余を返す。指数は `0` 以上、法は正の整数。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.ModPow.mod_pow(2, 10, 1_000)
    24
    ~~~
    """
    @spec mod_pow(integer(), non_neg_integer(), pos_integer()) :: non_neg_integer()
    def mod_pow(base, exponent, modulus)
        when is_integer(base) and is_integer(exponent) and exponent >= 0 and
               is_integer(modulus) and modulus > 0 do
      base = Integer.mod(base, modulus)
      result = rem(1, modulus)
      pow_loop(base, exponent, modulus, result)
    end

    @doc """
    逆元を返す。逆元が求められなければ `nil`。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.ModPow.mod_inv(3, 8)
    3
    iex> UtilityElixir.ModPow.mod_inv(2, 8)
    nil
    ~~~
    """
    @spec mod_inv(integer(), pos_integer()) :: non_neg_integer() | nil
    def mod_inv(value, 1) when is_integer(value), do: nil

    def mod_inv(value, modulus)
        when is_integer(value) and is_integer(modulus) and modulus > 1 do
      case Integer.extended_gcd(value, modulus) do
        {1, inverse, _} -> Integer.mod(inverse, modulus)
        _ -> nil
      end
    end

    @doc """
    分母の逆元を掛けた剰余を返す。逆元が求められなければ `nil`。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.ModPow.mod_div(5, 3, 8)
    7
    ~~~
    """
    @spec mod_div(integer(), integer(), pos_integer()) :: non_neg_integer() | nil
    def mod_div(numerator, denominator, modulus)
        when is_integer(numerator) and is_integer(denominator) and
               is_integer(modulus) and modulus > 0 do
      case mod_inv(denominator, modulus) do
        nil -> nil
        inverse -> Integer.mod(numerator * inverse, modulus)
      end
    end

    @spec pow_loop(non_neg_integer(), non_neg_integer(), pos_integer(), non_neg_integer()) ::
            non_neg_integer()
    defp pow_loop(_base, 0, _modulus, result), do: result

    defp pow_loop(base, exponent, modulus, result) do
      # 指数の最下位ビットが 1 なら、現在の底を結果に掛ける。
      result =
        if rem(exponent, 2) == 1 do
          rem(result * base, modulus)
        else
          result
        end

      pow_loop(rem(base * base, modulus), div(exponent, 2), modulus, result)
    end

    @spec mod_normalize(integer(), pos_integer()) :: non_neg_integer()
    def mod_normalize(value, modulus)
        when is_integer(value) and is_integer(modulus) and 0 < modulus do
      Integer.mod(value, modulus)
    end

    @spec mod_mul(integer(), integer(), pos_integer()) :: non_neg_integer()
    def mod_mul(left, right, modulus)
        when is_integer(left) and is_integer(right) and is_integer(modulus) and 0 < modulus do
      mod_normalize(left * right, modulus)
    end

    @doc "素数の法で割り算。分母が法で割り切れる場合はnil"
    @spec mod_div_prime(integer(), integer(), pos_integer()) :: non_neg_integer() | nil
    def mod_div_prime(numerator, denominator, modulus)
        when is_integer(numerator) and is_integer(denominator) and is_integer(modulus) and
               1 < modulus do
      if rem(denominator, modulus) == 0 do
        nil
      else
        inverse = mod_pow(denominator, modulus - 2, modulus)
        mod_mul(numerator, inverse, modulus)
      end
    end
  end
end
