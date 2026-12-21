using Importador.Exceptions;

namespace Importador.Services;

public class RejectionsWriter
{
    public Task WriteFromErrors(string ruta, IEnumerable<MarcacionException> errores) =>
        File.WriteAllLinesAsync(
            ruta,
            errores.Select(e => $"{e.Linea};{e.Rut};{e.Message}").Prepend("linea;rut;motivo"));
}
