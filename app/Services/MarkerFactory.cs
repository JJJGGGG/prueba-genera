using Importador.Dtos;
using Importador.Exceptions;
using Importador.Models;
using Importador.Utils;
using Microsoft.EntityFrameworkCore;

namespace Importador.Services;

public class MarkerFactory(PruebaGeneraContext db)
{
    private const int EmpresaId = 1;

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
            trabajador = await db.Trabajadores.AsNoTracking().SingleOrDefaultAsync(t => t.Rut == rut);

            if (trabajador is null)
            {
                motivos.Add("Trabajador no existe");
            }
            else
            {
                if (!trabajador.Activo) motivos.Add("Trabajador inactivo");
                if (trabajador.EmpresaId != EmpresaId) motivos.Add("Trabajador de otra empresa");
            }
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
