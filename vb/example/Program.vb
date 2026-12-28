Imports RiceMath.Numconv

Module Example
    Sub Main()
        Console.WriteLine(Numconv.WriteRoman(1994))
        Console.WriteLine(Numconv.WriteCardinal(-121))
        Console.WriteLine(Numconv.ParseRadix("-FF", 16))
    End Sub
End Module
