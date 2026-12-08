defmodule CredoContrib.Check.CaseOnNilBinding do
  @moduledoc false

  use Credo.Check,
    base_priority: :normal,
    category: :readability,
    explanations: [
      check: """
      A `case` that only distinguishes `nil` from a bound value reads better
      as `if` with a match in the condition.

          # bad
          case Map.get(params, "id") do
            nil -> :none
            id -> load(id)
          end

          # good
          if id = Map.get(params, "id") do
            load(id)
          else
            :none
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

  defp traverse({:case, meta, args} = node, issues, issue_meta) when is_list(args) do
    if nil_and_binding?(List.last(args)) do
      issue =
        format_issue(issue_meta,
          line_no: meta[:line],
          message: "Use `if binding = …` instead of `case` matching `nil` and a single binding.",
          trigger: "case"
        )

      {node, [issue | issues]}
    else
      {node, issues}
    end
  end

  defp traverse(node, issues, _issue_meta) do
    {node, issues}
  end

  defp binding?({name, _meta, context}) when is_atom(name) and is_atom(context) do
    not (name |> Atom.to_string() |> String.starts_with?("_"))
  end

  defp binding?(_pattern) do
    false
  end

  defp nil_and_binding?(do: [{:->, _, [[first], _]}, {:->, _, [[second], _]}]) do
    (first == nil and binding?(second)) or (second == nil and binding?(first))
  end

  defp nil_and_binding?(_block) do
    false
  end
end
