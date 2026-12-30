package config

import (
	"log/slog"
	"strings"
	"testing"
	"time"
)

func setEnv(t *testing.T, env map[string]string) {
	t.Helper()
	// Clear every variable first, so the caller's environment cannot change the result.
	for _, key := range []string{"PORT", "LOG_LEVEL", "SHUTDOWN_DELAY", "SHUTDOWN_TIMEOUT"} {
		t.Setenv(key, env[key])
	}
}

func TestLoad(t *testing.T) {
	defaults := Config{
		Port:            8080,
		LogLevel:        slog.LevelInfo,
		ShutdownDelay:   5 * time.Second,
		ShutdownTimeout: 20 * time.Second,
	}
	with := func(change func(*Config)) Config {
		cfg := defaults
		change(&cfg)
		return cfg
	}

	tests := []struct {
		name string
		env  map[string]string
		want Config
	}{
		{"defaults", nil, defaults},
		{"port", map[string]string{"PORT": "9000"}, with(func(c *Config) { c.Port = 9000 })},
		{"debug", map[string]string{"LOG_LEVEL": "debug"}, with(func(c *Config) { c.LogLevel = slog.LevelDebug })},
		{"warn", map[string]string{"LOG_LEVEL": "warn"}, with(func(c *Config) { c.LogLevel = slog.LevelWarn })},
		{"error", map[string]string{"LOG_LEVEL": "error"}, with(func(c *Config) { c.LogLevel = slog.LevelError })},
		{"no delay", map[string]string{"SHUTDOWN_DELAY": "0s"}, with(func(c *Config) { c.ShutdownDelay = 0 })},
		{"timeout", map[string]string{"SHUTDOWN_TIMEOUT": "10s"}, with(func(c *Config) { c.ShutdownTimeout = 10 * time.Second })},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			setEnv(t, tt.env)
			got, err := Load()
			if err != nil {
				t.Fatalf("Load() error = %v", err)
			}
			if got != tt.want {
				t.Errorf("Load() = %+v, want %+v", got, tt.want)
			}
		})
	}
}

func TestLoadInvalid(t *testing.T) {
	tests := []struct {
		name string
		env  map[string]string
		want []string
	}{
		{"port not a number", map[string]string{"PORT": "http"}, []string{"PORT"}},
		{"port out of range", map[string]string{"PORT": "65536"}, []string{"PORT"}},
		{"unknown log level", map[string]string{"LOG_LEVEL": "verbose"}, []string{"LOG_LEVEL"}},
		{"delay without unit", map[string]string{"SHUTDOWN_DELAY": "5"}, []string{"SHUTDOWN_DELAY"}},
		{"negative delay", map[string]string{"SHUTDOWN_DELAY": "-1s"}, []string{"SHUTDOWN_DELAY"}},
		{"zero timeout", map[string]string{"SHUTDOWN_TIMEOUT": "0s"}, []string{"SHUTDOWN_TIMEOUT"}},
		{"shutdown too long", map[string]string{"SHUTDOWN_DELAY": "10s"}, []string{"must stay below 30s"}},
		{"every error is reported", map[string]string{"PORT": "0", "LOG_LEVEL": "x"}, []string{"PORT", "LOG_LEVEL"}},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			setEnv(t, tt.env)
			_, err := Load()
			if err == nil {
				t.Fatal("Load() error = nil, want an error")
			}
			for _, want := range tt.want {
				if !strings.Contains(err.Error(), want) {
					t.Errorf("Load() error = %q, want it to contain %q", err, want)
				}
			}
		})
	}
}
