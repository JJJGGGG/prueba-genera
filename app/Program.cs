using Importador.Dtos;
using Importador.Exceptions;
using Importador.Services;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace Importador;

public class Program
{
    public static async Task Main(string[] args)
    {
        var ruta = args.Length > 0 ? args[0] : "Assets/marcaciones.csv";
        var cadena = Environment.GetEnvironmentVariable("ConnectionStrings__Default")
            ?? throw new InvalidOperationException("Falta la variable ConnectionStrings__Default.");

        var services = new ServiceCollection();
        services.AddDbContext<PruebaGeneraContext>(o => o.UseSqlServer(cadena));
        services.AddScoped<MarkerFactory>();

        await using var provider = services.BuildServiceProvider();
        await using var scope = provider.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<PruebaGeneraContext>();
        var factory = scope.ServiceProvider.GetRequiredService<MarkerFactory>();

        var leidas = 0;
        var aceptadas = 0;
        var rechazos = new List<MarcacionException>();

        await using var transaccion = await db.Database.BeginTransactionAsync();

        var numero = 0;
        foreach (var linea in File.ReadLines(ruta))
        {
            numero++;
            if (numero == 1 || string.IsNullOrWhiteSpace(linea)) continue;   // encabezado y líneas vacías

            leidas++;
            try
            {
                var dto = CSVMarkerDto.FromCSVLine(linea, numero);
                db.Marcaciones.Add(await factory.FromCSVMarkerDtoAsync(dto));

                // Dentro de una transacción, EF crea un punto de guardado: si falla, solo se deshace esta fila.
                await db.SaveChangesAsync();
                aceptadas++;
            }
            catch (MarcacionException ex)
            {
                rechazos.Add(ex);
            }
            catch (DbUpdateException ex) when (ex.InnerException is SqlException { Number: 2601 or 2627 })
            {
                var campos = linea.Split(';');
                rechazos.Add(new MarcacionException(
                    numero, campos[0], campos[1], campos[2], campos[3], ["Marcación duplicada"]));
            }

            // Sin esto, la marcación que falló se volvería a intentar en la fila siguiente.
            db.ChangeTracker.Clear();
        }

        await transaccion.CommitAsync();

        var carpeta = Path.GetDirectoryName(Path.GetFullPath(ruta))!;
        await File.WriteAllLinesAsync(
            Path.Combine(carpeta, "rechazos.csv"),
            rechazos.Select(r => $"{r.Linea};{r.Rut};{r.Message}").Prepend("linea;rut;motivo"));

        Console.WriteLine($"Leídas: {leidas}");
        Console.WriteLine($"Aceptadas: {aceptadas}");
        Console.WriteLine($"Rechazadas: {rechazos.Count}");
    }
}
