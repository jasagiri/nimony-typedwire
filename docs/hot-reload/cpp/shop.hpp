#pragma once
#include <atomic>
#include <string>

// What main.cpp and all versions of shop.cpp agree on.
extern std::atomic<const char*> loopWord;  // written by the loop
extern std::atomic<long> loopRounds;
std::string step();
void shopLoop();
