// The host: it owns the state, lets ReloadeD watch lib/game.so, and calls update() on command.
import core.stdc.stdio;
import core.thread;
import core.time : msecs;
import reloaded : Reloaded;

struct Cart { int price; }

struct Data
{
    int command;
    int count;
    const(char)* word; // written by the loop
    char[128] answer;
    // Last, so that a Cart of another size moves nothing but the neighbor.
    Cart cart;
    int neighbor;
}

void main()
{
    __gshared Data data;
    data.cart.price = 5;
    data.neighbor = 1234;
    auto script = Reloaded();
    script.load("lib/game.so", data);

    setvbuf(stdout, null, _IOLBF, 0);
    char[64] line;
    while (fgets(line.ptr, line.length, stdin))
    {
        if (line[0 .. 4] == "step")
        {
            data.command = 1;
            script.update();
            printf("%s\n", data.answer.ptr);
        }
        else if (line[0 .. 4] == "star")
        {
            data.command = 2;
            script.update();
            printf("started\n");
        }
        else if (line[0 .. 4] == "loop")
        {
            Thread.sleep(200.msecs);
            printf("%s\n", data.word);
        }
    }
}
