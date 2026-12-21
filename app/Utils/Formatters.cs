namespace Importador.Utils;

public static class Formatters
{
    // Formato de la BD: sin puntos, sin ceros a la izquierda y con la K en mayúscula.
    public static string FormatRut(string rut) =>
        rut.Trim().Replace(".", "").TrimStart('0').ToUpperInvariant();

    public static string FormatTipo(string tipo) => tipo.Trim().ToUpperInvariant();
}
