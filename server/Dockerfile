FROM dart:3.14.4 AS compilar
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN dart pub get --enforce-lockfile
COPY bin bin
COPY lib lib
RUN dart compile exe bin/server.dart -o servidor

# Só o executável e o que ele precisa do sistema, sem usuário administrador
FROM scratch
COPY --from=compilar /runtime/ /
COPY --from=compilar /app/servidor /app/servidor
COPY skills /app/skills
WORKDIR /app
USER 1000
EXPOSE 8080
ENTRYPOINT ["/app/servidor"]
