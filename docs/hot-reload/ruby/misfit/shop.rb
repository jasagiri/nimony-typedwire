class Cart
  attr_reader :price

  def initialize
    @price = ["5", "EUR"]
  end
end

module Shop
  @calls = 0 # set at the top level of the reloaded file

  @made ||= 0 # the same, but kept when the file is loaded again

  def self.made
    @made
  end

  def self.calls
    @calls
  end

  def self.step(state)
    @calls += 1
    @made += 1
    state[:count] += 1
    "misfit"
  end

  def self.loop(state, seen)
    until state[:stop]
      seen << "misfit"
      sleep 0.01
    end
  end
end
