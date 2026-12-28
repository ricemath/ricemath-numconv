Imports System.Globalization
Imports System.IO
Imports System.Reflection
Imports System.Text.RegularExpressions
Imports RiceMath.Numconv

Namespace VbTests
    Public Module Program
        Private failures As Integer

        Private Sub Check(ok As Boolean, message As String)
            If Not ok Then
                failures += 1
                Console.Error.WriteLine("FAIL: " & message)
            End If
        End Sub

        Private Function Inv(text As String) As Int128
            Return Int128.Parse(text, CultureInfo.InvariantCulture)
        End Function

        Private Function Dbl(text As String) As Double
            Return Double.Parse(text, CultureInfo.InvariantCulture)
        End Function

        Private Function Same(got As Fraction, text As String) As Boolean
            Dim p As String() = text.Split("/"c)
            Return got.Numerator.Equals(Inv(p(0))) AndAlso
                got.Denominator.Equals(UInt128.Parse(p(1), CultureInfo.InvariantCulture))
        End Function

        Private Function Camel(snake As String) As String
            Dim parts As String() = snake.Split("_"c)
            Dim s As String = ""
            For Each p As String In parts
                s &= Char.ToUpperInvariant(p(0)) & p.Substring(1)
            Next
            Return s
        End Function

        Public Function Main(args As String()) As Integer
            Dim root As String = If(args.Length > 0, args(0), Directory.GetCurrentDirectory())
            PageNames(root)
            Dim count As Integer = Replay(root) + FractionReplay(root)
            Errors()
            Console.WriteLine("replayed " & count & " fixtures; failures: " & failures)
            Return If(failures = 0, 0, 1)
        End Function

        ' Given the page, when each function name on it is looked up, then the assembly has it.
        Private Sub PageNames(root As String)
            Dim page As String = File.ReadAllText(Path.Combine(root, "vb/README.md"))
            Dim n As Integer = 0
            For Each m As Match In Regex.Matches(page, "^\| `(\w+)\(", RegexOptions.Multiline)
                n += 1
                Dim info As MethodInfo = GetType(Numconv).GetMethod(m.Groups(1).Value, BindingFlags.Public Or BindingFlags.Static)
                Check(info IsNot Nothing, "no method " & m.Groups(1).Value)
            Next
            Check(n = 26, "page lists " & n & " functions, expected 26")
        End Sub

        ' Given the numbers rows, when each function runs, then text and value agree with the data.
        Private Function Replay(root As String) As Integer
            Dim count As Integer = 0
            For Each line As String In File.ReadAllLines(Path.Combine(root, "tests/fixtures/values.tsv")).Skip(2)
                ReplayLine(line)
                count += 1
            Next
            Check(count > 4000, "too few fixtures: " & count)
            Return count
        End Function

        Private Sub ReplayLine(line As String)
            Dim f As String() = line.Split(ControlChars.Tab)
            Dim a As String() = f(1).Split(";"c)
            Dim fn As String = f(0)
            If fn.StartsWith("parse_", StringComparison.Ordinal) Then
                Try
                    If fn = "parse_roman" Then Numconv.ParseRoman(a(0)) Else Numconv.ParseCardinal(a(0))
                    Check(False, "accepted: " & line)
                Catch e As NumconvException
                    Check(String.Equals(e.Kind.ToString(), f(2), StringComparison.OrdinalIgnoreCase), "kind of " & line)
                    Check(e.Argument.Length > 0 AndAlso e.Reason.Length > 0, "detail of " & line)
                End Try
                Return
            End If
            Dim v As Int128 = Inv(a(0))
            Dim radix As Integer = If(a.Length > 1, Integer.Parse(a(1), CultureInfo.InvariantCulture), 0)
            Dim got As String
            Dim back As Int128
            Select Case fn
                Case "roman"
                    got = Numconv.WriteRoman(CInt(v))
                    back = Numconv.ParseRoman(f(3))
                Case "cardinal"
                    got = Numconv.WriteCardinal(v)
                    back = Numconv.ParseCardinal(f(3))
                Case "ordinal"
                    got = Numconv.WriteOrdinal(CType(v, UInt128))
                    back = v
                Case "ordinal_number"
                    got = Numconv.WriteOrdinalNumber(CType(v, UInt128))
                    back = v
                Case "radix"
                    got = Numconv.WriteRadix(v, radix)
                    back = Numconv.ParseRadix(f(3), radix)
                Case "negative_radix"
                    got = Numconv.WriteNegativeRadix(v, radix)
                    back = Numconv.ParseNegativeRadix(f(3), radix)
                Case "balanced_ternary"
                    got = Numconv.WriteBalancedTernary(v)
                    back = Numconv.ParseBalancedTernary(f(3))
                Case Else
                    Check(False, "unknown function " & fn)
                    Return
            End Select
            Check(got = f(3), line & " gave " & got)
            Check(back.Equals(v), line & " read back")
        End Sub

        ' Given the fraction rows, when each function runs, then the record or text agrees with the data.
        Private Function FractionReplay(root As String) As Integer
            Dim count As Integer = 0
            For Each line As String In File.ReadAllLines(Path.Combine(root, "tests/fixtures/fraction.tsv")).Skip(2)
                FractionLine(line.Split(ControlChars.Tab))
                count += 1
            Next
            Check(count > 1000, "too few fraction fixtures: " & count)
            Return count
        End Function

        Private Sub FractionLine(f As String())
            Dim args As String = f(1)
            Dim value As String = f(3)
            Dim where As String = String.Join(" ", f)
            Dim p As String() = args.Split(";"c)
            Select Case f(0)
                Case "decimal_text_to_fraction"
                    Check(Same(Numconv.DecimalTextToFraction(args), value), where)
                Case "float_to_fraction_exact"
                    Check(Same(Numconv.FloatToFractionExact(Dbl(args)), value), where)
                Case "best_fraction"
                    Dim got As Fraction = Numconv.BestFraction(Dbl(p(0)), ULong.Parse(p(1), CultureInfo.InvariantCulture))
                    Check(value.Split("|"c).Any(Function(v As String) Same(got, v)), where)
                Case "best_fraction_text"
                    Check(Same(Numconv.BestFractionText(p(0), ULong.Parse(p(1), CultureInfo.InvariantCulture)), value), where)
                Case "nearest_fraction_of"
                    Dim r As (Whole As Int128, Numerator As Int128, Denominator As UInt128) =
                        Numconv.NearestFractionOf(Dbl(p(0)), ULong.Parse(p(1), CultureInfo.InvariantCulture))
                    Check(r.Whole.ToString(CultureInfo.InvariantCulture) & "," & r.Numerator.ToString(CultureInfo.InvariantCulture) & "," &
                          r.Denominator.ToString(CultureInfo.InvariantCulture) = value, where)
                Case "nearest_fraction_error"
                    Dim x As Double = Dbl(p(0))
                    Dim got As Double = Numconv.NearestFractionError(x, ULong.Parse(p(1), CultureInfo.InvariantCulture))
                    Check(Math.Abs(got - Dbl(value)) <= 0.000000000000001 * Math.Abs(x) + 1.0E-300, where)
                Case "write_feet_inches"
                    Check(Numconv.WriteFeetInches(Dbl(p(0)), ULong.Parse(p(1), CultureInfo.InvariantCulture)) = value, where)
                Case "write_mixed"
                    Check(Numconv.WriteMixed(Inv(p(0)), UInt128.Parse(p(1), CultureInfo.InvariantCulture)) = value, where)
                Case "parse_fraction"
                    If f(2).Length > 0 Then
                        Try
                            Numconv.ParseFraction(args)
                            Check(False, "accepted " & where)
                        Catch e As NumconvException
                            Check(e.Kind = NumconvErrorKind.Invalid, where)
                        End Try
                    Else
                        Check(Same(Numconv.ParseFraction(args), value), where)
                    End If
                Case "is_terminating_decimal"
                    Check(Numconv.IsTerminatingDecimal(UInt128.Parse(args, CultureInfo.InvariantCulture)) = (value = "true"), where)
                Case "decimal_digits_needed"
                    Check(Numconv.DecimalDigitsNeeded(UInt128.Parse(args, CultureInfo.InvariantCulture)) = UInteger.Parse(value, CultureInfo.InvariantCulture), where)
                Case "fraction_to_decimal_text"
                    Dim mode As Rounding = Rounding.TowardZero
                    If p(3) = "half-even" Then mode = Rounding.HalfEven
                    If p(3) = "half-up" Then mode = Rounding.HalfUp
                    Dim r As (Text As String, Exact As Boolean) = Numconv.FractionToDecimalText(Inv(p(0)), UInt128.Parse(p(1), CultureInfo.InvariantCulture), UInteger.Parse(p(2), CultureInfo.InvariantCulture), mode)
                    Check(r.Text = value AndAlso r.Exact = (f(4) = "exact"), where)
                Case Else
                    ' Rows of other forms are replayed by the C# test.
            End Select
        End Sub

        ' Given a rejected input, when Visual Basic calls the function, then the exception has the kind and the field.
        Private Sub Errors()
            Dim caught As Boolean = False
            Try
                Numconv.ParseRadix("2", 2)
            Catch e As NumconvException
                caught = True
                Check(e.Kind = NumconvErrorKind.Invalid, "kind " & e.Kind.ToString())
                Check(e.Argument = "text", "field " & e.Argument)
                Check(e.Reason.Length > 0, "reason")
            End Try
            Check(caught, "no exception")
            Try
                Numconv.WriteRoman(70000)
                Check(False, "no overflow")
            Catch e As NumconvException
                Check(e.Kind = NumconvErrorKind.Overflow AndAlso e.Argument = "value", "overflow detail")
            End Try
        End Sub
    End Module
End Namespace
