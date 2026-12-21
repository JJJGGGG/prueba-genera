using Importador.Exceptions;
using Importador.Services;

namespace Importador.Tests;

public class RejectionsWriterTests
{
    [Fact]
    public async Task SinErrores_EscribeSoloElEncabezado()
    {
        var lineas = await Escribir();

        Assert.Equal(new[] { "linea;rut;motivo" }, lineas);
    }

    [Theory]
    [InlineData("RUT inválido", "RUT inválido")]
    [InlineData("RUT inválido|Tipo inválido", "RUT inválido, Tipo inválido")]
    [InlineData("RUT inválido|Fecha y hora inválida|Tipo inválido", "RUT inválido, Fecha y hora inválida, Tipo inválido")]
    public async Task UnError_EscribeUnaLineaConSusMotivos(string motivos, string esperado)
    {
        var lineas = await Escribir(
            new MarcacionException(12, "12.345.678-1", "f", "E", "RELOJ", motivos.Split('|')));

        Assert.Equal(new[] { "linea;rut;motivo", $"12;12.345.678-1;{esperado}" }, lineas);
    }

    private static async Task<string[]> Escribir(params MarcacionException[] errores)
    {
        var ruta = Path.GetTempFileName();
        try
        {
            await new RejectionsWriter().WriteFromErrors(ruta, errores);
            return await File.ReadAllLinesAsync(ruta);
        }
        finally
        {
            File.Delete(ruta);
        }
    }
}
