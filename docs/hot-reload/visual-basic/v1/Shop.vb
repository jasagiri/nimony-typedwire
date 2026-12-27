Imports System.Threading

Class Cart
    Public Price As Integer = 5
End Class

Module Shop
    Private count As Integer
    Private loopWord As String = "-"

    ' Never returns.
    Sub Run()
        Do
            loopWord = "old"
            Thread.Sleep(20)
        Loop
    End Sub

    Sub Tick(cart As Cart)
        count += 1
        Console.WriteLine($"T pid={Environment.ProcessId} word=old count={count} loop={loopWord} price={cart.Price}")
    End Sub
End Module
