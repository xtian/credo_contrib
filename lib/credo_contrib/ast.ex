defmodule CredoContrib.AST do
  @moduledoc false

  alias Credo.SourceFile

  @heredoc_delimiters [~S("""), "'''"]

  @doc """
  Parses `source_file` with every literal wrapped in `:__block__`, so 2-tuples,
  lists and keyword keys carry line metadata (and keyword keys `format: :keyword`).
  """
  def encoded(%SourceFile{} = source_file) do
    opts = [
      columns: true,
      emit_warnings: false,
      literal_encoder: &{:ok, {:__block__, &2, [&1]}},
      token_metadata: true
    ]

    source = SourceFile.source(source_file)

    case Code.string_to_quoted(source, opts) do
      {:ok, ast} -> ast
      {:error, _} -> {:__block__, [], []}
    end
  end

  @doc "Returns the first and last source lines `ast` occupies."
  def line_range(ast) do
    {_ast, range} = Macro.prewalk(ast, {nil, 0}, &collect_lines/2)
    range
  end

  @doc "Returns the statements at the top level of a `do` body."
  def statements({:__block__, _meta, statements}) when is_list(statements) do
    statements
  end

  def statements(nil) do
    []
  end

  def statements(statement) do
    [statement]
  end

  defp collect_lines({_form, meta, args} = node, {first, last}) when is_list(meta) do
    lines =
      Enum.reject(
        [
          meta[:line],
          meta[:closing][:line],
          meta[:end][:line],
          meta[:end_of_expression][:line],
          heredoc_end(meta, args)
        ],
        &is_nil/1
      )

    if lines == [] do
      {node, {first, last}}
    else
      {node, {min(first || hd(lines), Enum.min(lines)), max(last, Enum.max(lines))}}
    end
  end

  defp collect_lines(node, acc) do
    {node, acc}
  end

  defp heredoc_end(meta, args) do
    if meta[:line] && meta[:delimiter] in @heredoc_delimiters do
      newlines = args |> heredoc_text() |> String.split("\n") |> length()
      meta[:line] + newlines
    end
  end

  defp heredoc_text([text]) when is_binary(text) do
    text
  end

  defp heredoc_text([{:<<>>, _meta, parts} | _modifiers]) do
    Enum.map_join(parts, &if(is_binary(&1), do: &1, else: ""))
  end

  defp heredoc_text(parts) when is_list(parts) do
    Enum.map_join(parts, &if(is_binary(&1), do: &1, else: ""))
  end

  defp heredoc_text(_args) do
    ""
  end
end
