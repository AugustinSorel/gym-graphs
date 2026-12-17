{ pkgs, config, ... }:

{
  env = {
    DATABASE_URL = "postgres://" + builtins.getEnv "USER" + "@localhost:5432/gym_graphs";
    SECRET_KEY_BASE = "51ab65e573f8a9f5454c31327d917fbb04ea1594507f0b35d32af7f956a7c503";

    PORT = 8000;
    ENV = "dev";

    SMTP_HOST = "localhost";
    SMTP_PORT = "1025";
    SMTP_FROM = "noreply@localhost";

    GOOSE_DRIVER = "postgres";
    GOOSE_DBSTRING = config.env.DATABASE_URL;
    GOOSE_MIGRATION_DIR = "./migrations";
  };

  packages = with pkgs;[
    goose
    tailwindcss_4
  ];

  languages.gleam.enable = true;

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
    exec = "gleam run ./";
    restart.on = "never";
    watch = {
      paths = [
        ./src
        ./gleam.toml
        ./manifest.toml
      ];
      extensions = [ "gleam" "toml" "css" ];
    };
  };

  processes.sql = {
    exec = "gleam run -m squirrel";
    watch = {
      paths = [ ./src ];
      extensions = [ "sql" ];
    };
  };

  processes.styles = {
    exec = "tailwindcss -i ./src/styles.css  -o ./priv/static/styles.css";
    watch = {
      paths = [ ./src ];
      extensions = [ "gleam" "css" ];
    };
  };
}
