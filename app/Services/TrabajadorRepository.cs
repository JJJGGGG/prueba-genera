using Importador.Models;
using Microsoft.EntityFrameworkCore;

namespace Importador.Services;

public class TrabajadorRepository(PruebaGeneraContext db) : ITrabajadorRepository
{
    public Task<Trabajador?> BuscarPorRutAsync(string rut) =>
        db.Trabajadores.AsNoTracking().SingleOrDefaultAsync(t => t.Rut == rut);
}
