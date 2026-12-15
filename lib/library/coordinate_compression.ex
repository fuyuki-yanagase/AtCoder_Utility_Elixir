defmodule UtilityElixir.CoordinateCompression do
  # Library URL : https://github.com/fuyuki-yanagase/AtCoder_Utility_Elixir/blob/main/lib/library/coordinate_compression.ex

  @moduledoc """
  整数の座標に、昇順で 0 始まりの添字を割り当てる。

  - `new/1` は重複を除いた圧縮表を作る。
  - 入力順の添字も必要なら `with_indices/1` を使う。
  - `range/3` は元の半開区間を圧縮後の半開区間に変換する。

  ## 使用例

  ~~~elixir
  iex> alias UtilityElixir.CoordinateCompression, as: CC
  iex> table = CC.new([50, -10, 50, 20])
  iex> {_table, indices} = CC.with_indices([50, -10, 50, 20])
  iex> indices
  [2, 0, 2, 1]
  iex> CC.index(table, 20)
  1
  iex> CC.get(table, 2)
  50
  iex> CC.size(table)
  3
  iex> CC.lower_bound(table, 30)
  2
  iex> CC.upper_bound(table, 50)
  nil
  iex> CC.range(table, 0, 50)
  {1, 2}
  ~~~
  """

  alias UtilityElixir.BinarySearch

  @enforce_keys [:values, :index_by_value]
  defstruct [:values, :index_by_value]

  @opaque t() :: %__MODULE__{
            values: tuple(),
            index_by_value: %{optional(integer()) => non_neg_integer()}
          }

  @doc """
  座標を昇順に並べ、重複を取り除いて座標圧縮表を構築

  ## 使用例

  ~~~elixir
  iex> alias UtilityElixir.CoordinateCompression, as: CC
  iex> table = CC.new([50, -10, 50, 20])
  iex> CC.index(table, 20)
  1
  ~~~
  """
  @spec new([integer()]) :: t()
  def new(values) when is_list(values) do
    unique = values |> Enum.sort() |> Enum.dedup()

    %__MODULE__{
      values: List.to_tuple(unique),
      index_by_value: unique |> Enum.with_index() |> Map.new()
    }
  end

  @doc "圧縮表と入力順に並べた圧縮後の添字を返す"
  @spec with_indices([integer()]) :: {t(), [non_neg_integer()]}
  def with_indices(values) do
    table = new(values)
    indices = Enum.map(values, &Map.fetch!(table.index_by_value, &1))
    {table, indices}
  end

  @doc "指定した座標の添字、存在しないなら nil"
  @spec index(t(), integer()) :: non_neg_integer() | nil
  def index(%__MODULE__{index_by_value: indices}, value) when is_integer(value) do
    Map.get(indices, value)
  end

  @doc "添字から元の座標、範囲外なら nil"
  @spec get(t(), integer()) :: integer() | nil
  def get(%__MODULE__{values: values}, index) when is_integer(index) do
    if 0 <= index and index < tuple_size(values), do: elem(values, index), else: nil
  end

  @doc "重複を取り除いた座標の個数"
  @spec size(t()) :: non_neg_integer()
  def size(%__MODULE__{values: values}), do: tuple_size(values)

  @doc "`value` 以上の最初の添字、該当する座標が無ければ nil"
  @spec lower_bound(t(), integer()) :: non_neg_integer() | nil
  def lower_bound(%__MODULE__{values: values}, value) when is_integer(value) do
    BinarySearch.lower_bound(values, value)
  end

  @doc "`value` より大きい最初の添字、該当する座標が無ければ nil"
  @spec upper_bound(t(), integer()) :: non_neg_integer() | nil
  def upper_bound(%__MODULE__{values: values}, value)
      when is_integer(value) do
    BinarySearch.upper_bound(values, value)
  end

  @doc """
  座標の半開区間 `[left, right)` を添え字の半開区間 `{first, last_exclusive}` に変換

  ## 使用例

  ~~~elixir
  iex> alias UtilityElixir.CoordinateCompression, as: CC
  iex> table = CC.new([50, -10, 20])
  iex> CC.range(table, 0, 50)
  {1, 2}
  ~~~
  """
  @spec range(t(), integer(), integer()) :: {non_neg_integer(), non_neg_integer()}
  def range(table, left, right) when is_integer(left) and is_integer(right) and left <= right do
    count = size(table)
    {lower_bound(table, left) || count, lower_bound(table, right) || count}
  end

  # --------------------- Internal Method ---------------------
end
