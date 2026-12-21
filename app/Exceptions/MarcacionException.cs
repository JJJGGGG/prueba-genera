namespace Importador.Exceptions;

// Fila rechazada: conserva los valores tal como venían en el archivo y todos los motivos.
public class MarcacionException(
    int linea, string rut, string fechaHora, string tipo, string origen, IReadOnlyList<string> motivos)
    : Exception(string.Join(", ", motivos))
{
    public int Linea { get; } = linea;
    public string Rut { get; } = rut;
    public string FechaHora { get; } = fechaHora;
    public string Tipo { get; } = tipo;
    public string Origen { get; } = origen;
    public IReadOnlyList<string> Motivos { get; } = motivos;
}
