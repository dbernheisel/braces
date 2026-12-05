#!/bin/sh
# Rebuilds test/fixtures/liquidjs from LiquidJS's own test suite: runs it with
# scripts/liquidjs_recorder.js, which records each template its tests render with the default
# options and plain JSON data. Usage: scripts/extract_liquidjs_corpus.sh path/to/liquidjs,
# a checkout of the version in test/js/package.json with `npm ci` run in it.
set -eu
checkout=$1
fixtures=$(cd "$(dirname "$0")/.." && pwd)/test/fixtures/liquidjs
recorder=$(cd "$(dirname "$0")" && pwd)/liquidjs_recorder.js
out=$(mktemp)
(cd "$checkout" && LIQUIDJS_CORPUS_OUT=$out npx jest test/integration test/e2e/parse-and-render.spec.ts \
  test/e2e/issues.spec.ts --setupFilesAfterEnv "$recorder" >/dev/null 2>&1 || true)
mkdir -p "$fixtures"
cp "$checkout/LICENSE" "$fixtures/LICENSE"
node -e '
const fs = require("fs")
const seen = new Set()
const cases = fs.readFileSync(process.argv[1], "utf8").trim().split("\n").map(JSON.parse)
  .filter(c => !c.file.endsWith("dos.spec.ts"))
  // JSON.stringify escapes only lone surrogates, which UTF-8 cannot hold
  .filter(c => !/\\ud[89a-f]/i.test(JSON.stringify([c.template, c.data])))
  .filter(c => { const k = JSON.stringify([c.template, c.data]); return !seen.has(k) && seen.add(k) })
  .sort((a, b) => (a.file + a.name).localeCompare(b.file + b.name))
fs.writeFileSync(process.argv[2], "[\n" + cases.map(c => JSON.stringify(c)).join(",\n") + "\n]\n")
console.log(cases.length + " cases")
' "$out" "$fixtures/cases.json"
rm "$out"
