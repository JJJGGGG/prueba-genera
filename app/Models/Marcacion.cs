namespace Importador.Models;

public class Marcacion
{
    public long MarcacionId { get; set; }
    public int TrabajadorId { get; set; }
    public DateTime FechaHora { get; set; }
    public required string Tipo { get; set; }
    public required string Origen { get; set; }
}
