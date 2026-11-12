# Go follows go.mod; tool versions and task execution are defined in mise.toml.
BUILDTAGS :=
export GOLANGCI_VERSION TFPLUGINDOCS_VERSION GOCOVER_VERSION

default: install

.PHONY: build dev build-deps ci install test test-ci precommit lint lint-ci docs docs-ci
build:
	@mise run go:build -- -o terraform-provider-crusoe .

dev:
	@mise run dev

build-deps:
	@mise install

ci:
	@GOFLAGS='$(GOFLAGS) "-tags=$(BUILDTAGS)"' mise run check:all

install:
	@mise exec -- go install ./cmd/terraform-provider-crusoe.go

test:
	@GO_TEST_BUILD_FLAGS='-count=1 -parallel=4' mise run go:test

test-ci:
	@mise run go:mod-tidy:check
	@GOFLAGS='$(GOFLAGS) "-tags=$(BUILDTAGS)"' mise run go:test:cover
	@GOFLAGS='$(GOFLAGS) "-tags=$(BUILDTAGS)"' mise run go:test:race

precommit:
	@mise run precommit

lint:
	@mise run go:lint:check

lint-ci:
	@mise run go:lint:check -- --timeout=20m0s ./...

docs:
	@mise run go:generate:check

docs-ci:
	@mise run docs:check

.PHONY: changelog changelog-preview changelog-check changelog-tags release-manifest release-check
changelog: ## Renders .changelog/ fragments since the last release tag into CHANGELOG.md, under the version they call for
	@mise exec -- scripts/changelog-build.sh

changelog-preview: ## Prints the next CHANGELOG.md section without editing the file
	@mise exec -- scripts/changelog-build.sh --dry-run

changelog-check: ## Validates a changelog fragment: make changelog-check FILE=.changelog/123.txt
	@mise exec -- scripts/changelog-check.sh $(FILE)

changelog-tags: ## Lists valid product tags for fragments from the docs repo
	@mise exec -- scripts/changelog-check.sh --tags

release-manifest: ## Prints release-manifest.json for the top CHANGELOG.md section
	@mise exec -- scripts/release-manifest.sh

release-check: ## Checks that the top CHANGELOG.md section matches the next release
	@mise exec -- scripts/release-check.sh
