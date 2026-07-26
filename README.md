# swim_elixir

A small educational SWIM-style membership and failure-detector implementation in Elixir.

## Scope

This project demonstrates UDP transport, periodic direct probes, ACK timeouts, membership states, and incarnation-number ordering. It is intentionally dependency-free and is not yet a production-grade SWIM implementation: indirect probing and full piggyback dissemination are natural next steps.

## Run tests

```sh
mix test
mix format --check-formatted
```

## Start a node

```elixir
{:ok, node_a} = SwimElixir.start_link(id: "a", port: 45_000)
SwimElixir.Node.members(node_a)
```

Add a peer with `%SwimElixir.Member{id: "b", host: {127, 0, 0, 1}, port: 45_001}`. The node periodically sends UDP probes and marks an unresponsive peer as `:suspect`.

## Design notes

SWIM separates failure detection from dissemination. This starter keeps the core state transitions explicit so the protocol can be extended with indirect probes, suspicion timers, retransmission limits, and piggyback queues.
