defmodule SwimElixir do
  @moduledoc """
  A small, dependency-free implementation of the core SWIM membership protocol.

  Start a node with `SwimElixir.start_link(name: "node-a", port: 45_000)`.
  Nodes exchange UDP messages, periodically probe peers, and disseminate
  alive/suspect/dead membership changes using piggybacked updates.
  """

  def start_link(opts), do: SwimElixir.Node.start_link(opts)
end
