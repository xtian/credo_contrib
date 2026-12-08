defmodule CredoContrib.Check.CallbackOrderTest do
  use Credo.Test.Case, async: true

  alias CredoContrib.Check.CallbackOrder

  test "flags GenServer callbacks out of order" do
    """
    defmodule Sample do
      use GenServer

      def fetch(pid), do: GenServer.call(pid, :fetch)
      def start_link(opts), do: GenServer.start_link(__MODULE__, opts)
      def init(opts), do: {:ok, opts}
      def handle_call(:fetch, _from, state), do: {:reply, state, state}
      def handle_continue(:load, state), do: {:noreply, state}
      def terminate(_reason, _state), do: :ok
    end
    """
    |> to_source_file()
    |> run_check(CallbackOrder)
    |> assert_issues(fn issues ->
      assert Enum.map(issues, &{&1.line_no, &1.message}) == [
               {5, "`start_link` should come before `fetch`."},
               {6, "`init` should come before `fetch`."},
               {8, "`handle_continue` should come before `handle_call`."}
             ]
    end)
  end

  test "flags LiveView callbacks out of order, including web-module flavors" do
    """
    defmodule SampleLive do
      use SampleWeb, :internal_live_view

      def render(assigns), do: ~H""
      def mount(_params, _session, socket), do: {:ok, socket}
      def handle_info(:tick, socket), do: {:noreply, socket}
      def handle_event("save", _params, socket), do: {:noreply, socket}
    end
    """
    |> to_source_file()
    |> run_check(CallbackOrder)
    |> assert_issues(fn issues ->
      assert Enum.map(issues, & &1.line_no) == [5, 6, 7]
    end)
  end

  test "flags configured screen modules out of order" do
    """
    defmodule SampleScreen do
      use MyApp.Screen

      def render(assigns), do: assigns
      def mount(_params, _session, socket), do: {:ok, socket}
    end
    """
    |> to_source_file()
    |> run_check(CallbackOrder, screen_modules: [Mob.Screen, MyApp.Screen])
    |> assert_issue(&assert(&1.line_no == 5))
  end

  test "allows conventional order and ignores other modules" do
    """
    defmodule SampleServer do
      use GenServer

      def child_spec(opts), do: super(opts)
      def start_link(opts), do: GenServer.start_link(__MODULE__, opts)
      def init(opts), do: {:ok, opts, {:continue, :load}}
      def handle_continue(:load, state), do: {:noreply, state}
      def fetch(pid), do: GenServer.call(pid, :fetch)
      def handle_call(:fetch, _from, state), do: {:reply, state, state}
      def handle_info(:tick, state), do: {:noreply, state}
      def terminate(_reason, _state), do: :ok
      defp helper, do: :ok
    end

    defmodule SampleLive do
      use Phoenix.LiveView

      def mount(_params, _session, socket), do: {:ok, socket}
      def handle_params(_params, _uri, socket), do: {:noreply, socket}
      def handle_event("save", _params, socket), do: {:noreply, socket}
      def handle_async(:load, _result, socket), do: {:noreply, socket}
      def handle_info(:tick, socket), do: {:noreply, socket}
      def render(assigns), do: ~H""
    end

    defmodule Plain do
      def render(assigns), do: assigns
      def mount(socket), do: socket
    end
    """
    |> to_source_file()
    |> run_check(CallbackOrder)
    |> refute_issues()
  end
end
