unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.ModPow)) do
  defmodule UtilityElixir.ModPow do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/mod_pow.ex

    @spec mod_pow(integer(), non_neg_integer(), pos_integer()) :: non_neg_integer()
    def mod_pow(base, exponent, modulus)
        when is_integer(base) and is_integer(exponent) and exponent >= 0 and
               is_integer(modulus) and modulus > 0 do
      base = Integer.mod(base, modulus)
      result = rem(1, modulus)
      pow_loop(base, exponent, modulus, result)
    end

    @spec mod_inv(integer(), pos_integer()) :: non_neg_integer() | nil
    def mod_inv(value, 1) when is_integer(value), do: nil

    def mod_inv(value, modulus)
        when is_integer(value) and is_integer(modulus) and modulus > 1 do
      case Integer.extended_gcd(value, modulus) do
        {1, inverse, _} -> Integer.mod(inverse, modulus)
        _ -> nil
      end
    end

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
  end
end
