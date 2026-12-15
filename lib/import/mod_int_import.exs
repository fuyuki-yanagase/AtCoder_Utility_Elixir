unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.ModInt)) do
  defmodule UtilityElixir.ModInt do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/mod_int.ex

    @moduledoc """
    法と値をまとめて持つ剰余演算用の整数。

    - `new(value, modulus)` の法は `2` 以上。
    - 二項演算には同じ法の値を渡し、整数の結果は `val/1` で取り出す。
    - 逆元の有無を調べるには `checked_inv/1` を使う。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.ModInt
    iex> a = ModInt.new(-2, 7)
    iex> b = ModInt.new(3, 7)
    iex> ModInt.val(a)
    5
    iex> ModInt.val(ModInt.add(a, b))
    1
    iex> ModInt.val(ModInt.mul(a, b))
    1
    iex> ModInt.val(ModInt.pow(b, 2))
    2
    iex> ModInt.val(ModInt.div(a, b))
    4
    iex> ModInt.checked_inv(ModInt.new(2, 8))
    nil
    ~~~
    """

    import Kernel, except: [div: 2]

    @enforce_keys [:value, :modulus]
    defstruct [:value, :modulus]

    @opaque t() :: %__MODULE__{
              value: non_neg_integer(),
              modulus: pos_integer()
            }

    @doc """
    整数を正規化して、指定した法で計算する値を作る。法は `2` 以上。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.ModInt.new(-2, 7) |> UtilityElixir.ModInt.val()
    5
    ~~~
    """
    @spec new(integer(), pos_integer()) :: t()
    def new(value, modulus) when is_integer(value) and is_integer(modulus) and modulus >= 2 do
      %__MODULE__{value: Integer.mod(value, modulus), modulus: modulus}
    end

    @spec val(t()) :: non_neg_integer()
    def val(%__MODULE__{value: value}), do: value

    @spec modulus(t()) :: pos_integer()
    def modulus(%__MODULE__{modulus: modulus}), do: modulus

    @spec add(t(), t()) :: t()
    def add(left, right) do
      {a, b, modulus} = operands(left, right)
      new(a + b, modulus)
    end

    @spec sub(t(), t()) :: t()
    def sub(left, right) do
      {a, b, modulus} = operands(left, right)
      new(a - b, modulus)
    end

    @spec mul(t(), t()) :: t()
    def mul(left, right) do
      {a, b, modulus} = operands(left, right)
      new(a * b, modulus)
    end

    @spec neg(t()) :: t()
    def neg(%__MODULE__{value: value, modulus: modulus}), do: new(-value, modulus)

    @spec div(t(), t()) :: t()
    def div(left, right) do
      {a, _, modulus} = operands(left, right)
      new(a * val(inv(right)), modulus)
    end

    @spec pow(t(), non_neg_integer()) :: t()
    def pow(%__MODULE__{value: value, modulus: modulus} = number, exponent)
        when is_integer(exponent) and exponent >= 0 do
      %{number | value: pow_mod(value, exponent, modulus, 1)}
    end

    @spec checked_inv(t()) :: t() | nil
    def checked_inv(%__MODULE__{value: value, modulus: modulus}) do
      case Integer.extended_gcd(value, modulus) do
        {1, inverse, _} -> new(inverse, modulus)
        _ -> nil
      end
    end

    @spec inv(t()) :: t()
    def inv(number) do
      case checked_inv(number) do
        nil -> raise ArgumentError, "逆元が存在しないよーʕ•ᴥ•ʔ"
        inverse -> inverse
      end
    end

    # --------------------- Internal Method ---------------------
    @spec operands(t(), t()) :: {non_neg_integer(), non_neg_integer(), pos_integer()}
    defp operands(%__MODULE__{value: left, modulus: modulus}, %__MODULE__{
           value: right,
           modulus: modulus
         }) do
      {left, right, modulus}
    end

    defp operands(%__MODULE__{}, %__MODULE__{}) do
      raise ArgumentError, "法が一致していないよーʕ•ᴥ•ʔ"
    end

    @spec pow_mod(non_neg_integer(), non_neg_integer(), pos_integer(), non_neg_integer()) ::
            non_neg_integer()
    defp pow_mod(_, 0, _, result), do: result

    defp pow_mod(base, exponent, modulus, result) do
      result = if rem(exponent, 2) == 1, do: rem(result * base, modulus), else: result
      base = rem(base * base, modulus)
      pow_mod(base, Kernel.div(exponent, 2), modulus, result)
    end
  end
end
