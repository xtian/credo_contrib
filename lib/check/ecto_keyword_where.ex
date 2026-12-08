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

  @query_functions [:where, :or_where, :having, :or_having]

  @doc false
  @impl Credo.Check
  def run(%SourceFile{} = source_file, params) do
    issue_meta = IssueMeta.for(source_file, params)
    state = walk(SourceFile.ast(source_file), new_state(issue_meta))
    Enum.reverse(state.issues)
  end

  defp new_state(issue_meta) do
    %{
      aliases: MapSet.new([[:Ecto, :Query]]),
      imported: MapSet.new(),
      issue_meta: issue_meta,
      issues: []
    }
  end

  defp walk({:defmodule, _meta, [_alias, [do: body]]}, state) do
    module_state = walk(body, new_state(state.issue_meta))
    %{state | issues: module_state.issues ++ state.issues}
  end

  defp walk({:import, _meta, [{:__aliases__, _, [:Ecto, :Query]} | opts]}, state) do
    %{state | imported: apply_import_opts(state.imported, opts)}
  end

  defp walk({:use, _meta, [{:__aliases__, _, [:Ecto, :Query]} | _opts]}, state) do
    %{state | imported: MapSet.union(state.imported, MapSet.new(@query_functions))}
  end

  defp walk({:alias, _meta, [{:__aliases__, _, [:Ecto, :Query]} | opts]}, state) do
    alias_parts =
      case opts do
        [[as: {:__aliases__, _, parts}]] -> parts
        _ -> [:Query]
      end

    %{state | aliases: MapSet.put(state.aliases, alias_parts)}
  end

  defp walk(
         {:alias, _meta, [{{:., _, [{:__aliases__, _, [:Ecto]}, :{}]}, _, sub_aliases}]},
         state
       ) do
    if Enum.any?(sub_aliases, &match?({:__aliases__, _, [:Query]}, &1)) do
      %{state | aliases: MapSet.put(state.aliases, [:Query])}
    else
      state
    end
  end

  defp walk({:__block__, _meta, statements}, state) when is_list(statements) do
    Enum.reduce(statements, state, &walk/2)
  end

  defp walk({form, meta, args} = node, state) when is_list(args) do
    state = maybe_add_issue(node, form, meta, args, state)
    Enum.reduce(args, state, &walk/2)
  end

  defp walk({left, right}, state) do
    state = walk(left, state)
    walk(right, state)
  end

  defp walk(list, state) when is_list(list) do
    Enum.reduce(list, state, &walk/2)
  end

  defp walk(_other, state) do
    state
  end

  defp apply_import_opts(imported, [opts]) when is_list(opts) do
    cond do
      only = Keyword.get(opts, :only) ->
        selected = for {fun, arity} <- only, fun in @query_functions and arity in [2, 3], do: fun
        MapSet.union(imported, MapSet.new(selected))

      except = Keyword.get(opts, :except) ->
        excluded =
          for {fun, arity} <- except, fun in @query_functions and arity in [2, 3], do: fun

        MapSet.union(imported, MapSet.new(@query_functions -- excluded))

      true ->
        MapSet.union(imported, MapSet.new(@query_functions))
    end
  end

  defp apply_import_opts(imported, _opts) do
    MapSet.union(imported, MapSet.new(@query_functions))
  end

  defp maybe_add_issue(_node, fun, meta, args, state) when is_atom(fun) do
    if MapSet.member?(state.imported, fun) do
      check_query_call(fun, meta, args, state)
    else
      state
    end
  end

  defp maybe_add_issue(_node, {:., _, [{:__aliases__, _, mod_parts}, fun]}, meta, args, state)
       when fun in @query_functions do
    if MapSet.member?(state.aliases, mod_parts) do
      check_query_call(fun, meta, args, state)
    else
      state
    end
  end

  defp maybe_add_issue(_node, _form, _meta, _args, state) do
    state
  end

  defp check_query_call(fun, meta, args, state) do
    if simple_binding_equality?(args) do
      issue =
        format_issue(state.issue_meta,
          line_no: meta[:line],
          message:
            "Use keyword-list `#{fun}(field: value)` instead of explicit binding equality.",
          trigger: Atom.to_string(fun)
        )

      %{state | issues: [issue | state.issues]}
    else
      state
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
