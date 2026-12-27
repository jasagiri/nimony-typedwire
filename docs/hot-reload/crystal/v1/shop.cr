class Cart
  property price : Int32 = 5
end

cart = Cart.new # the object of the first version
count = 0

spawn do
  loop do
    File.write("loop", "old")
    sleep 10.milliseconds
  end
end

loop do
  count += 1
  File.open("out", "a") { |f| f.puts "#{Process.pid} #{count} old price=#{cart.price}" }
  sleep 200.milliseconds
end
