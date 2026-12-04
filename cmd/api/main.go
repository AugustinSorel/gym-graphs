package main

import (
	"io/fs"
	"log/slog"
	"os"

	"github.com/AugustinSorel/gym-graphs/internal/config"
	"github.com/AugustinSorel/gym-graphs/internal/web"
	"github.com/AugustinSorel/gym-graphs/internal/web/assets"
)

func main() {
	logger := slog.New(slog.NewJSONHandler(os.Stderr, nil))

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
	router := web.NewRouter(assetFiles)

	if err := run(logger, cfg.Server, router); err != nil {
		logger.Error("API stopped with an error", "error", err)
		os.Exit(1)
	}
}
