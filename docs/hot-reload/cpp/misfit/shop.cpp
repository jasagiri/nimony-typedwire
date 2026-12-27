#include <chrono>
#include <thread>
#include "shop.hpp"

// price was an int; here it is a float.
struct Cart { float price = 5; };
// The object of the first version, with a neighbor right behind it.
struct Shop { Cart cart; int neighbor = 1234; };
Shop shop;  // external linkage: jet-live relocates it by name
static int count = 0;
// State with internal linkage, to see whether all of it is kept.
static struct { int first = 0; int second = 0; } tally;

std::string step() {
  ++count;
  ++tally.first;
  ++tally.second;
  return std::to_string(count) + " misfit tally=" +
         std::to_string(tally.first) + "," + std::to_string(tally.second) + " price=" + std::to_string(shop.cart.price);
}

void shopLoop() {
  for (;;) {
    loopWord = "misfit";
    ++loopRounds;
    std::this_thread::sleep_for(std::chrono::milliseconds(10));
  }
}
