using Importador.Models;

namespace Importador.Services;

public interface ITrabajadorRepository
{
    Task<Trabajador?> BuscarPorRutAsync(string rut);
}
