defmodule CredoContrib.Check.MultilineKeywordBlock do
  @moduledoc false

  use Credo.Check,
    base_priority: :high,
    category: :readability,
    explanations: [
      check: """
      Keyword-form `do:` is for constructs that fit on one line.

      An `if`/`unless` whose keyword form spans several lines should use a
      `do ... end` block:

          # bad
          if valid?,
            do: save(changeset),
            else: {:error, changeset}

          # good
          if valid? do
            save(changeset)
          else
            {:error, changeset}
          end

      A function definition must not start a line with `do:`:

          # bad
          def name(%{first: first, last: last}),
            do: "\#{first} \#{last}"

          # good
          def name(%{first: first, last: last}) do
            "\#{first} \#{last}"
          end
      """
    ]

  alias CredoContrib.AST

  @conditionals [:if, :unless]
  @definitions [:def, :defmacro, :defmacrop, :defp]

  @doc false
  @impl Credo.Check
  def run(%SourceFile{} = source_file, params) do
    issue_meta = IssueMeta.for(source_file, params)
    lines = source_file |> SourceFile.lines() |> Map.new()

    {_ast, issues} =
      source_file
      |> AST.encoded()
      |> Macro.prewalk([], &traverse(&1, &2, issue_meta, lines))

    Enum.reverse(issues)
  end

  defp traverse(
         {form, meta, [_condition, [{do_key, _body} | _]]} = node,
         issues,
         issue_meta,
         _lines
       )
       when form in @conditionals do
    {first, last} = AST.line_range(node)

    if keyword_key?(do_key) and last > first do
      issue =
        format_issue(issue_meta,
          line_no: meta[:line],
          message: "Use a `do ... end` block for a multi-line `#{form}`.",
          trigger: Atom.to_string(form)
        )

      {node, [issue | issues]}
    else
      {node, issues}
    end
  end

  defp traverse(
         {form, meta, [_head, [{{:__block__, key_meta, [:do]} = do_key, _body} | _]]} = node,
         issues,
         issue_meta,
         lines
       )
       when form in @definitions do
    if keyword_key?(do_key) and key_meta[:line] > meta[:line] and
         lines[key_meta[:line]] |> String.trim_leading() |> String.starts_with?("do:") do
      issue =
        format_issue(issue_meta,
          line_no: meta[:line],
          message: "Use a `do ... end` block instead of `do:` on its own line.",
          trigger: Atom.to_string(form)
        )

      {node, [issue | issues]}
    else
      {node, issues}
    end
  end

  defp traverse(node, issues, _issue_meta, _lines) do
    {node, issues}
  end

  defp keyword_key?({:__block__, meta, [:do]}) do
    meta[:format] == :keyword
  end

  defp keyword_key?(_key) do
    false
  end
end
