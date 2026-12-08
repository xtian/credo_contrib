defmodule CredoContrib.Check.WithBareVariableMatchTest do
  use Credo.Test.Case, async: true

  alias CredoContrib.Check.WithBareVariableMatch

  test "flags bare variables and underscores on the left of <-" do
    """
    defmodule Sample do
      def run(id) do
        with {:ok, user} <- fetch(id),
             name <- display_name(user),
             _ <- log(name) do
          name
        end
      end
    end
    """
    |> to_source_file()
    |> run_check(WithBareVariableMatch)
    |> assert_issues(fn [first, second] ->
      assert first.line_no == 4
      assert second.line_no == 5
    end)
  end

  test "allows patterns, pins, guards and for comprehensions" do
    """
    defmodule Sample do
      def run(id, expected) do
        with {:ok, user} <- fetch(id),
             ^expected <- user.id,
             count when count > 0 <- user.count,
             name = display_name(user) do
          for item <- user.items, do: {name, item}
        end
      end
    end
    """
    |> to_source_file()
    |> run_check(WithBareVariableMatch)
    |> refute_issues()
  end
end
