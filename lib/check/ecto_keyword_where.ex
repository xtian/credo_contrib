defmodule CredoContrib.Check.EctoKeywordWhere do
  @moduledoc false

  use Credo.Check,
    base_priority: :normal,
    category: :readability,
    explanations: [
      check: """
      Prefer the keyword-list form of Ecto `where`/`having` when every predicate
      is a simple equality check on a single binding.

          # bad
          User
          |> where([u], u.account_id == ^account_id)

          # good
          User
          |> where(account_id: ^account_id)
      """
    ]

  alias CredoContrib.EctoQuery

  @query_functions [:where, :or_where, :having, :or_having]

  @doc false
  @impl Credo.Check
  def run(%SourceFile{} = source_file, params) do
    issue_meta = IssueMeta.for(source_file, params)

    source_file
    |> SourceFile.ast()
    |> EctoQuery.reduce_calls(@query_functions, [], &check_query_call(&1, &2, &3, &4, issue_meta))
    |> Enum.reverse()
  end

  defp check_query_call(fun, meta, args, issues, issue_meta) do
    if simple_binding_equality?(args) do
      issue =
        format_issue(issue_meta,
          line_no: meta[:line],
          message:
            "Use keyword-list `#{fun}(field: value)` instead of explicit binding equality.",
          trigger: Atom.to_string(fun)
        )

      {:cont, [issue | issues]}
    else
      {:cont, issues}
    end
  end

  defp simple_binding_equality?([[{binding, _meta, context}], expr])
       when is_atom(binding) and is_atom(context) do
    simple_equality_expr?(expr, binding, context)
  end

  defp simple_binding_equality?([_query, [{binding, _meta, context}], expr])
       when is_atom(binding) and is_atom(context) do
    simple_equality_expr?(expr, binding, context)
  end

  defp simple_binding_equality?(_args) do
    false
  end

  defp simple_equality_expr?({:and, _meta, [left, right]}, binding, context) do
    simple_equality_expr?(left, binding, context) and
      simple_equality_expr?(right, binding, context)
  end

  defp simple_equality_expr?({:==, _meta, [left, right]}, binding, context) do
    (field_access?(left, binding, context) and keyword_value?(right)) or
      (field_access?(right, binding, context) and keyword_value?(left))
  end

  defp simple_equality_expr?(_expr, _binding, _context) do
    false
  end

  defp field_access?(
         {{:., _dot_meta, [{var, _var_meta, var_ctx}, field]}, _meta, []},
         binding,
         context
       ) do
    var == binding and var_ctx == context and is_atom(field)
  end

  defp field_access?(_expr, _binding, _context) do
    false
  end

  defp keyword_value?({:^, _meta, [_expr]}) do
    true
  end

  defp keyword_value?(nil) do
    false
  end

  defp keyword_value?(value)
       when is_atom(value) or is_binary(value) or is_integer(value) or is_float(value) do
    true
  end

  defp keyword_value?({:-, _meta, [value]}) when is_integer(value) or is_float(value) do
    true
  end

  defp keyword_value?(_other) do
    false
  end
end
