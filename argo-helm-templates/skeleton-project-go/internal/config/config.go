// Package config reads the service configuration from environment variables.
package config

import (
	"errors"
	"fmt"
	"log/slog"
	"os"
	"strconv"
	"time"
)

// maxShutdown is the default Kubernetes termination grace period.
const maxShutdown = 30 * time.Second

// Config holds the service configuration.
type Config struct {
	Port            int
	LogLevel        slog.Level
	ShutdownDelay   time.Duration
	ShutdownTimeout time.Duration
}

// Load reads the configuration. An unset or empty variable gets its default;
// the returned error names every invalid one.
func Load() (Config, error) {
	port, portErr := parsePort("PORT", "8080")
	level, levelErr := parseLevel("LOG_LEVEL", "info")
	delay, delayErr := parseDuration("SHUTDOWN_DELAY", "5s", 0)
	timeout, timeoutErr := parseDuration("SHUTDOWN_TIMEOUT", "20s", time.Millisecond)

	var sumErr error
	// Subtract instead of add, so that huge values cannot overflow.
	if delayErr == nil && timeoutErr == nil && delay >= maxShutdown-timeout {
		sumErr = fmt.Errorf("SHUTDOWN_DELAY (%s) plus SHUTDOWN_TIMEOUT (%s) must stay below %s", delay, timeout, maxShutdown)
	}

	if err := errors.Join(portErr, levelErr, delayErr, timeoutErr, sumErr); err != nil {
		return Config{}, fmt.Errorf("invalid configuration: %w", err)
	}
	return Config{Port: port, LogLevel: level, ShutdownDelay: delay, ShutdownTimeout: timeout}, nil
}

func env(key, fallback string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return fallback
}

func parsePort(key, fallback string) (int, error) {
	value := env(key, fallback)
	port, err := strconv.Atoi(value)
	if err != nil || port < 1 || port > 65535 {
		return 0, fmt.Errorf("%s must be a port number from 1 to 65535, got %q", key, value)
	}
	return port, nil
}

func parseLevel(key, fallback string) (slog.Level, error) {
	switch value := env(key, fallback); value {
	case "debug":
		return slog.LevelDebug, nil
	case "info":
		return slog.LevelInfo, nil
	case "warn":
		return slog.LevelWarn, nil
	case "error":
		return slog.LevelError, nil
	default:
		return 0, fmt.Errorf("%s must be debug, info, warn or error, got %q", key, value)
	}
}

func parseDuration(key, fallback string, minimum time.Duration) (time.Duration, error) {
	value := env(key, fallback)
	duration, err := time.ParseDuration(value)
	if err != nil {
		return 0, fmt.Errorf("%s must be a duration such as 5s, got %q", key, value)
	}
	if duration < minimum {
		return 0, fmt.Errorf("%s must be at least %s, got %q", key, minimum, value)
	}
	return duration, nil
}
