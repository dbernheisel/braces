#!/bin/sh
# Rebuilds test/fixtures/jinja from Jinja's own test suite: runs it with
# scripts/jinja_recorder.py, which records each template its tests render from a string with a
# default Environment and plain JSON data. Usage: scripts/extract_jinja_corpus.sh path/to/jinja,
# a checkout of the version in test/python/requirements.txt, with pytest and Jinja installed
# in its .venv (`uv venv && uv pip install -e . pytest`).
set -eu
checkout=$1
root=$(cd "$(dirname "$0")/.." && pwd)
fixtures=$root/test/fixtures/jinja
out=$(mktemp)
(cd "$checkout" && JINJA_CORPUS_OUT=$out PYTHONPATH="$root/scripts" .venv/bin/python -m pytest -q \
  -p jinja_recorder tests --ignore=tests/test_async.py --ignore=tests/test_async_filters.py >/dev/null)
mkdir -p "$fixtures"
cp "$checkout/LICENSE.txt" "$fixtures/LICENSE.txt"
python3 -I - "$out" "$fixtures/cases.json" <<'PY'
import json, sys
seen, cases = set(), []
for line in open(sys.argv[1]):
    case = json.loads(line)
    # A long template, such as test_elif_deep's thousand elifs, is kept once.
    key = json.dumps([case["template"], len(case["template"]) > 4096 or case["data"]], sort_keys=True)
    if key not in seen:
        seen.add(key)
        cases.append(case)
cases.sort(key=lambda c: c["name"])
with open(sys.argv[2], "w") as f:
    f.write("[\n" + ",\n".join(json.dumps(c, ensure_ascii=False) for c in cases) + "\n]\n")
print(len(cases), "cases")
PY
rm "$out"
