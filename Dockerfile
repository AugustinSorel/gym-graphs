FROM golang:1.26-alpine AS goose

RUN CGO_ENABLED=0 go install \
    -tags='no_clickhouse no_libsql no_mssql no_mysql no_sqlite3 no_vertica no_ydb' \
    -ldflags='-s -w' github.com/pressly/goose/v3/cmd/goose@v3.28.0

FROM node:24-alpine AS styles

WORKDIR /app
RUN npm install --no-audit --no-fund --save-exact \
    tailwindcss@4.3.3 @tailwindcss/cli@4.3.3
COPY src ./src
RUN npx tailwindcss -i ./src/styles.css -o ./styles.css --minify

FROM erlang:29-alpine AS build

RUN apk add --no-cache build-base git ca-certificates
COPY --from=ghcr.io/gleam-lang/gleam:v1.18.1-erlang-alpine /bin/gleam /usr/local/bin/gleam

WORKDIR /app
COPY gleam.toml manifest.toml ./
RUN gleam deps download
COPY src ./src
COPY priv ./priv
COPY --from=styles /app/styles.css ./priv/static/styles.css
RUN gleam export erlang-shipment

FROM erlang:29-alpine AS runtime

RUN apk add --no-cache ca-certificates \
    && addgroup -S app \
    && adduser -S -G app app

WORKDIR /app
COPY --from=build --chown=app:app /app/build/erlang-shipment ./
COPY --from=goose /go/bin/goose /usr/local/bin/goose
COPY migrations ./migrations

ENV ENV=prod
USER app
EXPOSE 8000
ENTRYPOINT ["/bin/sh", "-eu", "-c", "if [ \"${1:-}\" = \"run\" ]; then : \"${DATABASE_URL:?DATABASE_URL must be set}\"; GOOSE_DRIVER=postgres GOOSE_DBSTRING=\"$DATABASE_URL\" goose -env=none -dir /app/migrations up; fi; exec /bin/sh /app/entrypoint.sh \"$@\"", "--"]
CMD ["run"]
