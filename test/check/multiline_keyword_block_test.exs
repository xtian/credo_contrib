defmodule CredoContrib.Check.MultilineKeywordBlockTest do
  use Credo.Test.Case, async: true

  alias CredoContrib.Check.MultilineKeywordBlock

  test "flags a keyword-form if spanning lines" do
    """
    defmodule Sample do
      def run(valid?, changeset) do
        if valid?,
          do: save(changeset),
          else: {:error, changeset}
      end
    end
    """
    |> to_source_file()
    |> run_check(MultilineKeywordBlock)
    |> assert_issue(&assert(&1.line_no == 3))
  end

  test "flags a keyword-form unless whose body spans lines" do
    """
    defmodule Sample do
      def run(x) do
        unless x, do: notify(
          :missing
        )
      end
    end
    """
    |> to_source_file()
    |> run_check(MultilineKeywordBlock)
    |> assert_issue()
  end

  test "flags a definition with do: on its own line" do
    """
    defmodule Sample do
      def name(%{first: first, last: last}),
        do: first <> last

      def name(nil), do: ""
    end
    """
    |> to_source_file()
    |> run_check(MultilineKeywordBlock)
    |> assert_issue(&assert(&1.line_no == 2))
  end

  test "allows one-line keyword forms and do blocks" do
    """
    defmodule Sample do
      def name(nil), do: ""

      def name(%{first: first} = user,
            last: last
          ), do: first <> last

      def run(valid?) do
        if valid?, do: :ok, else: :error

        if valid? do
          :ok
        else
          :error
        end
      end
    end
    """
    |> to_source_file()
    |> run_check(MultilineKeywordBlock)
    |> refute_issues()
  end

  test "flags a keyword-form if with a heredoc body" do
    """
    if valid?, do: \"""
    text
    \"""
    """
    |> to_source_file()
    |> run_check(MultilineKeywordBlock)
    |> assert_issue()
  end
end
