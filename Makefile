# Sets up a clone for development. Everything else is a notch Target:
# `notch project` lists them (`notch workspace` in a Workspace) and
# `notch run <target>` runs them.
.DEFAULT_GOAL := dev-setup
.PHONY: dev-setup

# The hooks path comes first, so it is set even when an install fails.
dev-setup:
	@git config core.hooksPath .githooks
	@bash scripts/install-notch.sh
	@dir="$${NOTCH_INSTALL_DIR:-$$HOME/.local/bin}"; \
	case ":$$PATH:" in \
		*":$${dir%/}:"* | *":$${dir%/}/:"*) ;; \
		*) echo "warning: $$dir is not on the PATH" >&2 ;; \
	esac
	@for tool in cmake ninja cc c++ clang-format; do \
		command -v "$$tool" >/dev/null || echo "warning: $$tool is not installed" >&2; \
	done
	@if command -v clang-format >/dev/null; then \
		expected="$$(cat .clang-format-version)"; \
		actual="$$(clang-format --version | sed -n 's/^.*clang-format version \([^ ]*\).*$$/\1/p')"; \
		if [ "$${actual%.*}" != "$${expected%.*}" ]; then \
			echo "warning: lint expects clang-format $$expected, not $${actual:-an unknown version}; other versions may format differently (pipx install clang-format==$$expected)" >&2; \
		fi; \
	fi
