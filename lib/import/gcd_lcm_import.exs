unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.GcdLcm)) do
  defmodule UtilityElixir.GcdLcm do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/gcd_lcm.ex

    @moduledoc """
    2整数の最大公約数と最小公倍数を求める。

    - 正の整数同士を渡して `gcd/2` または `lcm/2` を呼ぶ。
    - どちらか一方が `0` 以下なら両関数とも `0` を返す。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.GcdLcm
    iex> GcdLcm.gcd(12, 18)
    6
    iex> GcdLcm.lcm(12, 18)
    36
    iex> GcdLcm.gcd(0, 18)
    0
    ~~~
    """

    @doc """
    正の2整数の最大公約数を返す。どちらかが `0` 以下なら `0` を返す。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.GcdLcm.gcd(12, 18)
    6
    ~~~
    """
    @spec gcd(integer(), integer()) :: non_neg_integer()
    def gcd(a, b) when is_integer(a) and is_integer(b) do
      if a <= 0 or b <= 0 do
        0
      else
        euclid(a, b)
      end
    end

    @doc """
    正の2整数の最小公倍数を返す。どちらかが `0` 以下なら `0` を返す。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.GcdLcm.lcm(12, 18)
    36
    ~~~
    """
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
