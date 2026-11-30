#!/bin/sh
# ai-kit: installed by init-project in .githooks/pre-commit (git config core.hooksPath .githooks).
# The checks live in the script below; another hook tool (Husky, lefthook...) calls the same line.
exec "$(git rev-parse --show-toplevel)/.claude/skills/learn-skill/scripts/pre-commit-check.sh"
