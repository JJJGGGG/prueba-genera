namespace Importador.Models;

public class Trabajador
{
    public int TrabajadorId { get; set; }
    public int EmpresaId { get; set; }
    public required string Rut { get; set; }
    public required string Nombre { get; set; }
    public bool Activo { get; set; }
}
