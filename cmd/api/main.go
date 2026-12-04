package main

import (
	"log/slog"
	"os"

	"github.com/AugustinSorel/gym-graphs/internal/config"
	"github.com/AugustinSorel/gym-graphs/internal/web"
)

func main() {
	logger := slog.New(slog.NewJSONHandler(os.Stderr, nil))

	cfg, err := config.Load()
	if err != nil {
		logger.Error("invalid configuration", "error", err)
		os.Exit(1)
	}

	router := web.NewRouter()

	if err := run(logger, cfg.Server, router); err != nil {
		logger.Error("API stopped with an error", "error", err)
		os.Exit(1)
	}
}
