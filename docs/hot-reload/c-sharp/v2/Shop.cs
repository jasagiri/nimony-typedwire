class Cart
{
    public int Price = 5;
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
        Console.WriteLine($"T pid={Environment.ProcessId} word=new count={count} outside={outside} loop={loopWord} price={cart.Price} discount={cart.Discount} fresh={new Cart().Discount}");
    }
}
