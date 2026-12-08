defmodule CredoContrib.Check.UnsortedCallbackClauses do
  @moduledoc false

  use Credo.Check,
    base_priority: :normal,
    category: :readability,
    param_defaults: [functions: [:handle_call, :handle_event, :handle_info]],
    explanations: [
      check: """
      Clauses of message-handling callbacks are sorted by the message they
      match, so a handler is easy to find.

          # bad
          def handle_event("save", params, socket), do: ...
          def handle_event("delete", params, socket), do: ...

          # good
          def handle_event("delete", params, socket), do: ...
          def handle_event("save", params, socket), do: ...

      The sort key is the leading literal of the first argument: a string or
      atom, a tuple's leading atom, or a struct's module name. A clause whose
      first argument has no such literal (a catch-all variable, a tuple
      starting with a variable, …) is a boundary: the clauses on either side
      of it are sorted separately, since matching order may matter there.
      Clauses with equal keys may appear in any order.
      """,
      params: [
        functions: "Callbacks whose clauses must be sorted."
      ]
    ]

  alias CredoContrib.AST

  @doc false
  @impl Credo.Check
  def run(%SourceFile{} = source_file, params) do
    issue_meta = IssueMeta.for(source_file, params)
    functions = Params.get(params, :functions, __MODULE__)

    {_ast, issues} =
      source_file
      |> SourceFile.ast()
      |> Macro.prewalk([], &traverse(&1, &2, functions, issue_meta))

    Enum.sort_by(issues, & &1.line_no)
  end

  defp clause({:def, meta, [head, [_ | _]]}, functions) do
    case function_head(head) do
      {name, _meta, [first | _]} when is_atom(name) -> clause(name, first, meta, functions)
      _head -> nil
    end
  end

  defp clause(_statement, _functions) do
    nil
  end

  defp clause(name, first, meta, functions) do
    if name in functions do
      %{key: sort_key(first), meta: meta, name: name}
    end
  end

  defp function_head({:when, _meta, [head | _guards]}) do
    head
  end

  defp function_head(head) do
    head
  end

  defp sort_key(value)
       when is_binary(value) or (is_atom(value) and not is_boolean(value) and value != nil) do
    to_string(value)
  end

  defp sort_key({:=, _meta, [left, right]}) do
    sort_key(left) || sort_key(right)
  end

  defp sort_key({:%, _meta, [{:__aliases__, _, segments}, _fields]}) do
    Enum.map_join(segments, ".", &to_string/1)
  end

  defp sort_key({:{}, _meta, [first | _]}) do
    tag_key(first)
  end

  defp sort_key({first, _second}) do
    tag_key(first)
  end

  defp sort_key(_pattern) do
    nil
  end

  defp tag_key(tag) when is_atom(tag) and not is_boolean(tag) and tag != nil do
    Atom.to_string(tag)
  end

  defp tag_key(_tag) do
    nil
  end

  defp traverse({form, _meta, [_name, [do: body]]} = node, issues, functions, issue_meta)
       when form in [:defimpl, :defmodule] do
    clauses =
      body
      |> AST.statements()
      |> Enum.map(&clause(&1, functions))
      |> Enum.reject(&is_nil/1)

    new_issues =
      for [previous, current] <- Enum.chunk_every(clauses, 2, 1, :discard),
          previous.name == current.name,
          previous.key != nil and current.key != nil and current.key < previous.key do
        format_issue(issue_meta,
          line_no: current.meta[:line],
          message:
            "Sort `#{current.name}` clauses: #{inspect(current.key)} should come before #{inspect(previous.key)}.",
          trigger: Atom.to_string(current.name)
        )
      end

    {node, new_issues ++ issues}
  end

  defp traverse(node, issues, _functions, _issue_meta) do
    {node, issues}
  end
end
