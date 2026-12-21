using System.Globalization;
using System.Text.RegularExpressions;
using Importador.Models;
using Importador.Services;
using Microsoft.EntityFrameworkCore;

namespace Importador.Utils;

public static partial class Validators
{
    private const int EmpresaId = 1;

    [GeneratedRegex("^[0-9]{7,8}-[0-9K]$")]
    private static partial Regex RutRegex();

    // Espera el RUT ya formateado.
    public static bool ValidateRut(string rut)
    {
        if (!RutRegex().IsMatch(rut))
        {
            return false;
        }

        // Módulo 11: los dígitos, de derecha a izquierda, se ponderan con 2, 3, 4, 5, 6, 7, 2, 3...
        var suma = 0;
        var factor = 2;
        for (var i = rut.Length - 3; i >= 0; i--)
        {
            suma += (rut[i] - '0') * factor;
            factor = factor == 7 ? 2 : factor + 1;
        }

        var resto = 11 - suma % 11;
        var digito = resto switch
        {
            11 => '0',
            10 => 'K',
            _ => (char)('0' + resto)
        };

        return rut[^1] == digito;
    }

    // Busca al trabajador por RUT y devuelve los motivos por los que no puede marcar.
    public static async Task<(Trabajador? Trabajador, List<string> Motivos)> ValidateTrabajadorAsync(
        PruebaGeneraContext db, string rut)
    {
        var trabajador = await db.Trabajadores.AsNoTracking().SingleOrDefaultAsync(t => t.Rut == rut);
        var motivos = new List<string>();

        if (trabajador is null)
        {
            motivos.Add("Trabajador no existe");
        }
        else
        {
            if (!trabajador.Activo) motivos.Add("Trabajador inactivo");
            if (trabajador.EmpresaId != EmpresaId) motivos.Add("Trabajador de otra empresa");
        }

        return (trabajador, motivos);
    }

    public static bool TryParseFechaHora(string texto, out DateTime fechaHora) =>
        DateTime.TryParseExact(
            texto, "yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture, DateTimeStyles.None, out fechaHora);

    public static bool ValidateTipo(string tipo) => tipo is "E" or "S";

    public static bool ValidateOrigen(string origen) =>
        !string.IsNullOrWhiteSpace(origen) && origen.Length <= 20;
}
