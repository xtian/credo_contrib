defmodule CredoContrib.Check.MultilineCallbackReturnTest do
  use Credo.Test.Case, async: true

  alias CredoContrib.Check.MultilineCallbackReturn

  test "flags multi-line expressions in callback return tuples" do
    """
    defmodule Sample do
      def handle_event("save", params, socket) do
        {:noreply,
         assign(socket,
           form: to_form(params),
           saved?: true
         )}
      end

      def handle_call(:get, _from, state) when is_map(state) do
        if state.ready? do
          {:reply, :ok,
           state
           |> Map.put(:a, 1)
           |> Map.put(:b, 2)}
        else
          {:reply, :error, state}
        end
      end

      def on_mount(:default, _params, _session, socket) do
        {:cont,
         socket
         |> assign(:a, 1)
         |> assign(:b, 2)}
      end
    end
    """
    |> to_source_file()
    |> run_check(MultilineCallbackReturn)
    |> assert_issues(fn issues ->
      assert Enum.map(issues, & &1.line_no) == [3, 12, 22]
    end)
  end

  test "allows other functions, other tags, data literals and one-line calls" do
    """
    defmodule Sample do
      def build(attrs) do
        {:ok,
         struct!(Thing,
           a: attrs.a
         )}
      end

      def handle_info(:load, socket) do
        task = fn _ ->
          {:ok,
           load(
             1
           )}
        end

        send(self(), {:loaded, load(
          2
        )})

        {:noreply, assign(socket, task: task)}
      end

      def mount(_params, _session, socket) do
        {:ok,
         %{
           a: 1
         }}
      end

      def handle_call(:get, _from, state) do
        {:custom,
         compute(
           state
         )}
      end
    end
    """
    |> to_source_file()
    |> run_check(MultilineCallbackReturn)
    |> refute_issues()
  end

  test "uses the configured callbacks and tags" do
    """
    defmodule Sample do
      def run(state) do
        {:done,
         compute(
           state
         )}
      end
    end
    """
    |> to_source_file()
    |> run_check(MultilineCallbackReturn, callbacks: [:run], tags: [:done])
    |> assert_issue(&assert(&1.line_no == 3))
  end
end
