package config

import (
	"errors"
	"os"
	"strconv"
	"strings"
)

type Config struct {
	Server      ServerConfig
	DatabaseURL string
}

type ServerConfig struct {
	Port int
}

func Load() (Config, error) {
	value, ok := os.LookupEnv("PORT")
	if !ok {
		return Config{}, errors.New("PORT is required")
	}

	port, err := strconv.Atoi(value)
	if err != nil || port < 1 || port > 65535 {
		return Config{}, errors.New("PORT must be an integer between 1 and 65535")
	}
	databaseURL := strings.TrimSpace(os.Getenv("DATABASE_URL"))
	if databaseURL == "" {
		return Config{}, errors.New("DATABASE_URL is required")
	}

	return Config{
		Server:      ServerConfig{Port: port},
		DatabaseURL: databaseURL,
	}, nil
}
