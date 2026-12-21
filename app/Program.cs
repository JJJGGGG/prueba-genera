using Importador.Services;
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
        services.AddScoped<ITrabajadorRepository, TrabajadorRepository>();
        services.AddScoped<IMarkerFactory, MarkerFactory>();
        services.AddScoped<IMarcacionStore, MarcacionStore>();
        services.AddScoped<ImportadorService>();
        services.AddScoped<RejectionsWriter>();

        await using var provider = services.BuildServiceProvider();
        await using var scope = provider.CreateAsyncScope();
        var importador = scope.ServiceProvider.GetRequiredService<ImportadorService>();
        var escritor = scope.ServiceProvider.GetRequiredService<RejectionsWriter>();

        var resultado = await importador.ImportarAsync(File.ReadLines(ruta));

        var carpeta = Path.GetDirectoryName(Path.GetFullPath(ruta))!;
        await escritor.WriteFromErrors(Path.Combine(carpeta, "rechazos.csv"), resultado.Rechazos);

        Console.WriteLine($"Leídas: {resultado.Leidas}");
        Console.WriteLine($"Aceptadas: {resultado.Aceptadas}");
        Console.WriteLine($"Rechazadas: {resultado.Rechazos.Count}");
    }
}
