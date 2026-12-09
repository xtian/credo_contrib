defmodule CredoContrib.EctoQuery do
  @moduledoc false

  @doc """
  Reduces over every call in `ast` to one of the `Ecto.Query` `functions`, whether
  imported (`where(...)`) or qualified (`Ecto.Query.where(...)`, `Query.where(...)`).

  `fun` receives the function name, call metadata, arguments and accumulator, and
  returns `{:cont, acc}` to keep walking into the arguments or `{:skip, acc}` to
  stop there. Imports and aliases are tracked per `defmodule`.
  """
  def reduce_calls(ast, functions, acc, fun) do
    state = %{functions: functions, fun: fun, acc: acc}
    walk(ast, new_scope(state)).acc
  end

  defp new_scope(state) do
    Map.merge(state, %{aliases: MapSet.new([[:Ecto, :Query]]), imported: MapSet.new()})
  end

  defp walk({:defmodule, _meta, [_alias, [do: body]]}, state) do
    %{state | acc: walk(body, new_scope(state)).acc}
  end

  defp walk({:import, _meta, [{:__aliases__, _, [:Ecto, :Query]} | opts]}, state) do
    %{state | imported: MapSet.union(state.imported, imported(state.functions, opts))}
  end

  defp walk({:use, _meta, [{:__aliases__, _, [:Ecto, :Query]} | _opts]}, state) do
    %{state | imported: MapSet.union(state.imported, MapSet.new(state.functions))}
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

  defp walk({form, meta, args}, state) when is_list(args) do
    if name = query_function(form, state) do
      case state.fun.(name, meta, args, state.acc) do
        {:cont, acc} -> Enum.reduce(args, %{state | acc: acc}, &walk/2)
        {:skip, acc} -> %{state | acc: acc}
      end
    else
      Enum.reduce(args, state, &walk/2)
    end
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

  defp imported(functions, [opts]) when is_list(opts) do
    cond do
      only = Keyword.get(opts, :only) ->
        MapSet.new(for {fun, _arity} <- only, fun in functions, do: fun)

      except = Keyword.get(opts, :except) ->
        excluded = for {fun, _arity} <- except, do: fun
        MapSet.new(functions -- excluded)

      true ->
        MapSet.new(functions)
    end
  end

  defp imported(functions, _opts) do
    MapSet.new(functions)
  end

  defp query_function(name, state) when is_atom(name) do
    if MapSet.member?(state.imported, name), do: name
  end

  defp query_function({:., _, [{:__aliases__, _, mod_parts}, name]}, state)
       when is_atom(name) do
    if name in state.functions and MapSet.member?(state.aliases, mod_parts), do: name
  end

  defp query_function(_form, _state) do
    nil
  end
end
