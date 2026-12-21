using Importador.Utils;

namespace Importador.Tests;

public class FormattersTests
{
    [Theory]
    [InlineData("12.345.678-5", "12345678-5")]   // quita puntos
    [InlineData("09.876.543-3", "9876543-3")]    // quita ceros a la izquierda
    [InlineData("11223344-k", "11223344-K")]     // K en mayúscula
    [InlineData(" 12345678-5 ", "12345678-5")]   // quita espacios
    public void FormatRut_DejaElFormatoDeLaBase(string rut, string esperado) =>
        Assert.Equal(esperado, Formatters.FormatRut(rut));

    [Theory]
    [InlineData("e", "E")]
    [InlineData(" s ", "S")]
    public void FormatTipo_DejaMayusculaSinEspacios(string tipo, string esperado) =>
        Assert.Equal(esperado, Formatters.FormatTipo(tipo));
}
