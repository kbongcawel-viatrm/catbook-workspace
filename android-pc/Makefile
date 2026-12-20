SHELL := /bin/bash
.PHONY: help check install install-gui dry-run
help:
	@printf '%s\n' 'make check       - shell syntax and sanity checks' 'make dry-run     - validate Termux without installing' 'make install     - install minimal Alpine userspace' 'make install-gui - add optional GUI packages'
check:
	bash -n scripts/install-alpine.sh
	bash -n tests/sanity.sh
	bash tests/sanity.sh
install:
	bash scripts/install-alpine.sh
install-gui:
	bash scripts/install-alpine.sh --gui
dry-run:
	bash scripts/install-alpine.sh --dry-run
