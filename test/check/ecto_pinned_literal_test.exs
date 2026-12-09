defmodule CredoContrib.Check.EctoPinnedLiteralTest do
  use Credo.Test.Case, async: true

  alias CredoContrib.Check.EctoPinnedLiteral

  test "flags pinned literals in imported query macros" do
    """
    defmodule Sample do
      import Ecto.Query

      def run(query) do
        query
        |> where(role: ^:admin)
        |> or_where([u], u.name == ^"root")
        |> having([u], u.score > ^-1 and u.ratio < ^0.5)
        |> limit(^10)

        from u in User, where: u.active == ^true, select: u.id
      end
    end
    """
    |> to_source_file()
    |> run_check(EctoPinnedLiteral)
    |> assert_issues(6)
  end

  test "flags qualified Ecto.Query and aliased Query calls" do
    """
    defmodule Sample do
      alias Ecto.Query
      alias Ecto.Query, as: Q

      def run(query) do
        query
        |> Ecto.Query.where(role: ^:admin)
        |> Query.where([u], u.age > ^18)
        |> Q.order_by(^:inserted_at)
      end
    end
    """
    |> to_source_file()
    |> run_check(EctoPinnedLiteral)
    |> assert_issues(3)
  end

  test "flags pins in nested queries once" do
    """
    defmodule Sample do
      import Ecto.Query

      def run do
        from u in User,
          where: u.id in subquery(from p in Post, where: p.state == ^:published, select: p.user_id)
      end
    end
    """
    |> to_source_file()
    |> run_check(EctoPinnedLiteral)
    |> assert_issue(fn issue -> assert issue.trigger == "^" end)
  end

  test "allows pinned expressions, nil, and pins outside Ecto queries" do
    """
    defmodule Sample do
      import Ecto.Query

      def run(query, role, name) do
        query
        |> where(role: ^role)
        |> where(role: :admin)
        |> where([u], u.name == ^"\#{name}!")
        |> where([u], u.id == ^Enum.at([1], 0))
        |> where([u], u.module == ^MyModule)
        |> where([u], u.deleted_at == ^nil)

        case role do
          ^:admin -> true
          _ -> false
        end
      end
    end

    defmodule Unrelated do
      def run(query) do
        where(query, role: ^:admin)
      end
    end
    """
    |> to_source_file()
    |> run_check(EctoPinnedLiteral)
    |> refute_issues()
  end

  test "respects import Ecto.Query only and except options" do
    """
    defmodule OnlyFrom do
      import Ecto.Query, only: [from: 2]

      def run(query) do
        where(query, role: ^:admin)
      end
    end

    defmodule ExceptWhere do
      import Ecto.Query, except: [where: 2]

      def run(query) do
        where(query, role: ^:admin)
      end
    end
    """
    |> to_source_file()
    |> run_check(EctoPinnedLiteral)
    |> refute_issues()
  end
end
