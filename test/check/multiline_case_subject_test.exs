defmodule CredoContrib.Check.MultilineCaseSubjectTest do
  use Credo.Test.Case, async: true

  alias CredoContrib.Check.MultilineCaseSubject

  test "flags a case subject spanning lines" do
    """
    defmodule Sample do
      def run(email) do
        case Repo.get_by(User,
               email: email,
               confirmed: true
             ) do
          nil -> :error
          user -> {:ok, user}
        end
      end
    end
    """
    |> to_source_file()
    |> run_check(MultilineCaseSubject)
    |> assert_issue(&assert(&1.line_no == 3))
  end

  test "allows one-line subjects and piped case" do
    """
    defmodule Sample do
      def run(email) do
        case Repo.get_by(User, email: email) do
          nil -> :error
          user -> {:ok, user}
        end

        email
        |> lookup()
        |> case do
          nil -> :error
          user -> {:ok, user}
        end
      end
    end
    """
    |> to_source_file()
    |> run_check(MultilineCaseSubject)
    |> refute_issues()
  end
end
