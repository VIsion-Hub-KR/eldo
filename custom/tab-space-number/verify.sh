#!/bin/zsh
exec node "${0:A:h}/check.mjs" "$HOME/.connect-ai/browser/bridge-ext"
