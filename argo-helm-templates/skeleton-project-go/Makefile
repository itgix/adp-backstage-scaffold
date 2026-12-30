# CI and developers call the same targets.

VERSION ?= dev
IMAGE ?= $(notdir $(shell go list -m)):$(VERSION)

# Minimum total test coverage, in percent.
MIN_COVERAGE ?= 60

# renovate: datasource=go depName=gotest.tools/gotestsum
GOTESTSUM_VERSION ?= v1.13.0
# renovate: datasource=go depName=github.com/boumenot/gocover-cobertura
GOCOVER_COBERTURA_VERSION ?= v1.6.0

.PHONY: lint test build run image

lint:
	golangci-lint run ./...

# The race detector needs cgo and a C compiler.
test:
	mkdir -p reports
	CGO_ENABLED=1 go run gotest.tools/gotestsum@$(GOTESTSUM_VERSION) --junitfile reports/junit.xml -- \
		-race -covermode=atomic -coverprofile=reports/coverage.out ./...
	go run github.com/boumenot/gocover-cobertura@$(GOCOVER_COBERTURA_VERSION) \
		< reports/coverage.out > reports/coverage.xml
	@go tool cover -func=reports/coverage.out | awk -v min="$(MIN_COVERAGE)" ' \
		$$1 == "total:" { found = 1; total = $$NF + 0 } \
		END { \
			if (!found) { print "no total coverage found"; exit 1 } \
			print "total coverage: " total "% (minimum " min "%)"; \
			if (total < min + 0) { print "coverage is below the minimum"; exit 1 } \
		}'

build:
	CGO_ENABLED=0 go build -trimpath -buildvcs=false \
		-ldflags="-s -w -buildid= -X main.version=$(VERSION)" -o bin/server ./cmd/server

run:
	go run ./cmd/server

image:
	docker build --build-arg VERSION=$(VERSION) -t $(IMAGE) .
