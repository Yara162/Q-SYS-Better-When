#!/bin/sh
# Build dist/BetterWhen.qplug: src/BetterWhen.lua with the About page's logo embedded.
set -e
cd "$(dirname "$0")/.."
mkdir -p dist
LOGO=$(base64 -w0 assets/smartspaces-logo-card.png)
LOGO="$LOGO" lua5.3 -e '
  local f = assert(io.open("src/BetterWhen.lua", "rb"))
  local s = f:read("a"); f:close()
  local line = "ABOUT_LOGO = ABOUT_LOGO or \"\""
  local i, j = s:find(line, 1, true)
  assert(i, "ABOUT_LOGO placeholder not found")
  io.write(s:sub(1, i - 1), "ABOUT_LOGO = \"", os.getenv("LOGO"), "\"", s:sub(j + 1))' > dist/BetterWhen.qplug
echo "wrote dist/BetterWhen.qplug ($(wc -c < dist/BetterWhen.qplug) bytes)"
