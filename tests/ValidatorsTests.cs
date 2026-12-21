using Importador.Models;
using Importador.Services;
using Importador.Utils;
using Moq;

namespace Importador.Tests;

public class ValidatorsTests
{
    [Theory]
    [InlineData("12345678-5")]
    [InlineData("9876543-3")]    // 7 dígitos
    [InlineData("11223344-K")]   // DV K
    [InlineData("17890123-0")]   // DV 0
    public void ValidateRut_AceptaRutValido(string rut) => Assert.True(Validators.ValidateRut(rut));

    [Theory]
    [InlineData("12345678-1")]     // DV incorrecto
    [InlineData("12.345.678-5")]   // sin formatear
    [InlineData("123456785")]      // sin guion
    [InlineData("123456-0")]       // muy corto
    [InlineData("")]
    [InlineData("ABCDEFGH-5")]     // letras
    [InlineData("1234567A-5")]     // letra al final del número
    [InlineData("12A45678-5")]     // letra en medio
    [InlineData("K2345678-5")]     // K fuera del DV
    [InlineData("12345678-A")]     // DV con otra letra
    [InlineData("09876543-3")]     // cero a la izquierda, con DV correcto
    [InlineData("00000000-0")]
    public void ValidateRut_RechazaRutInvalido(string rut) => Assert.False(Validators.ValidateRut(rut));

    [Fact]
    public void TryParseFechaHora_AceptaElFormatoDelArchivo()
    {
        Assert.True(Validators.TryParseFechaHora("2026-09-16 08:02:00", out var fechaHora));
        Assert.Equal(new DateTime(2026, 9, 16, 8, 2, 0), fechaHora);
    }

    [Theory]
    [InlineData("2026-09-16 25:00:00")]   // hora que no existe
    [InlineData("2026-02-30 08:00:00")]   // día que no existe
    [InlineData("16-09-2026 08:00:00")]   // otro formato
    [InlineData("2026-09-16")]            // sin hora
    [InlineData("")]
    [InlineData("fecha")]                 // solo letras
    [InlineData("abcd-ef-gh ij:kl:mn")]   // letras con la forma de una fecha
    [InlineData("2026-SEP-16 08:00:00")]  // mes en letras
    [InlineData("2026-0a-16 08:00:00")]   // letra dentro de la fecha
    [InlineData("2026-09-16 08:00:0O")]   // letra O en vez de cero
    [InlineData("2026-09-16 08:00:00a")]  // letra al final
    public void TryParseFechaHora_RechazaFechaInvalida(string texto) =>
        Assert.False(Validators.TryParseFechaHora(texto, out _));

    [Theory]
    [InlineData("E", true)]
    [InlineData("S", true)]
    [InlineData("X", false)]
    [InlineData("", false)]
    public void ValidateTipo_SoloAceptaEntradaOSalida(string tipo, bool esperado) =>
        Assert.Equal(esperado, Validators.ValidateTipo(tipo));

    [Theory]
    [InlineData("RELOJ", true)]
    [InlineData("12345678901234567890", true)]     // 20 caracteres
    [InlineData("123456789012345678901", false)]   // 21 caracteres
    [InlineData("", false)]
    [InlineData("   ", false)]
    public void ValidateOrigen_ExigeDe1A20Caracteres(string origen, bool esperado) =>
        Assert.Equal(esperado, Validators.ValidateOrigen(origen));

    [Fact]
    public async Task ValidateTrabajador_ActivoDeLaEmpresa_NoTieneMotivos()
    {
        var (trabajador, motivos) = await Validar(Trabajador(activo: true, empresaId: 1));

        Assert.NotNull(trabajador);
        Assert.Empty(motivos);
    }

    [Fact]
    public async Task ValidateTrabajador_QueNoExiste_EsRechazado()
    {
        var (_, motivos) = await Validar(null);

        Assert.Equal(new[] { "Trabajador no existe" }, motivos);
    }

    [Fact]
    public async Task ValidateTrabajador_Inactivo_EsRechazado()
    {
        var (_, motivos) = await Validar(Trabajador(activo: false, empresaId: 1));

        Assert.Equal(new[] { "Trabajador inactivo" }, motivos);
    }

    [Fact]
    public async Task ValidateTrabajador_DeOtraEmpresa_EsRechazado()
    {
        var (_, motivos) = await Validar(Trabajador(activo: true, empresaId: 2));

        Assert.Equal(new[] { "Trabajador de otra empresa" }, motivos);
    }

    private static Trabajador Trabajador(bool activo, int empresaId) => new()
    {
        TrabajadorId = 1, EmpresaId = empresaId, Rut = "12345678-5", Nombre = "Ana", Activo = activo
    };

    private static Task<(Trabajador? Trabajador, List<string> Motivos)> Validar(Trabajador? encontrado)
    {
        var repositorio = new Mock<ITrabajadorRepository>();
        repositorio.Setup(r => r.BuscarPorRutAsync("12345678-5")).ReturnsAsync(encontrado);

        return Validators.ValidateTrabajadorAsync(repositorio.Object, "12345678-5");
    }
}
