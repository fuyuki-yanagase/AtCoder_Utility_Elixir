unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.FastWriter)) do
  defmodule UtilityElixir.FastWriter do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/fast_writer.ex

    @moduledoc """
    標準出力をバッファにまとめて書き出す。

    - `run/1` に処理を渡すと、処理の終了時にバッファを出力する。
    - 途中で出力するには `flush/0`、各書き込みをその場で出力するには `run(fun, :interactive)` を使う。

    ## 使用例

    ~~~elixir
    alias UtilityElixir.FastWriter
    FastWriter.run(fn ->
      FastWriter.write("sum: ")
      FastWriter.writeline(42)
      FastWriter.writelist([1, 2, 3])
      FastWriter.writelist2([[4, 5], [6, 7]], ",")
    end)
    ~~~

    ### 標準出力

    ~~~text
    sum: 42
    1 2 3
    4,5
    6,7
    ~~~
    """

    @key {__MODULE__, :output}
    @buffer_size 65536

    @type mode() :: :batch | :interactive
    @typep state() :: {non_neg_integer(), [iodata()]} | :interactive | nil

    @doc """
    `solve` を実行し、出力バッファを書き出して `solve` の戻り値を返す。

    ## 使用例

    ~~~elixir
    alias UtilityElixir.FastWriter
    FastWriter.run(fn -> FastWriter.writelist([1, 2, 3]) end)
    ~~~

    **標準出力**

    ~~~text
    1 2 3
    ~~~
    """
    @spec run((-> result)) :: result when result: var
    @spec run((-> result), mode()) :: result when result: var
    def run(solve, mode \\ :batch)
        when is_function(solve, 0) and mode in [:batch, :interactive] do
      previous = Process.get(@key)
      :ok = flush()
      Process.put(@key, if(mode == :batch, do: {0, []}, else: :interactive))

      try do
        result = solve.()
        :ok = flush()
        result
      after
        restore(previous)
      end
    end

    # 改行なし出力
    @spec write(String.Chars.t()) :: :ok
    def write(value), do: append(to_string(value))

    # 改行あり出力
    @spec writeline() :: :ok
    @spec writeline(String.Chars.t()) :: :ok
    def writeline(value \\ ""), do: append([to_string(value), "\n"])

    @spec writelist(Enumerable.t()) :: :ok
    @spec writelist(Enumerable.t(), String.t()) :: :ok
    def writelist(values, separator \\ " ") do
      append([Enum.map_intersperse(values, separator, &to_string/1), "\n"])
    end

    @spec writelist2(Enumerable.t()) :: :ok
    @spec writelist2(Enumerable.t(), String.t()) :: :ok
    def writelist2(rows, separator \\ " ") do
      Enum.each(rows, &writelist(&1, separator))
    end

    @doc "バッファに残っている出力をすぐに書き出す。"
    @spec flush() :: :ok
    def flush do
      case Process.get(@key) do
        {_, [_ | _] = chunks} ->
          :ok = IO.write(Enum.reverse(chunks))
          Process.put(@key, {0, []})
          :ok

        _ ->
          :ok
      end
    end

    # --------------------- Internal Method ---------------------

    # UTF-8コードを逆順に積んで、バッファサイズに達したらまとめて出力
    @spec append(iodata()) :: :ok
    defp append(data) do
      case Process.get(@key) do
        {bytes, chunks} ->
          case IO.iodata_length(data) do
            0 ->
              :ok

            size when bytes + size >= @buffer_size ->
              :ok = IO.write(Enum.reverse(chunks, [data]))
              Process.put(@key, {0, []})
              :ok

            size ->
              Process.put(@key, {bytes + size, [data | chunks]})
              :ok
          end

        _ ->
          IO.write(data)
      end
    end

    #  内側のrunを始める前に、外側の出力を済ませているので空のバッファに戻す
    @spec restore(state()) :: :ok
    defp restore(previous) do
      case previous do
        nil -> Process.delete(@key)
        :interactive -> Process.put(@key, :interactive)
        {_, _} -> Process.put(@key, {0, []})
      end

      :ok
    end
  end
end
