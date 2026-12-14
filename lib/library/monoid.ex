defmodule UtilityElixir.Monoid do
  # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/monoid.ex

  @moduledoc "結合律を満たす二項演算, 単位元"

  @enforce_keys [:identity, :combine]
  defstruct [:identity, :combine]

  @type t(value) :: %__MODULE__{
          identity: value,
          combine: (value, value -> value)
        }

  @doc "単位元, 左, 右 の順で値を結合する関数を登録"
  @spec new(value, (value, value -> value)) :: t(value) when value: term()
  def new(identity, combine) when is_function(combine, 2) do
    %__MODULE__{identity: identity, combine: combine}
  end
end
