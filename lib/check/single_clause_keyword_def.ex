defmodule CredoContrib.Check.SingleClauseKeywordDef do
  @moduledoc false

  use Credo.Check,
    base_priority: :normal,
    category: :readability,
    explanations: [
      check: """
      Single-clause functions use a `do ... end` block. Keyword-form `do:` is
      reserved for functions with several clauses.

          # bad
          def start_link(opts), do: GenServer.start_link(__MODULE__, opts)

          # good
          def start_link(opts) do
            GenServer.start_link(__MODULE__, opts)
          end

          # fine
          def empty?([]), do: true
          def empty?(_list), do: false
      """
    ]

  alias CredoContrib.AST

  @definitions [:def, :defmacro, :defmacrop, :defp]
  @modules [:defimpl, :defmodule]

  @doc false
  @impl Credo.Check
  def run(%SourceFile{} = source_file, params) do
    issue_meta = IssueMeta.for(source_file, params)

    {_ast, issues} =
      source_file
      |> SourceFile.ast()
      |> Macro.prewalk([], &traverse(&1, &2, issue_meta))

    Enum.sort_by(issues, & &1.line_no)
  end

  defp traverse({form, _meta, [_name, [do: body]]} = node, issues, issue_meta)
       when form in @modules do
    clauses =
      for {form, meta, [head, [_ | _]]} <- AST.statements(body),
          form in @definitions,
          key <- head |> function_key() |> List.wrap(),
          do: {key, form, meta}

    counts = Enum.frequencies_by(clauses, &elem(&1, 0))

    new_issues =
      for {key, form, meta} <- clauses, counts[key] == 1, !meta[:do] do
        format_issue(issue_meta,
          line_no: meta[:line],
          message: "Use a `do ... end` block for a single-clause function.",
          trigger: Atom.to_string(form)
        )
      end

    {node, new_issues ++ issues}
  end

  defp traverse(node, issues, _issue_meta) do
    {node, issues}
  end

  defp function_key({:when, _meta, [head | _guards]}) do
    function_key(head)
  end

  defp function_key({name, _meta, args}) when is_atom(name) and name != :unquote do
    {name, length(List.wrap(args))}
  end

  defp function_key(_head) do
    nil
  end
end
