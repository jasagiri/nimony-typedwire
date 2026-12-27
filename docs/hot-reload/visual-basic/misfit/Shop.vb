Imports System.Threading

Class Cart
    Public Price As String = "five"
    Public Discount As Integer = 7
End Class

Module Shop
    Private count As Integer
    Private loopWord As String = "-"

    ' Never returns.
    Sub Run()
        Do
            loopWord = "new"
            Thread.Sleep(20)
        Loop
    End Sub

    Sub Tick(cart As Cart)
        count += 1
        Console.WriteLine($"T pid={Environment.ProcessId} word=misfit count={count} loop={loopWord} price={cart.Price.GetType().Name} discount={cart.Discount} fresh={New Cart().Discount}")
    End Sub
End Module
