using Importador.Dtos;
using Importador.Exceptions;
using Importador.Models;
using Importador.Services;
using Moq;

namespace Importador.Tests;

public class ImportadorServiceTests
{
    private readonly Mock<IMarkerFactory> _factory = new();
    private readonly Mock<IMarcacionStore> _store = new();

    [Fact]
    public async Task MezclaDeFilas_CuentaAceptadasYRechazadas()
    {
        var nueva = Marcacion();
        var repetida = Marcacion();
        _factory.Setup(f => f.FromCSVMarkerDtoAsync(It.Is<CSVMarkerDto>(d => d.Linea == 2))).ReturnsAsync(nueva);
        _factory.Setup(f => f.FromCSVMarkerDtoAsync(It.Is<CSVMarkerDto>(d => d.Linea == 3)))
            .ThrowsAsync(new MarcacionException(3, "rut", "fecha", "E", "APP", ["Tipo inválido"]));
        _factory.Setup(f => f.FromCSVMarkerDtoAsync(It.Is<CSVMarkerDto>(d => d.Linea == 4))).ReturnsAsync(repetida);
        _store.Setup(s => s.GuardarAsync(nueva)).ReturnsAsync(true);
        _store.Setup(s => s.GuardarAsync(repetida)).ReturnsAsync(false);

        var resultado = await Importar(
            "rut;fecha_hora;tipo;origen", "a;b;c;d", "a;b;c;d", "a;b;c;d", "", "a;b;c");

        Assert.Equal(4, resultado.Leidas);   // sin el encabezado ni la línea vacía
        Assert.Equal(1, resultado.Aceptadas);
        Assert.Equal(new[] { 3, 4, 6 }, resultado.Rechazos.Select(r => r.Linea));
        Assert.Equal(
            new[] { "Tipo inválido", "Marcación duplicada", "La fila no tiene 4 columnas" },
            resultado.Rechazos.Select(r => r.Message));
        _store.Verify(s => s.IniciarAsync(), Times.Once);
        _store.Verify(s => s.ConfirmarAsync(), Times.Once);
    }

    [Fact]
    public async Task TodoAceptado_NoHayRechazos()
    {
        _factory.Setup(f => f.FromCSVMarkerDtoAsync(It.IsAny<CSVMarkerDto>())).ReturnsAsync(Marcacion());
        _store.Setup(s => s.GuardarAsync(It.IsAny<Marcacion>())).ReturnsAsync(true);

        var resultado = await Importar("encabezado", "a;b;c;d", "a;b;c;d");

        Assert.Equal(2, resultado.Leidas);
        Assert.Equal(2, resultado.Aceptadas);
        Assert.Empty(resultado.Rechazos);
        _store.Verify(s => s.ConfirmarAsync(), Times.Once);
    }

    [Fact]
    public async Task TodoRechazado_NoGuardaNada()
    {
        _factory.Setup(f => f.FromCSVMarkerDtoAsync(It.IsAny<CSVMarkerDto>()))
            .ThrowsAsync(new MarcacionException(2, "rut", "fecha", "E", "APP", ["Tipo inválido"]));

        var resultado = await Importar("encabezado", "a;b;c;d", "a;b;c;d");

        Assert.Equal(2, resultado.Leidas);
        Assert.Equal(0, resultado.Aceptadas);
        Assert.Equal(2, resultado.Rechazos.Count);
        _store.Verify(s => s.GuardarAsync(It.IsAny<Marcacion>()), Times.Never);
    }

    [Fact]
    public async Task ErrorInesperado_NoConfirmaLaCarga()
    {
        _factory.Setup(f => f.FromCSVMarkerDtoAsync(It.IsAny<CSVMarkerDto>())).ReturnsAsync(Marcacion());
        _store.Setup(s => s.GuardarAsync(It.IsAny<Marcacion>()))
            .ThrowsAsync(new InvalidOperationException("sin conexión"));

        await Assert.ThrowsAsync<InvalidOperationException>(() => Importar("encabezado", "a;b;c;d"));

        _store.Verify(s => s.ConfirmarAsync(), Times.Never);
    }

    private Task<ResultadoImportacion> Importar(params string[] lineas) =>
        new ImportadorService(_factory.Object, _store.Object).ImportarAsync(lineas);

    private static Marcacion Marcacion() => new() { Tipo = "E", Origen = "APP" };
}
