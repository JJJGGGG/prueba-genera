# SDK y no runtime: dotnet watch compila dentro del contenedor.
FROM mcr.microsoft.com/dotnet/sdk:8.0
WORKDIR /app
# El código no se copia: llega por el volumen de docker-compose.yml.
CMD ["dotnet", "watch", "--non-interactive", "run"]
