defmodule CredoContrib.Check.EctoKeywordWhereTest do
  use Credo.Test.Case, async: true

  alias CredoContrib.Check.EctoKeywordWhere

  test "flags explicit-binding simple equality in where and having" do
    """
    defmodule Sample do
      import Ecto.Query

      def by_user(query, user_id) do
        query
        |> where([s], s.user_id == ^user_id)
        |> or_where([s], s.role == "admin")
        |> having([s], s.active == true and s.score == -1)

        where(query, [s], ^user_id == s.user_id)
      end
    end
    """
    |> to_source_file()
    |> run_check(EctoKeywordWhere)
    |> assert_issues(4)
  end

  test "flags qualified Ecto.Query and aliased Query calls" do
    """
    defmodule Sample do
      alias Ecto.Query
      alias Ecto.Query, as: Q

      def by_user(query, user_id) do
        query
        |> Ecto.Query.where([s], s.user_id == ^user_id)
        |> Query.where([s], s.active == true)
        |> Q.having([s], s.count == 0)
      end
    end
    """
    |> to_source_file()
    |> run_check(EctoKeywordWhere)
    |> assert_issues(3)
  end

  test "allows keyword form, non-equality predicates, joins, and non-Ecto where" do
    """
    defmodule Sample do
      import Ecto.Query

      def queries(query, user_id) do
        query
        |> where(user_id: ^user_id)
        |> where([s], s.age > 18)
        |> where([s], s.user_id == ^user_id or s.active == true)
        |> where([s], s.user_id == ^user_id and s.age > 18)
        |> where([s], s.created_by_id == s.updated_by_id)
        |> where([s], s.deleted_at == nil)
        |> where([s], s.inserted_at == fragment("now()"))
        |> where([s], s.id == type(^user_id, :binary_id))
        |> where([_u, p], p.user_id == ^user_id)
        |> where([posts: p], p.user_id == ^user_id)
        |> where([..., p], p.user_id == ^user_id)
      end
    end

    defmodule Unrelated do
      def run(query, user_id) do
        where(query, [s], s.user_id == ^user_id)
      end
    end
    """
    |> to_source_file()
    |> run_check(EctoKeywordWhere)
    |> refute_issues()
  end

  test "respects import Ecto.Query only and except options" do
    """
    defmodule OnlyFrom do
      import Ecto.Query, only: [from: 2]

      def run(query, user_id) do
        where(query, [s], s.user_id == ^user_id)
      end
    end

    defmodule ExceptWhere do
      import Ecto.Query, except: [where: 3]

      def run(query, user_id) do
        where(query, [s], s.user_id == ^user_id)
      end
    end
    """
    |> to_source_file()
    |> run_check(EctoKeywordWhere)
    |> refute_issues()
  end
end
