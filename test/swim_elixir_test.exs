defmodule SwimElixirTest do
  use ExUnit.Case, async: true

  alias SwimElixir.Member

  test "newer incarnation wins" do
    current = %Member{id: "a", host: {127, 0, 0, 1}, port: 1, incarnation: 2}
    incoming = %{current | incarnation: 3, status: :alive}
    assert Member.newer?(incoming, current)
  end

  test "status transitions are monotonic for one incarnation" do
    base = %Member{id: "a", host: {127, 0, 0, 1}, port: 1, incarnation: 2, status: :alive}
    assert Member.newer?(%{base | status: :suspect}, base)
    assert Member.newer?(%{base | status: :dead}, %{base | status: :suspect})
    refute Member.newer?(base, %{base | status: :dead})
  end
end
