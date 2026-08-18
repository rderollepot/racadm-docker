# racadm-docker — build the container image and install the wrapper.

IMAGE    ?= racadm:latest
PLATFORM ?= linux/amd64
PREFIX   ?= $(HOME)/.local

.PHONY: help build install uninstall check clean

help: ## Show this help
	@grep -E '^[a-z-]+:.*?## ' $(MAKEFILE_LIST) \
	  | awk 'BEGIN{FS=":.*?## "}{printf "  %-10s %s\n", $$1, $$2}'

build: ## Build the racadm image (slow: pulls the Dell repo, ~10 min)
	docker build --platform=$(PLATFORM) -t $(IMAGE) .

install: ## Symlink bin/racadm into PREFIX/bin (default ~/.local/bin)
	@mkdir -p $(PREFIX)/bin
	ln -sf $(CURDIR)/bin/racadm $(PREFIX)/bin/racadm
	@echo "installed: $(PREFIX)/bin/racadm -> $(CURDIR)/bin/racadm"

uninstall: ## Remove the installed wrapper
	rm -f $(PREFIX)/bin/racadm

# `image inspect` alone is not proof of absence: a Docker Desktop VM
# resuming from Resource Saver denies a tag that `image ls` still lists.
check: ## Verify the image is present and racadm answers
	@docker image inspect $(IMAGE) >/dev/null 2>&1 \
	  || [ -n "$$(docker image ls -q $(IMAGE))" ] \
	  || { echo "image $(IMAGE) missing — run 'make build'"; exit 1; }
	docker run --rm --platform=$(PLATFORM) $(IMAGE) racadm version

clean: ## Delete the local image
	-docker image rm $(IMAGE)
