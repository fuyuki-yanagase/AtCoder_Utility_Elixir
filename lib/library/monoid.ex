defmodule UtilityElixir.Monoid do
  # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/monoid.ex

  @moduledoc """
  結合律を満たす二項演算と、その左右の単位元をまとめる。

  - `new(identity, combine)` に単位元と2引数の関数を渡す。
  - セグメント木の集約では `combine.(左, 右)` の順で使うため、左右を交換すると結果が変わる演算も指定できる。

  ## 使用例

  ~~~elixir
  iex> alias UtilityElixir.Monoid
  iex> sum = Monoid.new(0, &Kernel.+/2)
  iex> sum.combine.(sum.identity, 4)
  4
  iex> concat = Monoid.new("", &Kernel.<>/2)
  iex> concat.combine.("ab", "cd")
  "abcd"
  ~~~
  """

  @enforce_keys [:identity, :combine]
  defstruct [:identity, :combine]

  @type t(value) :: %__MODULE__{
          identity: value,
          combine: (value, value -> value)
        }

  @doc """
  単位元, 左, 右 の順で値を結合する関数を登録

  ## 使用例

  ~~~elixir
  iex> sum = UtilityElixir.Monoid.new(0, &Kernel.+/2)
  iex> sum.combine.(sum.identity, 4)
  4
  ~~~
  """
  @spec new(value, (value, value -> value)) :: t(value) when value: term()
  def new(identity, combine) when is_function(combine, 2) do
    %__MODULE__{identity: identity, combine: combine}
  end
end
