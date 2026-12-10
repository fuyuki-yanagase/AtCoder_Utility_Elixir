unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.GcdLcm)) do
  defmodule UtilityElixir.GcdLcm do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/gcd_lcm.ex

    @moduledoc "最大公約数と最小公倍数"

    @spec gcd(integer(), integer()) :: non_neg_integer()
    def gcd(a, b) when is_integer(a) and is_integer(b) do
      if a <= 0 or b <= 0 do
        0
      else
        euclid(a, b)
      end
    end

    @spec lcm(integer(), integer()) :: non_neg_integer()
    def lcm(a, b) do
      case gcd(a, b) do
        0 -> 0
        divisor -> div(a, divisor) * b
      end
    end

    @spec euclid(pos_integer(), non_neg_integer()) :: pos_integer()
    defp euclid(a, 0), do: a
    defp euclid(a, b), do: euclid(b, rem(a, b))
  end
end
