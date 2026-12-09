defmodule CredoContrib.Check.EctoPinnedLiteral do
  @moduledoc false

  use Credo.Check,
    base_priority: :normal,
    category: :readability,
    explanations: [
      check: """
      Literal values can be used directly in Ecto queries, so pinning them with `^`
      is unnecessary.

          # bad
          User
          |> where(role: ^:admin)
          |> where([u], u.age > ^18)

          # good
          User
          |> where(role: :admin)
          |> where([u], u.age > 18)
      """
    ]

  alias CredoContrib.EctoQuery

  @query_functions [
    :distinct,
    :dynamic,
    :from,
    :group_by,
    :having,
    :join,
    :limit,
    :offset,
    :or_having,
    :or_where,
    :order_by,
    :select,
    :select_merge,
    :update,
    :where,
    :windows
  ]

  @doc false
  @impl Credo.Check
  def run(%SourceFile{} = source_file, params) do
    issue_meta = IssueMeta.for(source_file, params)

    source_file
    |> SourceFile.ast()
    |> EctoQuery.reduce_calls(@query_functions, [], fn _fun, _meta, args, issues ->
      check_query_call(args, issues, issue_meta)
    end)
    |> Enum.reverse()
  end

  # Nested query calls (e.g. a `from` inside `subquery/1`) are covered by this
  # traversal, so the arguments are skipped rather than walked again.
  defp check_query_call(args, issues, issue_meta) do
    {_args, issues} = Macro.prewalk(args, issues, &check_pin(&1, &2, issue_meta))
    {:skip, issues}
  end

  defp check_pin({:^, meta, [value]} = node, issues, issue_meta) do
    if literal?(value) do
      issue =
        format_issue(issue_meta,
          line_no: meta[:line],
          message: "Use the literal `#{Macro.to_string(value)}` directly instead of pinning it.",
          trigger: "^"
        )

      {node, [issue | issues]}
    else
      {node, issues}
    end
  end

  defp check_pin(node, issues, _issue_meta) do
    {node, issues}
  end

  # `nil` is excluded: Ecto rejects a bare `nil` in comparisons and keyword
  # filters, so rewriting `^nil` would not be a drop-in replacement.
  defp literal?(nil) do
    false
  end

  defp literal?(value)
       when is_atom(value) or is_binary(value) or is_integer(value) or is_float(value) do
    true
  end

  defp literal?({:-, _meta, [value]}) when is_integer(value) or is_float(value) do
    true
  end

  defp literal?(_other) do
    false
  end
end
