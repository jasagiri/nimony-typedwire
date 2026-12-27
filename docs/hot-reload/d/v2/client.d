// v2 adds a field.
// The client library, with the functions ReloadeD calls.
import core.stdc.stdio : snprintf;
import core.sys.posix.pthread;
import core.sys.posix.unistd : usleep;

extern (C):

struct Cart { int price; int discount; }

// Made by the host from the types of v1; every version gets a pointer to it.
struct Data
{
    int command;
    int count;
    const(char)* word;
    char[128] answer;
    // Last, so that a Cart of another size moves nothing but the neighbor.
    Cart cart;
    int neighbor;
}

__gshared Data* data;
__gshared int calls; // a global of the library, counted like data.count

void init(void*) {}
void uninit(void*) {}
void load(void* userdata) { data = cast(Data*) userdata; }
void unload(void*) {}

void update()
{
    if (data.command == 1)
    {
        data.count++;
        calls++;
        snprintf(data.answer.ptr, data.answer.length, "%d new calls=%d price=%d discount=%d", data.count, calls, data.cart.price, data.cart.discount);
    }
    else if (data.command == 2)
    {
        pthread_t thread;
        pthread_create(&thread, null, &run, data);
    }
}

/// Never returns.
void* run(void* userdata)
{
    auto d = cast(Data*) userdata;
    for (;;)
    {
        d.word = "new";
        usleep(10_000);
    }
}
