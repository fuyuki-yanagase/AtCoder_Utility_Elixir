defmodule UtilityElixir.FastScannerTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureIO

  alias UtilityElixir.FastScanner

  @spec init_example() :: :ok
  defp init_example do
    FastScanner.init(:all)
  end

  test "initialization example" do
    capture_io("3 10 -2 5 end 1.5\n", fn ->
      assert init_example() == :ok
      count = FastScanner.readint()
      assert FastScanner.readints(count) == [10, -2, 5]
      assert FastScanner.read() == "end"
      assert FastScanner.readfloat() == 1.5
    end)
  end
end
