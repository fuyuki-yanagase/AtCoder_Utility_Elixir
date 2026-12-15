defmodule UtilityElixir.FastWriterTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureIO

  alias UtilityElixir.FastWriter

  @spec init_example() :: :ok
  defp init_example do
    FastWriter.run(fn ->
      FastWriter.write("sum: ")
      FastWriter.writeline(42)
      FastWriter.writelist([1, 2, 3])
    end)
  end

  test "initialization example" do
    assert capture_io(&init_example/0) == "sum: 42\n1 2 3\n"
  end

  test "writes values, rows, and Unicode text in order" do
    assert capture_io(fn ->
             assert :done ==
                      FastWriter.run(fn ->
                        FastWriter.write("答え ")
                        FastWriter.writeline(-5)
                        FastWriter.writelist(1..3)
                        FastWriter.writelist([])
                        FastWriter.writelist2([[4, 5], []], ",")
                        FastWriter.write("")
                        FastWriter.writeline()
                        :done
                      end)
           end) == "答え -5\n1 2 3\n\n4,5\n\n\n"
  end

  test "keeps the order when sending large output and nesting runs" do
    chunk = String.duplicate("あ", 25_000)

    assert capture_io(fn ->
             FastWriter.run(fn ->
               FastWriter.write("first:")
               FastWriter.write(chunk)
               FastWriter.write(":")
               FastWriter.run(fn -> FastWriter.write("nested") end, :interactive)
               FastWriter.writeline(":last")
             end)
           end) == "first:" <> chunk <> ":nested:last\n"
  end

  test "flush writes pending output once and keeps buffering later writes" do
    {:ok, device} = StringIO.open("")
    previous = Process.group_leader()
    Process.group_leader(self(), device)

    try do
      FastWriter.run(fn ->
        FastWriter.writeline("first")
        assert StringIO.contents(device) == {"", ""}

        assert FastWriter.flush() == :ok
        assert FastWriter.flush() == :ok
        assert StringIO.contents(device) == {"", "first\n"}

        FastWriter.writeline("second")
        assert StringIO.contents(device) == {"", "first\n"}
      end)

      assert FastWriter.flush() == :ok
      assert StringIO.contents(device) == {"", "first\nsecond\n"}
    after
      Process.group_leader(self(), previous)
      StringIO.close(device)
    end
  end

  test "writes each interactive message before the callback returns" do
    {:ok, device} = StringIO.open("")
    previous = Process.group_leader()
    Process.group_leader(self(), device)

    try do
      FastWriter.run(
        fn ->
          FastWriter.writelist(["?", 1])
          assert FastWriter.flush() == :ok
          assert StringIO.contents(device) == {"", "? 1\n"}
        end,
        :interactive
      )
    after
      Process.group_leader(self(), previous)
      StringIO.close(device)
    end
  end

  test "restores the writer after an exception" do
    assert capture_io(fn ->
             assert_raise RuntimeError, "入力エラー", fn ->
               FastWriter.run(fn ->
                 FastWriter.write("pending")
                 raise "入力エラー"
               end)
             end

             FastWriter.writeline("next")
           end) == "next\n"
  end
end
