using Importador.Exceptions;
using Importador.Services;

namespace Importador.Tests;

public class RejectionsWriterTests
{
    [Fact]
    public async Task WriteFromErrors_EscribeEncabezadoYUnaLineaPorError()
    {
        var ruta = Path.GetTempFileName();
        try
        {
            await new RejectionsWriter().WriteFromErrors(ruta,
                [new MarcacionException(12, "12.345.678-1", "f", "E", "RELOJ", ["RUT inválido", "Tipo inválido"])]);

            Assert.Equal(
                new[] { "linea;rut;motivo", "12;12.345.678-1;RUT inválido, Tipo inválido" },
                await File.ReadAllLinesAsync(ruta));
        }
        finally
        {
            File.Delete(ruta);
        }
    }
}
