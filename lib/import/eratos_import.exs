unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.Eratos)) do
  defmodule UtilityElixir.Eratos do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/eratos.ex

    @moduledoc """
    指定した整数以下の素数を昇順で列挙する区間ふるい。

    - `eratos/1` に上限を渡す。
    - 上限が素数なら結果に含まれ、上限が `2` 未満なら空のリストを返す。

    ## 使用例

    ~~~elixir
    iex> alias UtilityElixir.Eratos
    iex> Eratos.eratos(11)
    [2, 3, 5, 7, 11]
    iex> Eratos.eratos(1)
    []
    ~~~
    """

    import Bitwise

    @segment_bits 1 <<< 17
    @word_mask (1 <<< 32) - 1
    @de_bruijn 0x077C_B531

    # 先頭の奇数添字を15で割ったあまりごとに、3と5の倍数をマーク
    @small_masks 0..14
                 |> Enum.map(fn start ->
                   Enum.reduce(0..31, 0, fn offset, mask ->
                     n = ((start + offset) <<< 1) + 1

                     if rem(n, 3) == 0 or rem(n, 5) == 0 do
                       mask ||| 1 <<< offset
                     else
                       mask
                     end
                   end)
                 end)
                 |> List.to_tuple()

    @bit_indices 0..31
                 |> Enum.map(fn i ->
                   value = (1 <<< i) * @de_bruijn
                   key = (value &&& @word_mask) >>> 27
                   {key, i}
                 end)
                 |> Enum.sort()
                 |> Enum.map(&elem(&1, 1))
                 |> List.to_tuple()

    @typep next_multiples() :: [{pos_integer(), non_neg_integer()}]

    @doc """
    n 以下の素数を昇順で返す。

    ## 使用例

    ~~~elixir
    iex> UtilityElixir.Eratos.eratos(11)
    [2, 3, 5, 7, 11]
    ~~~
    """
    @spec eratos(integer()) :: [pos_integer()]
    def eratos(n) when is_integer(n) and n < 2, do: []
    def eratos(2), do: [2]
    def eratos(n) when n in 3..4, do: [2, 3]

    def eratos(n) when is_integer(n) do
      odd_count = (n + 1) >>> 1

      # 添字 i は奇数 2i + 1 を表す。奇素数 p の消去は p² から始める。
      next =
        isqrt(n)
        |> eratos()
        |> Enum.drop(3)
        |> Enum.map(fn p -> {p, (p * p) >>> 1} end)

      # 2・3・5 は先に入れ、区間は 7 に対応する添字 3 から始める。
      3
      |> sieve_segments(odd_count, next, [5, 3, 2])
      |> Enum.reverse()
    end

    # --------------------- Internal Method ---------------------

    @spec sieve_segments(non_neg_integer(), non_neg_integer(), next_multiples(), [pos_integer()]) ::
            [pos_integer()]
    defp sieve_segments(low, limit, _, acc) when low >= limit, do: acc

    defp sieve_segments(low, limit, next, acc) do
      len = min(@segment_bits, limit - low)
      word_count = (len + 31) >>> 5
      words = :atomics.new(word_count, [])

      Enum.each(0..(word_count - 1), fn word ->
        mask = elem(@small_masks, rem(low + (word <<< 5), 15))
        :atomics.put(words, word + 1, mask)
      end)

      next =
        Enum.map(next, fn {step, index} ->
          offset = mark_multiples(words, index - low, len, step)
          {step, low + offset}
        end)

      acc = collect_words(words, low, len, 0, acc)
      sieve_segments(low + len, limit, next, acc)
    end

    @spec mark_multiples(:atomics.atomics_ref(), non_neg_integer(), pos_integer(), pos_integer()) ::
            non_neg_integer()
    defp mark_multiples(_, offset, len, _) when offset >= len, do: offset

    defp mark_multiples(words, offset, len, step) do
      index = (offset >>> 5) + 1
      bit = 1 <<< (offset &&& 31)
      :atomics.put(words, index, :atomics.get(words, index) ||| bit)
      mark_multiples(words, offset + step, len, step)
    end

    @spec collect_words(
            :atomics.atomics_ref(),
            non_neg_integer(),
            pos_integer(),
            non_neg_integer(),
            [pos_integer()]
          ) :: [pos_integer()]
    defp collect_words(_, _, len, offset, acc) when offset >= len, do: acc

    defp collect_words(words, low, len, offset, acc) do
      mask = (1 <<< min(32, len - offset)) - 1
      marked = :atomics.get(words, (offset >>> 5) + 1)
      candidates = mask &&& bnot(marked)
      acc = collect_bits(candidates, low + offset, acc)
      collect_words(words, low, len, offset + 32, acc)
    end

    # 候補の最下位ビットを取り出し、その位置を De Bruijn 表で求める
    @spec collect_bits(non_neg_integer(), non_neg_integer(), [pos_integer()]) :: [pos_integer()]
    defp collect_bits(0, _, acc), do: acc

    defp collect_bits(bits, base, acc) do
      lowest = bits &&& -bits
      key = band(lowest * @de_bruijn, @word_mask) >>> 27
      prime = ((base + elem(@bit_indices, key)) <<< 1) + 1
      collect_bits(band(bits, bits - 1), base, [prime | acc])
    end

    @spec isqrt(pos_integer()) :: pos_integer()
    defp isqrt(n) do
      bits = bit_size(:binary.encode_unsigned(n))
      isqrt(n, 1 <<< div(bits, 2))
    end

    @spec isqrt(pos_integer(), pos_integer()) :: pos_integer()
    defp isqrt(n, guess) do
      next = (guess + div(n, guess)) >>> 1
      if next < guess, do: isqrt(n, next), else: guess
    end
  end
end
