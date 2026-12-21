using Importador.Dtos;
using Importador.Exceptions;

namespace Importador.Services;

public record ResultadoImportacion(int Leidas, int Aceptadas, IReadOnlyList<MarcacionException> Rechazos);

public class ImportadorService(IMarkerFactory factory, IMarcacionStore store)
{
    public async Task<ResultadoImportacion> ImportarAsync(IEnumerable<string> lineas)
    {
        var leidas = 0;
        var aceptadas = 0;
        var rechazos = new List<MarcacionException>();

        await store.IniciarAsync();

        var numero = 0;
        foreach (var linea in lineas)
        {
            numero++;
            if (numero == 1 || string.IsNullOrWhiteSpace(linea)) continue;   // encabezado y líneas vacías

            leidas++;
            try
            {
                var dto = CSVMarkerDto.FromCSVLine(linea, numero);
                var marcacion = await factory.FromCSVMarkerDtoAsync(dto);

                if (await store.GuardarAsync(marcacion))
                {
                    aceptadas++;
                }
                else
                {
                    rechazos.Add(new MarcacionException(
                        dto.Linea, dto.Rut, dto.FechaHora, dto.Tipo, dto.Origen, ["Marcación duplicada"]));
                }
            }
            catch (MarcacionException ex)
            {
                rechazos.Add(ex);
            }
        }

        await store.ConfirmarAsync();

        return new ResultadoImportacion(leidas, aceptadas, rechazos);
    }
}
