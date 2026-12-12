#!/bin/zsh
set -eu
setopt extendedglob
cd "$(dirname "$0")/.."
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
swiftc -target "$(uname -m)-apple-macos13.0" Sources/*.swift~Sources/main.swift Tests/main.swift -o "$out/check"
"$out/check"
