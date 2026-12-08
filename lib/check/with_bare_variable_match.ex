defmodule CredoContrib.Check.WithBareVariableMatch do
  @moduledoc false

  use Credo.Check,
    base_priority: :high,
    category: :readability,
    explanations: [
      check: """
      A bare variable on the left of `<-` in `with` always matches, so the
      arrow wrongly suggests the clause can fall through to `else`. Bind it
      with `=` instead.

          # bad
          with {:ok, user} <- fetch_user(id),
               name <- display_name(user) do
            ...
          end

          # good
          with {:ok, user} <- fetch_user(id),
               name = display_name(user) do
            ...
          end
      """
    ]

  @doc false
  @impl Credo.Check
  def run(%SourceFile{} = source_file, params) do
    issue_meta = IssueMeta.for(source_file, params)

    {_ast, issues} =
      source_file
      |> SourceFile.ast()
      |> Macro.prewalk([], &traverse(&1, &2, issue_meta))

    Enum.reverse(issues)
  end

  defp traverse({:with, _meta, clauses} = node, issues, issue_meta) when is_list(clauses) do
    new_issues =
      for {:<-, meta, [{name, _var_meta, context}, _expression]} <- clauses,
          is_atom(name) and is_atom(context) do
        format_issue(issue_meta,
          line_no: meta[:line],
          message: "`#{name} <- …` always matches; use `#{name} = …` in `with`.",
          trigger: "<-"
        )
      end

    {node, Enum.reverse(new_issues, issues)}
  end

  defp traverse(node, issues, _issue_meta) do
    {node, issues}
  end
end
