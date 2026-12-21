using Importador.Dtos;
using Importador.Exceptions;
using Importador.Models;
using Importador.Utils;

namespace Importador.Services;

public class MarkerFactory(ITrabajadorRepository trabajadores) : IMarkerFactory
{
    // Revisa todos los campos antes de rechazar, para informar todos los motivos juntos.
    public async Task<Marcacion> FromCSVMarkerDtoAsync(CSVMarkerDto dto)
    {
        var motivos = new List<string>();

        Trabajador? trabajador = null;
        var rut = Formatters.FormatRut(dto.Rut);
        if (!Validators.ValidateRut(rut))
        {
            motivos.Add("RUT inválido");
        }
        else
        {
            (trabajador, var motivosTrabajador) = await Validators.ValidateTrabajadorAsync(trabajadores, rut);
            motivos.AddRange(motivosTrabajador);
        }

        if (!Validators.TryParseFechaHora(dto.FechaHora, out var fechaHora))
        {
            motivos.Add("Fecha y hora inválida");
        }

        var tipo = Formatters.FormatTipo(dto.Tipo);
        if (!Validators.ValidateTipo(tipo))
        {
            motivos.Add("Tipo inválido");
        }

        if (!Validators.ValidateOrigen(dto.Origen))
        {
            motivos.Add("Origen vacío o de más de 20 caracteres");
        }

        if (motivos.Count > 0)
        {
            throw new MarcacionException(dto.Linea, dto.Rut, dto.FechaHora, dto.Tipo, dto.Origen, motivos);
        }

        return new Marcacion
        {
            TrabajadorId = trabajador!.TrabajadorId,
            FechaHora = fechaHora,
            Tipo = tipo,
            Origen = dto.Origen
        };
    }
}
