# UtilityElixir

**TODO: Add description**

## Installation

If [available in Hex](https://hex.pm/docs/publish), the package can be installed
by adding `utility_elixir` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:utility_elixir, "~> 0.1.0"}
  ]
end
```

Documentation can be generated with [ExDoc](https://github.com/elixir-lang/ex_doc)
and published on [HexDocs](https://hexdocs.pm). Once published, the docs can
be found at <https://hexdocs.pm/utility_elixir>.

## ライブラリのドキュメント

- `lib/library` の各モジュールに複数行の `@moduledoc` を書く。概要の後に空行を入れ、`## 使用例` に初期化から主要な操作までの流れを載せる。
- 公開関数に短い `@doc` と `@spec` を付ける。初期化や主要操作は関数のホバーでも確認できるよう、個別の `@doc` にも使用例を載せる。
- 使用例はチルダ3つと `elixir` で囲む。`iex>` で始まる呼び出しと戻り値は行を分ける。標準入出力の例では、コードと入力・出力を別のブロックにし、入出力には `text` を指定する。
- テストファイルの先頭に `init_example/0` を置き、初期化や最初の呼び出しの例をテストで使う。依存モジュールを含め、`lib/import` のコピペ版にもドキュメントを反映する。

[使用例の見本（GcdLcm）](lib/library/gcd_lcm.ex)
