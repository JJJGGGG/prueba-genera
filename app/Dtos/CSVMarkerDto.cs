using Importador.Exceptions;

namespace Importador.Dtos;

public record CSVMarkerDto(int Linea, string Rut, string FechaHora, string Tipo, string Origen)
{
    public static CSVMarkerDto FromCSVLine(string linea, int numero)
    {
        var campos = linea.Split(';');

        if (campos.Length != 4)
        {
            throw new MarcacionException(
                numero,
                campos.ElementAtOrDefault(0) ?? "",
                campos.ElementAtOrDefault(1) ?? "",
                campos.ElementAtOrDefault(2) ?? "",
                campos.ElementAtOrDefault(3) ?? "",
                ["La fila no tiene 4 columnas"]);
        }

        return new CSVMarkerDto(numero, campos[0], campos[1], campos[2], campos[3]);
    }
}
