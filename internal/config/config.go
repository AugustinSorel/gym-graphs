package config

import (
	"errors"
	"net"
	"os"
	"strconv"
	"strings"

	"github.com/AugustinSorel/gym-graphs/internal/email"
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
	SMTP        SMTPConfig
	SES         SESConfig
}

type ServerConfig struct {
	Port int
}

type SMTPConfig struct {
	Host string
	Port int
	From email.EmailAddress
}

type SESConfig struct {
	Region string
	From   email.EmailAddress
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
	cfg := Config{
		Env:         env,
		Server:      ServerConfig{Port: port},
		DatabaseURL: databaseURL,
	}
	var from, fromKey string
	if env == Development {
		cfg.SMTP.Host = strings.TrimSpace(os.Getenv("SMTP_HOST"))
		if cfg.SMTP.Host == "" {
			return Config{}, errors.New("SMTP_HOST is required")
		}
		if net.ParseIP(cfg.SMTP.Host) == nil && strings.ContainsAny(cfg.SMTP.Host, " \t\r\n:/\\@?#") {
			return Config{}, errors.New("SMTP_HOST must be a hostname or IP address without a port")
		}
		value = os.Getenv("SMTP_PORT")
		if value == "" {
			return Config{}, errors.New("SMTP_PORT is required")
		}
		cfg.SMTP.Port, err = strconv.Atoi(value)
		if err != nil || cfg.SMTP.Port < 1 || cfg.SMTP.Port > 65535 {
			return Config{}, errors.New("SMTP_PORT must be an integer between 1 and 65535")
		}
		fromKey = "SMTP_FROM"
		from = os.Getenv(fromKey)
	} else {
		cfg.SES.Region = strings.TrimSpace(os.Getenv("AWS_REGION"))
		if cfg.SES.Region == "" {
			return Config{}, errors.New("AWS_REGION is required")
		}
		fromKey = "SES_FROM_ADDRESS"
		from = os.Getenv(fromKey)
	}
	if strings.TrimSpace(from) == "" {
		return Config{}, errors.New(fromKey + " is required")
	}
	address, err := email.ParseEmailAddress(from)
	if err != nil || string(address) != from {
		return Config{}, errors.New(fromKey + " must be a bare email address without CR or LF")
	}
	if env == Development {
		cfg.SMTP.From = address
	} else {
		cfg.SES.From = address
	}
	return cfg, nil
}
