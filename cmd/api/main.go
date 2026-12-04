package main

import (
	"io"
	"log/slog"
	"net/http"
	"os"

	"github.com/AugustinSorel/gym-graphs/internal/config"
)

func main() {
	logger := slog.New(slog.NewJSONHandler(os.Stderr, nil))

	cfg, err := config.Load()
	if err != nil {
		logger.Error("invalid configuration", "error", err)
		os.Exit(1)
	}

	mux := http.NewServeMux()
	mux.HandleFunc("GET /hello", helloWorld)

	if err := run(logger, cfg.Server, mux); err != nil {
		logger.Error("API stopped with an error", "error", err)
		os.Exit(1)
	}
}

func helloWorld(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/plain; charset=utf-8")
	io.WriteString(w, "hello world\n")
}
