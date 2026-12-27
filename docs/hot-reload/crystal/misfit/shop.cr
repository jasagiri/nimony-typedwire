# price was an Int32; here it is a String.
class Cart
  property price : String = "five"
end

cart = Cart.new # the object of the first version
count = 0

spawn do
  loop do
    File.write("loop", "misfit")
    sleep 10.milliseconds
  end
end

loop do
  count += 1
  File.open("out", "a") { |f| f.puts "#{Process.pid} #{count} misfit price=#{cart.price}" }
  sleep 200.milliseconds
end
