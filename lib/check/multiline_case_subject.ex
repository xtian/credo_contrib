defmodule CredoContrib.Check.MultilineCaseSubject do
  @moduledoc false

  use Credo.Check,
    base_priority: :normal,
    category: :readability,
    explanations: [
      check: """
      Don't put a multi-line expression between `case` and `do`. Bind it first.

          # bad
          case Repo.get_by(User,
                 email: email,
                 confirmed: true
               ) do
            ...
          end

          # good
          user = Repo.get_by(User, email: email, confirmed: true)

          case user do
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

  defp traverse({:case, meta, [_subject, _block]} = node, issues, issue_meta) do
    if (meta[:do][:line] || 0) > meta[:line] do
      issue =
        format_issue(issue_meta,
          line_no: meta[:line],
          message: "Bind the multi-line `case` subject to a variable first.",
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
end
