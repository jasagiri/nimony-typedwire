# v2 adds a field.
class Cart
  property price : Int32 = 5
  property discount : Int32 = 0
end

cart = Cart.new # the object of the first version
count = 0

spawn do
  loop do
    File.write("loop", "new")
    sleep 10.milliseconds
  end
end

loop do
  count += 1
  File.open("out", "a") { |f| f.puts "#{Process.pid} #{count} new price=#{cart.price} discount=#{cart.discount}" }
  sleep 200.milliseconds
end
