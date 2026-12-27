defmodule Counter do
  use GenServer

  defstruct price: ["5", "EUR"], discount: 1

  def start_link, do: GenServer.start_link(__MODULE__, [], name: :demo_counter)

  def new_cart, do: %Counter{}

  def price(cart), do: cart.price

  def discount(cart), do: cart.discount

  @impl true
  def init(_), do: {:ok, %{count: 0, cart: %Counter{}}}

  @impl true
  def handle_call(:step, _from, %{count: n, cart: cart} = state) do
    :ets.update_counter(:elsewhere, :n, 1)
    {:reply, {:misfit, n + 1, cart.price, Map.get(cart, :discount, :none)}, %{state | count: n + 1}}
  end

  def handle_call(:get_cart, _from, state), do: {:reply, state.cart, state}
end
