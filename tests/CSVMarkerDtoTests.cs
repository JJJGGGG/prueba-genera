using Importador.Dtos;
using Importador.Exceptions;

namespace Importador.Tests;

public class CSVMarkerDtoTests
{
    [Fact]
    public void FromCSVLine_ConCuatroColumnas_CreaElDtoSinModificarLosValores()
    {
        var dto = CSVMarkerDto.FromCSVLine("12.345.678-5;2026-09-16 08:02:00;e;RELOJ", 2);

        Assert.Equal(new CSVMarkerDto(2, "12.345.678-5", "2026-09-16 08:02:00", "e", "RELOJ"), dto);
    }

    [Fact]
    public void FromCSVLine_SinCuatroColumnas_EsRechazada()
    {
        var error = Assert.Throws<MarcacionException>(
            () => CSVMarkerDto.FromCSVLine("12345678-5;2026-09-16 08:00:00;E", 7));

        Assert.Equal(7, error.Linea);
        Assert.Equal("12345678-5", error.Rut);
        Assert.Equal(new[] { "La fila no tiene 4 columnas" }, error.Motivos);
    }
}
