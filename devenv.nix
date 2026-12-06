{ pkgs, config, ... }:

{
  env = {
    PORT = 8000;
    APP_ENV = "development";

    GOOSE_DRIVER = "postgres";
    GOOSE_DBSTRING = config.env.DATABASE_URL;
    GOOSE_MIGRATION_DIR = "./migrations";

    DATABASE_URL = "postgres://127.0.0.1:5432/gym_graphs?sslmode=disable";

    SMTP_HOST = "127.0.0.1";
    SMTP_PORT = "1025";
    SMTP_FROM = "no-reply@gym-graphs.com";
  };

  packages = with pkgs; [
    goose
    tailwindcss_4
    templ
    sqlc

    golangci-lint-langserver
    golangci-lint
  ];

  languages.go = {
    enable = true;
  };

  services.mailpit = {
    enable = true;
  };

  services.postgres = {
    enable = true;
    package = pkgs.postgresql_19;
    listen_addresses = "127.0.0.1";
    initialDatabases = [
      {
        name = "gym_graphs";
      }
    ];
  };

  processes.api = {
    exec = "go run ./cmd/api";
    watch = {
      paths = [ ./cmd ./internal ./go.mod ./go.sum ];
      extensions = [ "go" "mod" "sum" "css" ];
    };
  };

  processes.css = {
    exec = "tailwindcss -i ./internal/web/assets/src/app.css -o ./internal/web/assets/public/app.css --watch=always";
  };

  processes.html = {
    exec = "templ generate";
    watch = {
      paths = [ ./internal/web ];
      extensions = [ "templ" ];
    };
  };
}
