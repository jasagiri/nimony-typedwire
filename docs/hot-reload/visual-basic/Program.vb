' The part of the program that is never replaced.
Imports System.Threading

Module Program
    Sub Main()
        Dim cart = New Cart()
        Dim looping = New Thread(AddressOf Shop.Run) With {.IsBackground = True}
        looping.Start()
        Do
            Shop.Tick(cart)
            Thread.Sleep(100)
        Loop
    End Sub
End Module
