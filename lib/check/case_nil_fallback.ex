defmodule CredoContrib.Check.CaseNilFallback do
  @moduledoc false

  use Credo.Check,
    base_priority: :normal,
    category: :readability,
    explanations: [
      check: """
      A `case` with a single meaningful clause whose bindings are unused in its
      body and a `_ -> nil` catch-all reads better as `if match?(pattern, expr)`.

          # bad
          case authorize(user, action) do
            {:allow, _} -> run(action)
            _ -> nil
          end

          # good
          if match?({:allow, _}, authorize(user, action)) do
            run(action)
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
    if nil_fallback?(List.last(args)) do
      issue =
        format_issue(issue_meta,
          line_no: meta[:line],
          message:
            "Use `if match?(pattern, expr)` instead of `case` with an unused match and `_ -> nil`.",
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

  defp nil_fallback?(do: [{:->, _, [[pattern], body]}, {:->, _, [[fallback], nil]}]) do
    catch_all?(fallback) and not wildcard?(pattern) and bindings_unused?(pattern, body)
  end

  defp nil_fallback?(_block) do
    false
  end

  defp catch_all?({name, _meta, context}) when is_atom(name) and is_atom(context) do
    true
  end

  defp catch_all?(_pattern) do
    false
  end

  defp wildcard?({name, _meta, context}) when is_atom(name) and is_atom(context) do
    name |> Atom.to_string() |> String.starts_with?("_")
  end

  defp wildcard?(_pattern) do
    false
  end

  defp bindings_unused?(pattern, body) do
    bound = bound_vars(pattern)

    if MapSet.size(bound) == 0 do
      true
    else
      MapSet.disjoint?(bound, referenced_vars(body))
    end
  end

  defp bound_vars({:when, _meta, [pattern, _guard]}) do
    bound_vars(pattern)
  end

  defp bound_vars(pattern) do
    {_ast, vars} = Macro.prewalk(pattern, MapSet.new(), &collect_bound_var/2)
    vars
  end

  defp collect_bound_var({:^, _meta, _args}, acc) do
    {nil, acc}
  end

  defp collect_bound_var({name, _meta, context} = node, acc)
       when is_atom(name) and is_atom(context) do
    if name |> Atom.to_string() |> String.starts_with?("_") do
      {node, acc}
    else
      {node, MapSet.put(acc, name)}
    end
  end

  defp collect_bound_var(node, acc) do
    {node, acc}
  end

  defp referenced_vars(body) do
    {_ast, vars} = Macro.prewalk(body, MapSet.new(), &collect_referenced_var/2)
    vars
  end

  defp collect_referenced_var({name, _meta, context} = node, acc)
       when is_atom(name) and is_atom(context) do
    {node, MapSet.put(acc, name)}
  end

  defp collect_referenced_var(node, acc) do
    {node, acc}
  end
end
