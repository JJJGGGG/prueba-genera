using Importador.Models;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;

namespace Importador.Services;

public class MarcacionStore(PruebaGeneraContext db) : IMarcacionStore, IAsyncDisposable
{
    private IDbContextTransaction? _transaccion;

    public async Task IniciarAsync() => _transaccion = await db.Database.BeginTransactionAsync();

    public async Task<bool> GuardarAsync(Marcacion marcacion)
    {
        db.Marcaciones.Add(marcacion);
        try
        {
            // Dentro de una transacción, EF crea un punto de guardado: si falla, solo se deshace esta fila.
            await db.SaveChangesAsync();
            return true;
        }
        catch (DbUpdateException ex) when (ex.InnerException is SqlException { Number: 2601 or 2627 })
        {
            return false;
        }
        finally
        {
            // Sin esto, la marcación que falló se volvería a intentar en la fila siguiente.
            db.ChangeTracker.Clear();
        }
    }

    public Task ConfirmarAsync() =>
        _transaccion?.CommitAsync() ?? throw new InvalidOperationException("La carga no se ha iniciado.");

    // Si no se confirmó, al cerrar la transacción se revierte.
    public ValueTask DisposeAsync() => _transaccion?.DisposeAsync() ?? ValueTask.CompletedTask;
}
