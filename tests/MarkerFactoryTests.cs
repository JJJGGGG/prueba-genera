using Importador.Dtos;
using Importador.Exceptions;
using Importador.Models;
using Importador.Services;
using Moq;

namespace Importador.Tests;

public class MarkerFactoryTests
{
    private static readonly CSVMarkerDto Valido = new(2, "12.345.678-5", "2026-09-16 08:02:00", "e", "RELOJ");

    private readonly Mock<ITrabajadorRepository> _repositorio = new();
    private readonly MarkerFactory _factory;

    public MarkerFactoryTests()
    {
        _repositorio.Setup(r => r.BuscarPorRutAsync("12345678-5")).ReturnsAsync(new Trabajador
        {
            TrabajadorId = 1, EmpresaId = 1, Rut = "12345678-5", Nombre = "Ana", Activo = true
        });
        _factory = new MarkerFactory(_repositorio.Object);
    }

    [Fact]
    public async Task FilaValida_CreaLaMarcacion()
    {
        var marcacion = await _factory.FromCSVMarkerDtoAsync(Valido);

        Assert.Equal(1, marcacion.TrabajadorId);
        Assert.Equal(new DateTime(2026, 9, 16, 8, 2, 0), marcacion.FechaHora);
        Assert.Equal("E", marcacion.Tipo);
        Assert.Equal("RELOJ", marcacion.Origen);
    }

    [Fact]
    public async Task RutInvalido_EsRechazadoSinBuscarEnLaBase()
    {
        await AssertRechazo(Valido with { Rut = "12.345.678-1" }, "RUT inválido");

        _repositorio.Verify(r => r.BuscarPorRutAsync(It.IsAny<string>()), Times.Never);
    }

    [Fact]
    public Task TrabajadorInexistente_EsRechazado() =>
        AssertRechazo(Valido with { Rut = "22.222.222-2" }, "Trabajador no existe");

    [Fact]
    public Task FechaInvalida_EsRechazada() =>
        AssertRechazo(Valido with { FechaHora = "2026-09-16 25:00:00" }, "Fecha y hora inválida");

    [Fact]
    public Task TipoInvalido_EsRechazado() =>
        AssertRechazo(Valido with { Tipo = "X" }, "Tipo inválido");

    [Fact]
    public Task OrigenInvalido_EsRechazado() =>
        AssertRechazo(Valido with { Origen = "" }, "Origen vacío o de más de 20 caracteres");

    [Fact]
    public Task VariosErrores_SeInformanJuntos() =>
        AssertRechazo(Valido with { Rut = "1-1", Tipo = "X" }, "RUT inválido", "Tipo inválido");

    private async Task AssertRechazo(CSVMarkerDto dto, params string[] motivos)
    {
        var error = await Assert.ThrowsAsync<MarcacionException>(() => _factory.FromCSVMarkerDtoAsync(dto));

        Assert.Equal(motivos, error.Motivos);
        Assert.Equal(dto.Rut, error.Rut);   // se informa como venía en el archivo
    }
}
