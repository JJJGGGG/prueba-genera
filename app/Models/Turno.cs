namespace Importador.Models;

public class Turno
{
    public int TurnoId { get; set; }
    public required string Nombre { get; set; }
    public TimeOnly HoraEntrada { get; set; }
    public TimeOnly HoraSalida { get; set; }
    public bool CruzaMedianoche { get; set; }
}
