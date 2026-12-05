"""A pytest plugin for Jinja's own test suite: records each template its tests render from a
string with a default Environment, with its data, as JSON lines in $JINJA_CORPUS_OUT. See
scripts/extract_jinja_corpus.sh."""

import json
import os

import jinja2
from jinja2 import Environment, Template

OUT = os.environ["JINJA_CORPUS_OUT"]
SETTINGS = [
    "block_start_string", "block_end_string", "variable_start_string", "variable_end_string",
    "comment_start_string", "comment_end_string", "line_statement_prefix",
    "line_comment_prefix", "trim_blocks", "lstrip_blocks", "newline_sequence",
    "keep_trailing_newline", "autoescape", "undefined", "finalize", "optimized", "is_async",
]
DEFAULT = Environment()


def default(env):
    return (
        all(getattr(env, s) == getattr(DEFAULT, s) for s in SETTINGS)
        and not env.extensions
        and type(env) is Environment
        and env.filters == DEFAULT.filters
        and env.tests == DEFAULT.tests
        and env.globals.keys() == DEFAULT.globals.keys()
    )


def plain(value):
    if value is None or isinstance(value, (str, bool, int)):
        return True
    if isinstance(value, float):
        return value == value and value not in (float("inf"), float("-inf"))
    if type(value) is list:
        return all(plain(v) for v in value)
    if type(value) is dict:
        return all(type(k) is str and plain(v) for k, v in value.items())
    return False


test_name = None
original_from_string = Environment.from_string
original_render = Template.render


def from_string(self, source, globals=None, template_class=None):
    template = original_from_string(self, source, globals, template_class)
    if isinstance(source, str) and not globals and template_class in (None, Template):
        template._corpus_source = source
    return template


def render(self, *args, **kwargs):
    data = dict(*args, **kwargs)
    source = getattr(self, "_corpus_source", None)
    if source is not None and default(self.environment) and plain(data):
        with open(OUT, "a") as f:
            f.write(json.dumps({"name": test_name, "template": source, "data": data}) + "\n")
    return original_render(self, *args, **kwargs)


Environment.from_string = from_string
Template.render = render


def pytest_runtest_setup(item):
    global test_name
    test_name = item.nodeid
