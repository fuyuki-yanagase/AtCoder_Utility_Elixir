defmodule UtilityElixir.PermutationCombination do
  # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/permutation_combination.ex

  @moduledoc """
  指定した法で組み合わせ `nCr` と順列 `nPr` を計算する。

  - `new(max_n, modulus)` は `max_n` までの階乗と逆階乗を前計算する。
  - 素数の法で `max_n < modulus` なら構築できる。
  - 前計算を使わない場合は `ncr_direct/3` と `npr_direct/3` を使う。
  - 直接版の組み合わせで分母の逆元がなければ `nil` を返す。

  ## 使用例

  ~~~elixir
  iex> alias UtilityElixir.PermutationCombination, as: PC
  iex> table = PC.new(10, 998_244_353)
  iex> PC.ncr(table, 5, 2)
  10
  iex> PC.npr(table, 5, 2)
  20
  iex> PC.ncr_direct(5, 2, 998_244_353)
  10
  iex> PC.npr_direct(5, 2, 998_244_353)
  20
  ~~~
  """

  alias UtilityElixir.ModPow

  @enforce_keys [:modulus, :fact, :inv_fact]
  defstruct [:modulus, :fact, :inv_fact]

  @opaque t() :: %__MODULE__{
            modulus: pos_integer(),
            fact: tuple(),
            inv_fact: tuple()
          }

  @doc """
  指定した法で `max_n` までの階乗と逆階乗を前計算する。

  ## 使用例

  ~~~elixir
  iex> alias UtilityElixir.PermutationCombination, as: PC
  iex> table = PC.new(10, 998_244_353)
  iex> PC.ncr(table, 5, 2)
  10
  ~~~
  """
  @spec new(non_neg_integer(), pos_integer()) :: t()
  def new(max_n, modulus)
      when is_integer(max_n) and max_n >= 0 and is_integer(modulus) and modulus > 1 and
             max_n < modulus do
    factorials = Enum.scan(1..max_n//1, 1, fn i, acc -> rem(acc * i, modulus) end)
    fact = List.to_tuple([1 | factorials])

    last_inv =
      ModPow.mod_inv(elem(fact, max_n), modulus) || raise ArgumentError, "max_n!の逆元が存在しないよーʕ•ᴥ•ʔ"

    # 1 / (i - 1)! = i / i! を使って逆階乗を大きい方から求める
    inv_fact =
      Enum.reduce(max_n..1//-1, [last_inv], fn i, [current | _] = acc ->
        [rem(current * i, modulus) | acc]
      end)
      |> List.to_tuple()

    %__MODULE__{modulus: modulus, fact: fact, inv_fact: inv_fact}
  end

  @spec ncr(t(), non_neg_integer(), integer()) :: non_neg_integer()
  def ncr(%__MODULE__{modulus: modulus, fact: fact, inv_fact: inv_fact}, n, r)
      when is_integer(n) and n >= 0 and is_integer(r) do
    cond do
      n >= tuple_size(fact) ->
        raise ArgumentError, "nが前計算の範囲を超えてるよーʕ•ᴥ•ʔ"

      r < 0 or n < r ->
        0

      true ->
        result = rem(elem(fact, n) * elem(inv_fact, r), modulus)
        rem(result * elem(inv_fact, n - r), modulus)
    end
  end

  @spec ncr_direct(integer(), integer(), pos_integer()) :: non_neg_integer() | nil
  def ncr_direct(n, r, modulus)
      when is_integer(n) and is_integer(r) and is_integer(modulus) and modulus > 1 do
    if n < 0 or r < 0 or r > n do
      0
    else
      # nCr = nC(n-r)なので項数が少ない方で
      r = min(r, n - r)
      offset = n - r

      {numerator, denominator} =
        Enum.reduce(1..r//1, {1, 1}, fn i, {nume, deno} ->
          {rem(nume * (offset + i), modulus), rem(deno * i, modulus)}
        end)

      ModPow.mod_div(numerator, denominator, modulus)
    end
  end

  @doc """
  前計算した表から `nPr` を求める。

  ## 使用例

  ~~~elixir
  iex> alias UtilityElixir.PermutationCombination, as: PC
  iex> table = PC.new(10, 998_244_353)
  iex> PC.npr(table, 5, 2)
  20
  ~~~
  """
  @spec npr(t(), non_neg_integer(), integer()) :: non_neg_integer()
  def npr(%__MODULE__{modulus: modulus, fact: fact, inv_fact: inv_fact}, n, r)
      when is_integer(n) and 0 <= n and is_integer(r) do
    cond do
      tuple_size(fact) <= n ->
        raise ArgumentError, "nが前計算の範囲を超えてるよーʕ•ᴥ•ʔ"

      r < 0 or n < r ->
        0

      true ->
        rem(elem(fact, n) * elem(inv_fact, n - r), modulus)
    end
  end

  @spec npr_direct(integer(), integer(), pos_integer()) :: non_neg_integer()
  def npr_direct(n, r, modulus)
      when is_integer(n) and is_integer(r) and is_integer(modulus) and 1 < modulus do
    if n < 0 or r < 0 or n < r do
      0
    else
      Enum.reduce((n - r + 1)..n//1, 1, fn i, acc ->
        rem(acc * i, modulus)
      end)
    end
  end
end
