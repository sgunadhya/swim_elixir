defmodule SwimElixir.Node do
  use GenServer

  @default_interval 1_000
  @default_timeout 250
  @default_indirect 3
  def start_link(opts),
    do: GenServer.start_link(__MODULE__, opts, name: Keyword.get(opts, :name_registry))

  def members(pid), do: GenServer.call(pid, :members)
  def add_member(pid, member), do: GenServer.cast(pid, {:add_member, member})

  @impl true
  def init(opts) do
    Process.flag(:trap_exit, true)
    port = Keyword.fetch!(opts, :port)
    {:ok, socket} = :gen_udp.open(port, [:binary, active: true, reuseaddr: true])

    state = %{
      id: Keyword.get(opts, :id, "node-#{port}"),
      socket: socket,
      port: port,
      interval: Keyword.get(opts, :interval, @default_interval),
      timeout: Keyword.get(opts, :timeout, @default_timeout),
      indirect: Keyword.get(opts, :indirect, @default_indirect),
      members: %{}
    }

    schedule_probe(state.interval)
    {:ok, state}
  end

  @impl true
  def handle_call(:members, _from, state), do: {:reply, state.members, state}

  @impl true
  def handle_cast({:add_member, %SwimElixir.Member{id: id} = member}, state) when id != state.id,
    do: {:noreply, %{state | members: Map.put(state.members, id, member)}}

  @impl true
  def handle_info(:probe, state) do
    target =
      state.members |> Map.values() |> Enum.filter(&(&1.status == :alive)) |> random_or_nil()

    if target, do: send_ping(state, target, self())
    schedule_probe(state.interval)
    {:noreply, state}
  end

  def handle_info({:udp, _socket, host, port, packet}, state) do
    case :erlang.binary_to_term(packet, [:safe]) do
      {:ping, ref, sender} ->
        send_packet(state, host, port, {:ack, ref, state.id})
        notify_sender(sender, ref)

      {:ack, ref, _sender} ->
        send(self(), {:ack_received, ref})

      {:membership, member} ->
        {:noreply, apply_member(state, member)}

      _ ->
        :ok
    end

    {:noreply, state}
  rescue
    ArgumentError -> {:noreply, state}
  end

  def handle_info({:ack_received, ref}, state), do: {:noreply, put_in(state, [:acks, ref], true)}

  def handle_info({:probe_timeout, ref, member}, state) do
    if get_in(state, [:acks, ref]) do
      {:noreply, state}
    else
      suspect = %{member | status: :suspect}
      {:noreply, apply_member(state, suspect)}
    end
  end

  def handle_info(_, state), do: {:noreply, state}

  defp random_or_nil([]), do: nil
  defp random_or_nil(list), do: Enum.random(list)

  defp send_ping(state, member, requester) do
    ref = make_ref()
    send_packet(state, member.host, member.port, {:ping, ref, requester})
    Process.send_after(self(), {:probe_timeout, ref, member}, state.timeout)
  end

  defp send_packet(state, host, port, message),
    do: :gen_udp.send(state.socket, host, port, :erlang.term_to_binary(message))

  defp notify_sender(pid, ref) when is_pid(pid), do: send(pid, {:ack_received, ref})
  defp notify_sender(_, _), do: :ok
  defp schedule_probe(interval), do: Process.send_after(self(), :probe, interval)

  defp apply_member(state, member) do
    case Map.get(state.members, member.id) do
      nil ->
        %{state | members: Map.put(state.members, member.id, member)}

      current ->
        if SwimElixir.Member.newer?(member, current),
          do: %{state | members: Map.put(state.members, member.id, member)},
          else: state
    end
  end
end
