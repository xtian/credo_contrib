defmodule CredoContrib.Check.CaseNilFallbackTest do
  use Credo.Test.Case, async: true

  alias CredoContrib.Check.CaseNilFallback

  test "flags case with unused match and catch-all nil fallback" do
    """
    defmodule Sample do
      def run(user, action, expected) do
        case authorize(user, action) do
          {:allow, _} -> run(action)
          _ -> nil
        end

        case status(user) do
          :active -> notify(user)
          _other -> nil
        end

        case fetch(user) do
          {:ok, ^expected} -> log(expected)
          _ -> nil
        end

        case fetch(user) do
          {:ok, count} when count > 0 -> notify(user)
          _ -> nil
        end

        user
        |> status()
        |> case do
          :active -> notify(user)
          _ -> nil
        end
      end
    end
    """
    |> to_source_file()
    |> run_check(CaseNilFallback)
    |> assert_issues(5)
  end

  test "allows cases that use bindings, return non-nil fallbacks, or have multiple clauses" do
    """
    defmodule Sample do
      def run(user, action) do
        case fetch(user) do
          {:ok, value} -> use_value(value)
          _ -> nil
        end

        case fetch(user) do
          {:ok, _} = result -> inspect(result)
          _ -> nil
        end

        case authorize(user, action) do
          {:allow, _} -> run(action)
          _ -> :denied
        end

        case status(user) do
          :active -> notify(user)
          :pending -> remind(user)
          _ -> nil
        end

        case status(user) do
          :active -> notify(user)
          other when is_atom(other) -> nil
        end

        case status(user) do
          _ -> notify(user)
          _ -> nil
        end
      end
    end
    """
    |> to_source_file()
    |> run_check(CaseNilFallback)
    |> refute_issues()
  end
end
