"""Renders [{template, data, templates}] from the JSON file named by the first argument with
Jinja, with a default Environment that loads `templates`, a map of names to sources, and has
the loopcontrols extension, `{% break %}` and `{% continue %}`, printing
[{output}] or [{error}] as JSON."""

import json
import sys

from jinja2 import DictLoader, Environment

results = []

for case in json.load(open(sys.argv[1])):
    try:
        env = Environment(
            loader=DictLoader(case.get("templates") or {}),
            extensions=["jinja2.ext.loopcontrols"],
        )
        results.append({"output": env.from_string(case["template"]).render(case["data"])})
    except Exception as error:
        results.append({"error": f"{type(error).__name__}: {error}"})

json.dump(results, sys.stdout)
