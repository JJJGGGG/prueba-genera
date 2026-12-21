# Desarrollo: SDK con watch. El código llega por el volumen de docker-compose.yml.
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS dev
WORKDIR /app
CMD ["dotnet", "watch", "--non-interactive", "run"]

# Paso intermedio: compila la app para prod.
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src
COPY app/ .
RUN dotnet publish -c Release -o /out

# Producción (última etapa, la que genera `docker build .`): solo runtime y binarios, sin root.
FROM mcr.microsoft.com/dotnet/runtime:8.0 AS prod
WORKDIR /app
COPY --from=build /out .
USER $APP_UID
ENTRYPOINT ["dotnet", "Importador.dll"]
