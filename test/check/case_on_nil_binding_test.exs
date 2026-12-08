defmodule CredoContrib.Check.CaseOnNilBindingTest do
  use Credo.Test.Case, async: true

  alias CredoContrib.Check.CaseOnNilBinding

  test "flags case on nil and a binding in either order, piped or not" do
    """
    defmodule Sample do
      def run(params) do
        case Map.get(params, "id") do
          nil -> :none
          id -> load(id)
        end

        params
        |> Map.get("id")
        |> case do
          id -> load(id)
          nil -> :none
        end
      end
    end
    """
    |> to_source_file()
    |> run_check(CaseOnNilBinding)
    |> assert_issues(2)
  end

  test "allows other shapes" do
    """
    defmodule Sample do
      def run(params) do
        case Map.get(params, "id") do
          nil -> :none
          _id -> :some
        end

        case Map.get(params, "id") do
          nil -> :none
          "" -> :none
          id -> load(id)
        end

        case Map.get(params, "id") do
          nil -> :none
          id when is_binary(id) -> load(id)
        end
      end
    end
    """
    |> to_source_file()
    |> run_check(CaseOnNilBinding)
    |> refute_issues()
  end
end
