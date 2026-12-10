defmodule UtilityElixir.FastWriterTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureIO

  alias UtilityElixir.FastWriter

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

  test "writes each interactive message before the callback returns" do
    {:ok, device} = StringIO.open("")
    previous = Process.group_leader()
    Process.group_leader(self(), device)

    try do
      FastWriter.run(
        fn ->
          FastWriter.writelist(["?", 1])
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

  test "the standalone copy matches the library" do
    library = File.read!(Path.expand("../lib/library/fast_writer.ex", __DIR__))
    imported = File.read!(Path.expand("../lib/import/fast_writer_import.exs", __DIR__))

    assert String.replace_prefix(
             library,
             "defmodule UtilityElixir.FastWriter do",
             "defmodule FastWriter do"
           ) ==
             imported
  end
end
