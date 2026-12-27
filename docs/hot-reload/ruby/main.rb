# One process for all questions. load runs shop.rb again and reopens its class and module.
require "fileutils"

def say(key, answer, saw)
  puts [key, answer, saw].join("\t")
  $stdout.flush
end

def await(what)
  limit = Time.now + 20
  until yield
    abort "the new code did not arrive: #{what}" if Time.now > limit
    sleep 0.05
  end
end

# Saves another version over shop.rb, loads it and waits until a call runs it.
def save(version, state)
  FileUtils.cp("#{version}/shop.rb", "shop.rb")
  load "./shop.rb"
  word = { "v1" => "old", "v2" => "new" }.fetch(version, version)
  await(version) { Shop.step(state) == word }
end

FileUtils.cp("v1/shop.rb", "shop.rb")
load "./shop.rb"
puts "ruby: #{RUBY_VERSION}"
state = { count: 0, stop: false }
seen = []
cart = Cart.new
Thread.new { Shop.loop(state, seen) }
await("the loop") { seen.include?("old") }
abort "v1 does not answer old" unless Shop.step(state) == "old"

Shop.step(state)
before = state[:count]
calls = Shop.calls
made = Shop.made
save("v2", state)
own = Shop.calls > calls ? "went on" : "started again (#{calls} before, #{Shop.calls} after)"
kept = state[:count] > before && cart.price == 5
file_kept = Shop.made > made
say("keeps-state", !kept ? "no" : file_kept ? "yes" : "partly",
    "the counter elsewhere went on from #{before} to #{state[:count]}, price #{cart.price}; the counter of the file, set with ||=, went from #{made} to #{Shop.made}; one set with a plain = #{own}")

abort "a new object has no discount" unless Cart.new.discount == 1
got = cart.discount
say("new-fields", got == 1 ? "yes" : "no", "a new object has discount 1, the old one reads #{got.inspect}")

seen.clear
await("the loop stopped") { seen.size > 20 }
say("loop-moves-on", seen.include?("new") ? "yes" : "no", "the loop goes on with #{seen.uniq.sort}")

save("misfit", state)
kinds = [cart.price.class, Cart.new.price.class]
say("refuses-misfit", kinds[0] == kinds[1] ? "yes" : "no",
    "accepted: price is #{kinds[0]} in the old object and #{kinds[1]} in a new one")

save("v2", state)
before = state[:count]
save("v1", state)
back = Shop.step(state) == "old" && state[:count] > before
say("way-back", back ? "partly" : "no",
    "loading the old file again runs the old code with the count of now (#{state[:count]}); there is no command for it")
state[:stop] = true
