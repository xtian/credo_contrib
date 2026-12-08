defmodule CredoContrib.Check.CallbackOrder do
  @moduledoc false

  use Credo.Check,
    base_priority: :normal,
    category: :readability,
    param_defaults: [
      genserver_modules: [GenServer],
      live_view_modules: [Phoenix.LiveView],
      screen_modules: [Mob.Screen]
    ],
    explanations: [
      check: """
      Callback modules group their functions in a conventional order:

      - GenServer: `start_link`, `init`, `handle_continue`, public API,
        `handle_call`/`handle_cast`/`handle_info`
      - LiveView: `mount`, `handle_params`, `handle_event`, `handle_info`,
        `render`
      - Mob.Screen: `mount`, `render`, `handle_info`, `terminate`

      Other functions (private helpers, `terminate`/`code_change` in a
      GenServer, `handle_async` in a LiveView, …) may go anywhere.

      A module counts as a LiveView when it uses one of `live_view_modules`
      or calls `use SomeWeb, :*live_view`.
      """,
      params: [
        genserver_modules: "Modules whose `use` marks a GenServer.",
        live_view_modules: "Modules whose `use` marks a LiveView.",
        screen_modules: "Modules whose `use` marks a Mob screen."
      ]
    ]

  alias CredoContrib.AST

  @genserver_ranks %{
    child_spec: 0,
    handle_call: 4,
    handle_cast: 4,
    handle_continue: 2,
    handle_info: 4,
    init: 1,
    start_link: 0
  }
  @live_view_ranks %{handle_event: 2, handle_info: 3, handle_params: 1, mount: 0, render: 4}
  @screen_ranks %{handle_info: 2, mount: 0, render: 1, terminate: 3}
  @unranked_genserver_callbacks [:code_change, :format_status, :terminate]

  @doc false
  @impl Credo.Check
  def run(%SourceFile{} = source_file, params) do
    issue_meta = IssueMeta.for(source_file, params)

    kinds = %{
      genserver: module_names(Params.get(params, :genserver_modules, __MODULE__)),
      live_view: module_names(Params.get(params, :live_view_modules, __MODULE__)),
      screen: module_names(Params.get(params, :screen_modules, __MODULE__))
    }

    {_ast, issues} =
      source_file
      |> SourceFile.ast()
      |> Macro.prewalk([], &traverse(&1, &2, kinds, issue_meta))

    Enum.sort_by(issues, & &1.line_no)
  end

  defp definitions(statements) do
    for {:def, meta, [head | _]} <- statements,
        {name, _meta, _args} <- [function_head(head)],
        is_atom(name),
        do: {name, meta}
  end

  defp function_head({:when, _meta, [head | _guards]}) do
    head
  end

  defp function_head(head) do
    head
  end

  defp kind_of(statements, kinds) do
    Enum.find_value(statements, fn
      {:use, _meta, [{:__aliases__, _, segments} | opts]} ->
        name = Enum.map_join(segments, ".", &to_string/1)
        live_view_flavor? = match?([atom] when is_atom(atom), opts) and live_view_flavor?(opts)

        cond do
          name in kinds.genserver -> :genserver
          name in kinds.live_view or live_view_flavor? -> :live_view
          name in kinds.screen -> :screen
          true -> nil
        end

      _statement ->
        nil
    end)
  end

  defp live_view_flavor?([flavor]) do
    flavor |> Atom.to_string() |> String.ends_with?("live_view")
  end

  defp module_names(modules) do
    Enum.map(modules, &inspect/1)
  end

  defp out_of_order(definitions, ranks) do
    {_seen, issues} =
      Enum.reduce(definitions, {nil, []}, fn {name, meta}, {latest, issues} ->
        rank = ranks.(name)

        cond do
          !rank -> {latest, issues}
          !latest or rank >= elem(latest, 0) -> {{rank, name}, issues}
          true -> {latest, [{name, elem(latest, 1), meta} | issues]}
        end
      end)

    issues |> Enum.reverse() |> Enum.uniq_by(&elem(&1, 0))
  end

  defp ranks(:genserver) do
    fn name ->
      cond do
        Map.has_key?(@genserver_ranks, name) -> @genserver_ranks[name]
        name in @unranked_genserver_callbacks -> nil
        true -> 3
      end
    end
  end

  defp ranks(:live_view) do
    &@live_view_ranks[&1]
  end

  defp ranks(:screen) do
    &@screen_ranks[&1]
  end

  defp traverse({form, _meta, [_name, [do: body]]} = node, issues, kinds, issue_meta)
       when form in [:defimpl, :defmodule] do
    statements = AST.statements(body)

    if kind = kind_of(statements, kinds) do
      new_issues =
        for {name, later, meta} <- out_of_order(definitions(statements), ranks(kind)) do
          format_issue(issue_meta,
            line_no: meta[:line],
            message: "`#{name}` should come before `#{later}`.",
            trigger: Atom.to_string(name)
          )
        end

      {node, new_issues ++ issues}
    else
      {node, issues}
    end
  end

  defp traverse(node, issues, _kinds, _issue_meta) do
    {node, issues}
  end
end
