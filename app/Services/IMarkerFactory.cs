using Importador.Dtos;
using Importador.Models;

namespace Importador.Services;

public interface IMarkerFactory
{
    Task<Marcacion> FromCSVMarkerDtoAsync(CSVMarkerDto dto);
}
