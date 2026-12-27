defmodule Loops do
  def loop_local(to) do
    send(to, {:local, :old})
    Process.sleep(10)
    loop_local(to)
  end

  def loop_qualified(to) do
    send(to, {:qualified, :old})
    Process.sleep(10)
    Loops.loop_qualified(to)
  end
end
