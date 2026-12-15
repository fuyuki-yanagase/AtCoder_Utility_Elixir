unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.PrimeFactorize)) do
  defmodule UtilityElixir.PrimeFactorize do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/prime_factorize.ex

    @moduledoc """
    符号付き64ビットの上限までの整数を素数判定・素因数分解する。

    - `is_prime/1` は素数かどうかを返す。
    - `prime_factorize/1` は重複を含めて素因数を昇順に返し、`1` 以下では空のリストを返す。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.PrimeFactorize, as: PF
    iex> PF.is_prime(97)
    true
    iex> PF.is_prime(84)
    false
    iex> PF.prime_factorize(84)
    [2, 2, 3, 7]
    ~~~
    """

    import Bitwise

    @max_n (1 <<< 63) - 1
    @bases [2, 325, 9_375, 28_178, 450_775, 9_780_504, 1_795_265_022]
    @small_primes [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37]
    @batch_size 64

    @doc """
    符号付き64ビットの上限以下で、入力が素数かどうかを判定する。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.PrimeFactorize.is_prime(97)
    true
    ~~~
    """
    @spec is_prime(integer()) :: boolean()
    def is_prime(n) when is_integer(n) and n <= 1, do: false
    def is_prime(n) when n in @small_primes, do: true

    def is_prime(n) when is_integer(n) and n <= @max_n do
      Enum.all?(@small_primes, &(rem(n, &1) != 0)) and miller_rabin?(n)
    end

    def is_prime(n) when is_integer(n), do: raise(ArgumentError, "i64 の上限を超えています")

    @doc """
    符号付き64ビットの上限以下の整数を素因数分解する。素因数は重複を含めて昇順で返す。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.PrimeFactorize.prime_factorize(84)
    [2, 2, 3, 7]
    ~~~
    """
    @spec prime_factorize(integer()) :: [pos_integer()]
    def prime_factorize(n) when is_integer(n) and n <= 1, do: []

    def prime_factorize(n) when is_integer(n) and n <= @max_n do
      {remaining, factors} =
        Enum.reduce(@small_primes, {n, []}, fn prime, {value, factors} ->
          strip_factor(value, prime, factors)
        end)

      remaining
      |> factor(factors)
      |> Enum.sort()
    end

    def prime_factorize(n) when is_integer(n), do: raise(ArgumentError, "i64 の上限を超えています")

    # --------------------- Internal Method ---------------------

    @spec strip_factor(pos_integer(), pos_integer(), [pos_integer()]) ::
            {pos_integer(), [pos_integer()]}
    defp strip_factor(n, prime, factors) when rem(n, prime) == 0 do
      strip_factor(div(n, prime), prime, [prime | factors])
    end

    defp strip_factor(n, _, factors), do: {n, factors}

    @spec factor(pos_integer(), [pos_integer()]) :: [pos_integer()]
    defp factor(1, factors), do: factors

    defp factor(n, factors) do
      if miller_rabin?(n) do
        [n | factors]
      else
        divisor = pollard(n, 1)
        factors = factor(divisor, factors)
        factor(div(n, divisor), factors)
      end
    end

    # n は小さい素因数を除去済みの奇数。
    @spec miller_rabin?(pos_integer()) :: boolean()
    defp miller_rabin?(n) do
      {d, s} = split_twos(n - 1, 0)
      Enum.all?(@bases, fn base -> passes_base?(rem(base, n), n, d, s) end)
    end

    @spec split_twos(pos_integer(), non_neg_integer()) :: {pos_integer(), non_neg_integer()}
    defp split_twos(n, s) when rem(n, 2) == 0, do: split_twos(n >>> 1, s + 1)
    defp split_twos(n, s), do: {n, s}

    @spec passes_base?(non_neg_integer(), pos_integer(), pos_integer(), pos_integer()) ::
            boolean()
    defp passes_base?(0, _, _, _), do: true

    defp passes_base?(base, n, d, s) do
      x = mod_pow(base, d, n, 1)
      x == 1 or x == n - 1 or square_until_minus_one?(x, n, s - 1)
    end

    @spec square_until_minus_one?(non_neg_integer(), pos_integer(), non_neg_integer()) ::
            boolean()
    defp square_until_minus_one?(_, _, 0), do: false

    defp square_until_minus_one?(x, n, rounds) do
      squared = rem(x * x, n)
      squared == n - 1 or (squared != 1 and square_until_minus_one?(squared, n, rounds - 1))
    end

    @spec mod_pow(non_neg_integer(), non_neg_integer(), pos_integer(), non_neg_integer()) ::
            non_neg_integer()
    defp mod_pow(_, 0, _, result), do: result

    defp mod_pow(base, exponent, n, result) do
      result = if (exponent &&& 1) == 1, do: rem(result * base, n), else: result
      mod_pow(rem(base * base, n), exponent >>> 1, n, result)
    end

    @spec pollard(pos_integer(), pos_integer()) :: pos_integer()
    defp pollard(n, c) do
      case rho_cycle(n, c, 2, 2) do
        ^n -> pollard(n, c + 1)
        divisor -> divisor
      end
    end

    @spec rho_cycle(pos_integer(), pos_integer(), non_neg_integer(), non_neg_integer()) ::
            pos_integer()
    defp rho_cycle(n, c, x, y) do
      {next_x, next_y, product} = rho_batch(n, c, x, y, 1, @batch_size)

      case Integer.gcd(product, n) do
        1 -> rho_cycle(n, c, next_x, next_y)
        ^n -> rho_recover(n, c, x, y)
        divisor -> divisor
      end
    end

    # 差の積を mod n で保ち、区間ごとに GCD を一度だけ取る。
    @spec rho_batch(
            pos_integer(),
            pos_integer(),
            non_neg_integer(),
            non_neg_integer(),
            non_neg_integer(),
            non_neg_integer()
          ) :: {non_neg_integer(), non_neg_integer(), non_neg_integer()}
    defp rho_batch(_, _, x, y, product, left) when left == 0 or product == 0, do: {x, y, product}

    defp rho_batch(n, c, x, y, product, left) do
      x = rho_next(x, c, n)
      y = rho_next(rho_next(y, c, n), c, n)
      product = rem(product * abs(x - y), n)
      rho_batch(n, c, x, y, product, left - 1)
    end

    # 積の GCD が n なら、その区間を先頭から一つずつ調べ直す。
    @spec rho_recover(pos_integer(), pos_integer(), non_neg_integer(), non_neg_integer()) ::
            pos_integer()
    defp rho_recover(n, c, x, y) do
      x = rho_next(x, c, n)
      y = rho_next(rho_next(y, c, n), c, n)

      case Integer.gcd(abs(x - y), n) do
        1 -> rho_recover(n, c, x, y)
        divisor -> divisor
      end
    end

    @spec rho_next(non_neg_integer(), pos_integer(), pos_integer()) :: non_neg_integer()
    defp rho_next(x, c, n), do: rem(x * x + c, n)
  end
end
