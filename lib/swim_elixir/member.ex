defmodule SwimElixir.Member do
  @moduledoc "Membership state and incarnation-number ordering."

  @type status :: :alive | :suspect | :dead
  @type t :: %__MODULE__{
          id: String.t(),
          host: tuple(),
          port: non_neg_integer(),
          status: status(),
          incarnation: non_neg_integer()
        }
  defstruct [:id, :host, :port, status: :alive, incarnation: 0]

  @spec newer?(t(), t()) :: boolean()
  def newer?(incoming, current) do
    incoming.incarnation > current.incarnation or
      (incoming.incarnation == current.incarnation and
         rank(incoming.status) > rank(current.status))
  end

  defp rank(:alive), do: 0
  defp rank(:suspect), do: 1
  defp rank(:dead), do: 2
end
