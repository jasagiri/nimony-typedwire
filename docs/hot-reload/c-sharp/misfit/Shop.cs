class Cart
{
    public string Price = "five";
    public int Discount = 7;
}

static class Shop
{
    static int count;
    static string loopWord = "-";

    // Never returns.
    public static void Loop()
    {
        while (true)
        {
            loopWord = "new";
            Thread.Sleep(20);
        }
    }

    public static void Tick(Cart cart, int outside)
    {
        count++;
        Console.WriteLine($"T pid={Environment.ProcessId} word=misfit count={count} outside={outside} loop={loopWord} price={cart.Price.GetType().Name} discount={cart.Discount} fresh={new Cart().Discount}");
    }
}
