// Runs the jet-live run loop, calls into shop.cpp when asked on stdin, and keeps one thread in shopLoop.
#include <poll.h>
#include <chrono>
#include <iostream>
#include <string>
#include <thread>
#include <jet/live/Live.hpp>
#include <jet/live/Utility.hpp>
#include "shop.hpp"

std::atomic<const char*> loopWord{""};
std::atomic<long> loopRounds{0};

struct Log : jet::ILiveListener {
  void onLog(jet::LogSeverity severity, const std::string& message) override {
    if (severity != jet::LogSeverity::kDebug) std::cerr << "jet-live: " << message << std::endl;
  }
};

int main() {
  jet::Live live(jet::make_unique<Log>());
  while (!live.isInitialized()) {
    std::this_thread::sleep_for(std::chrono::milliseconds(100));
    live.update();
  }
  std::thread(shopLoop).detach();
  int asked = 0;  // a counter outside the replaced file: calls of step, as main.cpp sees them
  std::cout << "ready" << std::endl;
  for (;;) {
    pollfd in{0, POLLIN, 0};
    live.update();
    if (poll(&in, 1, 50) <= 0) continue;
    std::string command;
    if (!std::getline(std::cin, command)) return 0;
    if (command == "step") {
      std::cout << step() << std::endl;
      ++asked;
    } else if (command == "elsewhere") {
      std::cout << asked << std::endl;
    } else if (command == "loop") {
      long from = loopRounds;
      while (loopRounds < from + 20) std::this_thread::sleep_for(std::chrono::milliseconds(1));
      std::cout << loopWord.load() << std::endl;
    } else if (command == "reload") {
      live.tryReload();
      live.update();
      std::cout << "done" << std::endl;
    }
  }
}
