// The part of the program that is never replaced.
var cart = new Cart();
new Thread(Shop.Loop) { IsBackground = true }.Start();
// A counter that does not live in the replaced file.
var outside = 0;
while (true)
{
    Shop.Tick(cart, ++outside);
    Thread.Sleep(100);
}
