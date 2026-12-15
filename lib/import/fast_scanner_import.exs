unless match?({:module, _}, Code.ensure_compiled(UtilityElixir.FastScanner)) do
  defmodule UtilityElixir.FastScanner do
    # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/fast_scanner.ex

    @moduledoc """
    標準入力から空白区切りの文字列・整数・浮動小数点数を読み取る。

    - 読み取り前に `init(:all)` で入力を一括読み込みする。
    - 入力を対話的に受け取る場合は `init(:line)` を使う。

    ## 使用例

    ### 標準入力

    ~~~text
    3 10 -2 5
    end 1.5
    ~~~

    ### 読み取り

    ~~~elixir
    alias UtilityElixir.FastScanner
    :ok = FastScanner.init(:all)
    count = FastScanner.readint()
    IO.inspect(FastScanner.readints(count))
    IO.inspect(FastScanner.read())
    IO.inspect(FastScanner.readfloat())
    ~~~

    ### 実行結果

    ~~~text
    [10, -2, 5]
    "end"
    1.5
    ~~~
    """
    @key {__MODULE__, :input}

    # 1度に読むバッファサイズ
    @chunk_size 65536

    # :all  -> 全部読み込みモード, 高速
    # :line -> 1行ずつ読み込み, インタラクティブ問題
    @typep mode() :: :all | :line

    @doc """
    入力バッファを初期化する。`:all` は一括読み取り、`:line` は行単位の読み取り。

    ## 使用例

    **標準入力**

    ~~~text
    3
    10 -2 5
    ~~~

    ~~~elixir
    alias UtilityElixir.FastScanner
    :ok = FastScanner.init(:line)
    n = FastScanner.readint()
    values = FastScanner.readints(n)
    ~~~
    """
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
end
