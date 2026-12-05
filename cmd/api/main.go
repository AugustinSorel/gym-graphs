package main

import (
	"context"
	"io/fs"
	"log/slog"
	"os"
	"time"

	"github.com/AugustinSorel/gym-graphs/internal/config"
	"github.com/AugustinSorel/gym-graphs/internal/database"
	"github.com/AugustinSorel/gym-graphs/internal/web"
	"github.com/AugustinSorel/gym-graphs/internal/web/assets"
	"github.com/jackc/pgx/v5/pgxpool"
)

func main() {
	logger := slog.New(slog.NewJSONHandler(os.Stderr, nil))
	slog.SetDefault(logger)

	cfg, err := config.Load()
	if err != nil {
		logger.Error("invalid configuration", "error", err)
		os.Exit(1)
	}

	assetFiles, err := fs.Sub(assets.Files, "public")
	if err != nil {
		logger.Error("load embedded assets", "error", err)
		os.Exit(1)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	pool, err := pgxpool.New(ctx, cfg.DatabaseURL)
	if err != nil {
		cancel()
		logger.Error("could not configure database connection")
		os.Exit(1)
	}
	if err := pool.Ping(ctx); err != nil {
		cancel()
		pool.Close()
		logger.Error("could not connect to database", "error", err)
		os.Exit(1)
	}
	cancel()
	defer pool.Close()

	router := web.NewRouter(assetFiles, database.New(pool), cfg.Env)

	if err := run(logger, cfg.Server, router); err != nil {
		logger.Error("API stopped with an error", "error", err)
		os.Exit(1)
	}
}
