defmodule CredoContrib.Check.UnsortedCallbackClausesTest do
  use Credo.Test.Case, async: true

  alias CredoContrib.Check.UnsortedCallbackClauses

  test "flags unsorted clauses" do
    """
    defmodule Sample do
      def handle_event("save", _params, socket), do: {:noreply, socket}
      def handle_event("delete", _params, socket), do: {:noreply, socket}

      def handle_info({:updated, post}, socket), do: {:noreply, post}
      def handle_info(:tick, socket), do: {:noreply, socket}
      def handle_info(%Broadcast{} = msg, socket), do: {:noreply, msg}
    end
    """
    |> to_source_file()
    |> run_check(UnsortedCallbackClauses)
    |> assert_issues(fn issues ->
      assert Enum.map(issues, & &1.line_no) == [3, 6, 7]
    end)
  end

  test "allows sorted clauses, equal keys and catch-all boundaries" do
    """
    defmodule Sample do
      def handle_event("delete", _params, socket), do: {:noreply, socket}
      def handle_event("save", %{"id" => id}, socket) when id != "", do: {:noreply, socket}
      def handle_event("save", _params, socket), do: {:noreply, socket}

      def handle_info({:tick, nil}, socket), do: {:noreply, socket}
      def handle_info({:tick, _}, socket), do: {:noreply, socket}
      def handle_info({tag, _payload}, socket) when tag in [:a, :b], do: {:noreply, socket}
      def handle_info(:after_join, socket), do: {:noreply, socket}
      def handle_info(_msg, socket), do: {:noreply, socket}

      def handle_cast(:z, state), do: {:noreply, state}
      def handle_cast(:a, state), do: {:noreply, state}
    end
    """
    |> to_source_file()
    |> run_check(UnsortedCallbackClauses)
    |> refute_issues()
  end
end
