# Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/elixir_template.exs

defmodule Main do
  require Integer, warn: false
  import Bitwise

  defdelegate read(), to: FastScanner
  defdelegate reads(n), to: FastScanner
  defdelegate readint(), to: FastScanner
  defdelegate readints(n), to: FastScanner
  defdelegate readfloat(), to: FastScanner
  defdelegate readfloats(n), to: FastScanner

  defdelegate write(value), to: FastWriter
  defdelegate writeline(value \\ ""), to: FastWriter
  defdelegate writelist(values, separator \\ " "), to: FastWriter
  defdelegate writelist2(rows, separator \\ " "), to: FastWriter
  defdelegate flush(), to: FastWriter

  # BigInteger, SmallInteger用
  @inf (1 <<< 63) - 1
  @infs (1 <<< 59) - 1
  @mod 998_244_353
  @mod7 1_000_000_007
  @eps 1.0e-9
  @kinbo4 [{-1, 0}, {0, 1}, {1, 0}, {0, -1}]
  @kinbo8 [{-1, 0}, {-1, 1}, {0, 1}, {1, 1}, {1, 0}, {1, -1}, {0, -1}, {-1, -1}]

  # unused対策, 参照して捨てる
  _ = {@mod, @mod7, @inf, @infs, @eps, @kinbo4, @kinbo8}

  @interactive false
  @multi_test false

  def main do
    FastScanner.init(if "--local" in System.argv(), do: :line, else: :all)

    FastWriter.run(
      fn ->
        t = if @multi_test, do: readint(), else: 1
        Enum.each(1..t//1, fn _ -> solve() end)
      end,
      if(@interactive, do: :interactive, else: :batch)
    )
  end

  def solve do
  end
end

### --------------------------- Utility ---------------------------

defmodule FastScanner do
  @moduledoc "競技プログラミング用の高速標準入力。 バッファを自分で読んでintなどを構築"
  @key {__MODULE__, :input}

  # 1度に読むバッファサイズ
  @chunk_size 65536

  # :all  -> 全部読み込みモード, 高速
  # :line -> 1行ずつ読み込み, インタラクティブ問題
  @typep mode() :: :all | :line

  @spec init(mode()) :: :ok
  def init(mode) when mode in [:all, :line] do
    buffer = if mode == :all, do: read_all([]), else: ""
    Process.put(@key, {mode, buffer})
    :ok
  end

  # 文字列をString(UTF-8)で読み込み
  @spec read() :: String.t()
  def read, do: read_one(&next_token/2)

  # String n個の配列を読み込み
  @spec reads(non_neg_integer()) :: [String.t()]
  def reads(n) when is_integer(n) and n >= 0 do
    read_one(fn mode, buffer -> take_tokens(mode, buffer, n, []) end)
  end

  # intを1つ読み込み (最適化あり、1文字ずつ読んで構築)
  @spec readint() :: integer()
  def readint, do: read_one(&next_int/2)

  # int n個の配列読み込み
  @spec readints(non_neg_integer()) :: [integer()]
  def readints(n) when is_integer(n) and n >= 0 do
    read_one(fn mode, buffer -> take_ints(mode, buffer, n, []) end)
  end

  # floatを1つ読み込み (最適化無し)
  @spec readfloat() :: float()
  def readfloat, do: read() |> parse_float()

  @spec readfloats(non_neg_integer()) :: [float()]
  def readfloats(n) when is_integer(n) and n >= 0 do
    read_one(fn mode, buffer ->
      Enum.map_reduce(1..n//1, buffer, fn _, remaining ->
        {token, rest} = next_token(mode, remaining)
        {parse_float(token), rest}
      end)
    end)
  end

  # --------------------- Internal Method ---------------------

  @spec read_one((mode(), String.t() -> {value, String.t()})) :: value when value: var
  defp read_one(next) do
    {mode, buffer} = Process.get(@key)
    {value, rest} = next.(mode, buffer)
    Process.put(@key, {mode, rest})
    value
  end

  # String.t -> float に変換
  @spec parse_float(String.t()) :: float()
  defp parse_float(token) do
    case Float.parse(token) do
      {value, ""} -> value
      _ -> raise ArgumentError, "floatにparseできないよーʕ•ᴥ•ʔ"
    end
  end

  # 文字列リストを末尾再帰で構築、読み残しは最後にまとめて返す
  @spec take_tokens(mode(), String.t(), non_neg_integer(), [String.t()]) ::
          {[String.t()], String.t()}
  defp take_tokens(_, buffer, 0, values), do: {Enum.reverse(values), buffer}

  defp take_tokens(mode, buffer, n, values) when n > 0 and is_list(values) do
    {value, rest} = next_token(mode, buffer)
    take_tokens(mode, rest, n - 1, [value | values])
  end

  # 整数のリストを末尾再帰で構築、読み残しは最後にまとめて返す
  @spec take_ints(mode(), String.t(), non_neg_integer(), [integer()]) ::
          {[integer()], String.t()}
  defp take_ints(_, buffer, 0, values), do: {Enum.reverse(values), buffer}

  defp take_ints(mode, buffer, n, values) do
    {value, rest} = next_int(mode, buffer)
    take_ints(mode, rest, n - 1, [value | values])
  end

  # chunk sizeで区切って全部読み込み
  @spec read_all([String.t()]) :: String.t()
  defp read_all(chunks) do
    case read_input(@chunk_size) do
      :eof -> chunks |> Enum.reverse() |> IO.iodata_to_binary()
      chunk -> read_all([chunk | chunks])
    end
  end

  # 1チャンク分 or 1行読み込み
  @spec read_input(:line | pos_integer()) :: String.t() | :eof
  defp read_input(size_or_line) do
    case IO.read(:stdio, size_or_line) do
      :eof -> :eof
      {:error, reason} -> raise "入力の読み取りに失敗しまたよーʕ•ᴥ•ʔ #{inspect(reason)}"
      text -> IO.chardata_to_string(text)
    end
  end

  # 空白/改行 で区切った1token
  @spec next_token(mode(), String.t()) :: {String.t(), String.t()}
  defp next_token(mode, buffer) do
    data = next_data(mode, buffer)
    :erlang.split_binary(data, token_size(data, 0))
  end

  # 1文字ずつ読んでintを1つ構築
  @spec next_int(mode(), String.t()) :: {integer(), String.t()}
  defp next_int(mode, buffer) do
    case next_data(mode, buffer) do
      <<digit, rest::binary>> when digit in ?0..?9 -> int_digits(rest, digit - ?0, 1)
      "-" <> digits -> first_digit(digits, -1)
      "+" <> digits -> first_digit(digits, 1)
      _ -> raise(ArgumentError, "整数として読み取れないよーʕ•ᴥ•ʔ")
    end
  end

  # 最初の1桁を確認して符号だけの入力を弾く
  @spec first_digit(binary(), -1 | 1) :: {integer(), binary()}
  defp first_digit(<<digit, rest::binary>>, sign) when digit in ?0..?9 do
    int_digits(rest, digit - ?0, sign)
  end

  defp first_digit(_, _), do: raise(ArgumentError, "整数として読み取れないよーʕ•ᴥ•ʔ")

  # 空白に出会うまで1バイトずつ読んで整数を組み立てる
  @spec int_digits(binary(), non_neg_integer(), -1 | 1) :: {integer(), binary()}
  defp int_digits(<<digit, rest::binary>>, value, sign) when digit in ?0..?9 do
    int_digits(rest, value * 10 + (digit - ?0), sign)
  end

  defp int_digits(<<blank, _::binary>> = rest, value, sign) when blank <= 32 do
    {sign * value, rest}
  end

  defp int_digits("", value, sign), do: {sign * value, ""}
  defp int_digits(_, _, _), do: raise(ArgumentError, "整数として読み取れないよーʕ•ᴥ•ʔ")

  # 次のデータまで
  @eof_message "入力を読みすぎたよーʕ•ᴥ•ʔ"
  @spec next_data(mode(), String.t() | :eof) :: String.t()
  defp next_data(_, :eof), do: raise(@eof_message)

  defp next_data(mode, buffer) do
    case skip_blanks(buffer) do
      "" when mode == :line -> next_data(mode, read_input(:line))
      "" -> raise(@eof_message)
      data -> data
    end
  end

  # ASCIIの空白・改行などを読み飛ばす
  @spec skip_blanks(binary()) :: binary()
  defp skip_blanks(<<byte, rest::binary>>) when byte <= 32, do: skip_blanks(rest)

  defp skip_blanks(data), do: data

  # 有効なトークンを数える
  @spec token_size(binary(), non_neg_integer()) :: non_neg_integer()

  defp token_size(<<byte, rest::binary>>, size) when byte > 32 do
    token_size(rest, size + 1)
  end

  defp token_size(_, size), do: size
end

defmodule FastWriter do
  @moduledoc "競技プログラミング用の標準出力。出力をまとめ、必要に応じて即時に書き出す。"

  @key {__MODULE__, :output}
  @buffer_size 65536

  @type mode() :: :batch | :interactive
  @typep state() :: {non_neg_integer(), [iodata()]} | :interactive | nil

  @spec run((-> result)) :: result when result: var
  @spec run((-> result), mode()) :: result when result: var
  def run(solve, mode \\ :batch) when is_function(solve, 0) and mode in [:batch, :interactive] do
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

# AtCoderはコンパイル後にMain.main/0を呼び出すので
# unless Code.can_await_module_compilation?() do
#   Main.main()
# end
