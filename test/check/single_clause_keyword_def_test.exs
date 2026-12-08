defmodule CredoContrib.Check.SingleClauseKeywordDefTest do
  use Credo.Test.Case, async: true

  alias CredoContrib.Check.SingleClauseKeywordDef

  test "flags keyword-form single-clause functions" do
    """
    defmodule Sample do
      def start_link(opts), do: GenServer.start_link(__MODULE__, opts)
      defp helper, do: :ok
      defp guarded(x) when is_integer(x), do: x

      defmodule Nested do
        def run, do: :ok
      end
    end
    """
    |> to_source_file()
    |> run_check(SingleClauseKeywordDef)
    |> assert_issues(fn issues ->
      assert Enum.map(issues, & &1.line_no) == [2, 3, 4, 7]
    end)
  end

  test "allows multi-clause keyword functions, block bodies and default heads" do
    """
    defmodule Sample do
      def empty?([]), do: true
      def empty?(_list), do: false

      def run(opts \\\\ [])
      def run(opts), do: opts

      def start_link(opts) do
        GenServer.start_link(__MODULE__, opts)
      end

      def size(list), do: length(list)
      def size(list, offset), do: length(list) + offset
    end
    """
    |> to_source_file()
    |> run_check(SingleClauseKeywordDef)
    |> assert_issues(fn issues ->
      assert Enum.map(issues, & &1.line_no) == [6, 12, 13]
    end)
  end

  test "ignores definitions inside quote" do
    """
    defmodule Sample do
      defmacro __using__(_opts) do
        quote do
          def generated, do: :ok
        end
      end
    end
    """
    |> to_source_file()
    |> run_check(SingleClauseKeywordDef)
    |> refute_issues()
  end
end
