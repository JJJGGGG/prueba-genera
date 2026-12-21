using Importador.Models;
using Microsoft.EntityFrameworkCore;

namespace Importador.Services;

// El esquema lo crean los scripts de db/migrations: aquí solo se mapea, no se usan migraciones de EF.
public class PruebaGeneraContext(DbContextOptions<PruebaGeneraContext> options) : DbContext(options)
{
    public DbSet<Empresa> Empresas => Set<Empresa>();
    public DbSet<Turno> Turnos => Set<Turno>();
    public DbSet<Trabajador> Trabajadores => Set<Trabajador>();
    public DbSet<TrabajadorTurno> TrabajadorTurnos => Set<TrabajadorTurno>();
    public DbSet<Marcacion> Marcaciones => Set<Marcacion>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Empresa>(e =>
        {
            e.ToTable("Empresa");
            e.HasKey(x => x.EmpresaId);
            e.Property(x => x.EmpresaId).ValueGeneratedNever();
            e.Property(x => x.Nombre).HasMaxLength(100);
        });

        modelBuilder.Entity<Turno>(e =>
        {
            e.ToTable("Turno");
            e.HasKey(x => x.TurnoId);
            e.Property(x => x.TurnoId).ValueGeneratedNever();
            e.Property(x => x.Nombre).HasMaxLength(50);
            e.Property(x => x.HoraEntrada).HasColumnType("time(0)");
            e.Property(x => x.HoraSalida).HasColumnType("time(0)");
        });

        modelBuilder.Entity<Trabajador>(e =>
        {
            e.ToTable("Trabajador");
            e.HasKey(x => x.TrabajadorId);
            e.Property(x => x.TrabajadorId).ValueGeneratedNever();
            e.Property(x => x.Rut).HasMaxLength(12).IsUnicode(false);
            e.Property(x => x.Nombre).HasMaxLength(100);
        });

        modelBuilder.Entity<TrabajadorTurno>(e =>
        {
            e.ToTable("TrabajadorTurno");
            e.HasKey(x => new { x.TrabajadorId, x.Fecha });
            e.Property(x => x.TrabajadorId).ValueGeneratedNever();
        });

        modelBuilder.Entity<Marcacion>(e =>
        {
            e.ToTable("Marcacion");
            e.HasKey(x => x.MarcacionId);
            e.Property(x => x.FechaHora).HasColumnType("datetime2(0)");
            e.Property(x => x.Tipo).HasMaxLength(1).IsUnicode(false).IsFixedLength();
            e.Property(x => x.Origen).HasMaxLength(20).IsUnicode(false);
        });
    }
}
