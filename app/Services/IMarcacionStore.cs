using Importador.Models;

namespace Importador.Services;

// Guarda las marcaciones de una carga dentro de una sola transacción.
public interface IMarcacionStore
{
    Task IniciarAsync();

    // Devuelve false si la marcación ya existe.
    Task<bool> GuardarAsync(Marcacion marcacion);

    Task ConfirmarAsync();
}
