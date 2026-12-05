package config

import (
	"errors"
	"os"
	"strconv"
	"strings"
)

type Environment string

const (
	Development Environment = "development"
	Production  Environment = "production"
)

type Config struct {
	Env         Environment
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
	env := Environment(os.Getenv("APP_ENV"))
	switch env {
	case "":
		env = Development
	case Development, Production:
	default:
		return Config{}, errors.New("APP_ENV must be development or production")
	}
	return Config{
		Env:         env,
		Server:      ServerConfig{Port: port},
		DatabaseURL: databaseURL,
	}, nil
}
