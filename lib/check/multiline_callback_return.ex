defmodule CredoContrib.Check.MultilineCallbackReturn do
  @moduledoc false

  use Credo.Check,
    base_priority: :normal,
    category: :readability,
    param_defaults: [
      callbacks: [
        :handle_async,
        :handle_call,
        :handle_cast,
        :handle_continue,
        :handle_event,
        :handle_info,
        :handle_params,
        :init,
        :mount,
        :on_mount,
        :update
      ],
      tags: [:cont, :halt, :noreply, :ok, :reply, :stop]
    ],
    explanations: [
      check: """
      Don't wrap a multi-line expression inside a callback's return tuple.
      Bind it first, then return the tuple.

          # bad
          def handle_event("save", params, socket) do
            {:noreply,
             assign(socket,
               form: to_form(params),
               saved?: true
             )}
          end

          # good
          def handle_event("save", params, socket) do
            socket = assign(socket, form: to_form(params), saved?: true)
            {:noreply, socket}
          end

      Only behaviour callbacks (`callbacks`) are checked, and only returned
      tuples tagged with a standard callback atom (`tags`), including through
      `if`, `case`, `cond`, `with`, `receive` and `try` branches. Multi-line
      data literals (maps, lists, structs, …) are fine.
      """,
      params: [
        callbacks: "Names of the callback functions whose returns are checked.",
        tags: "Leading atoms of the return tuples that are checked."
      ]
    ]

  alias CredoContrib.AST

  @branching [:case, :cond, :if, :receive, :try, :unless, :with]
  @data_forms [:%, :%{}, :&, :<<>>, :__aliases__, :__block__, :fn, :{}]

  @doc false
  @impl Credo.Check
  def run(%SourceFile{} = source_file, params) do
    issue_meta = IssueMeta.for(source_file, params)
    callbacks = Params.get(params, :callbacks, __MODULE__)
    tags = Params.get(params, :tags, __MODULE__)

    {_ast, tuples} =
      source_file
      |> AST.encoded()
      |> Macro.prewalk([], &collect_returns(&1, &2, callbacks))

    tuples
    |> Enum.filter(fn {_meta, [tag | elements]} ->
      tag?(tag, tags) and Enum.any?(elements, &multiline_expression?/1)
    end)
    |> Enum.uniq()
    |> Enum.sort_by(fn {meta, _elements} -> meta[:line] end)
    |> Enum.map(fn {meta, _elements} ->
      format_issue(issue_meta,
        column: meta[:column],
        line_no: meta[:line],
        message: "Bind the multi-line expression to a variable before returning it in a tuple.",
        trigger: "{"
      )
    end)
  end

  # `do`/`else`/`after` hold a body; `rescue`/`catch` and `case`-style `do` hold `->` clauses
  defp block_returns({_key, [{:->, _, _} | _] = clauses}) do
    Enum.flat_map(clauses, fn {:->, _meta, [_patterns, body]} -> returns(body) end)
  end

  defp block_returns({_key, body}) do
    returns(body)
  end

  defp block_returns(_entry) do
    []
  end

  defp callback_name({:when, _meta, [head | _guards]}) do
    callback_name(head)
  end

  defp callback_name({name, _meta, args}) when is_atom(name) and is_list(args) do
    name
  end

  defp callback_name(_head) do
    nil
  end

  defp collect_returns({form, _meta, [head, [_ | _] = blocks]} = node, tuples, callbacks)
       when form in [:def, :defp] do
    if callback_name(head) in callbacks do
      {node, Enum.flat_map(blocks, &block_returns/1) ++ tuples}
    else
      {node, tuples}
    end
  end

  defp collect_returns(node, tuples, _callbacks) do
    {node, tuples}
  end

  defp expression?({{:., _, _}, _meta, args}) when is_list(args) do
    true
  end

  defp expression?({form, _meta, args}) when is_atom(form) and is_list(args) do
    form not in @data_forms and not (form |> Atom.to_string() |> String.starts_with?("sigil_"))
  end

  defp expression?(_element) do
    false
  end

  defp multiline_expression?(element) do
    if expression?(element) do
      {first, last} = AST.line_range(element)
      last > first
    else
      false
    end
  end

  defp returns({:__block__, meta, [{left, right}]}) do
    [{meta, [left, right]}]
  end

  defp returns({:__block__, _meta, [_, _ | _] = statements}) do
    returns(List.last(statements))
  end

  defp returns({:{}, meta, elements}) do
    [{meta, elements}]
  end

  defp returns({form, _meta, args}) when form in @branching and is_list(args) do
    case List.last(args) do
      [_ | _] = blocks -> Enum.flat_map(blocks, &block_returns/1)
      _args -> []
    end
  end

  defp returns(_expression) do
    []
  end

  defp tag?({:__block__, _meta, [tag]}, tags) when is_atom(tag) do
    tag in tags
  end

  defp tag?(_element, _tags) do
    false
  end
end
