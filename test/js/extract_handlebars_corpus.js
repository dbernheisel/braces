// Builds test/fixtures/handlebars_js_corpus.json from a handlebars.js checkout:
//
//   node test/js/extract_handlebars_corpus.js <handlebars.js checkout> test/fixtures/handlebars_js_corpus.json
//
// It runs the checkout's spec/*.js with stand-ins for mocha and chai, and keeps every
// template the specs parse or tokenize, and the templates of the Mustache spec in
// spec/mustache (a submodule), as spec.js skips them. Templates over 10,000 characters, the
// security specs' slow-regex inputs, are left out, as are those with lone UTF-16 surrogates, which
// have no UTF-8 form.
//
// For each template it records what @handlebars/parser, the parser Handlebars.parse ports,
// gives: the AST as JSON and printed, with and without whitespace control, or the parse
// error. Templates that a spec renders with plain JSON input and no helpers, partials or
// options are rendered by the handlebars package, Handlebars.js itself, under `renders`.
// Those rendered with helpers or string partials and no other options, and the Mustache
// spec's partials, are under `helper_renders`, with each helper's JavaScript source.
//
// test/js/package.json pins both packages; install them with `npm ci --prefix test/js`.

const fs = require('fs');
const path = require('path');
const Handlebars = require('handlebars');
const Parser = require('@handlebars/parser');
const base = require('handlebars/dist/cjs/handlebars/compiler/base');

const checkout = process.argv[2];
const output = process.argv[3];
const specDir = path.join(checkout, 'spec');
const templates = new Set();
const renders = [];
const helperRenders = [];

const parse = base.parse;
const parseWithoutProcessing = base.parseWithoutProcessing;

base.parse = function(input, options) {
  if (typeof input === 'string') templates.add(input);
  return parse.call(this, input, options);
};

base.parseWithoutProcessing = function(input, options) {
  if (typeof input === 'string') templates.add(input);
  return parseWithoutProcessing.call(this, input, options);
};

const lexer = Handlebars.Parser.lexer;
const setInput = lexer.setInput;

lexer.setInput = function(input) {
  if (typeof input === 'string') templates.add(input);
  return setInput.apply(this, arguments);
};

const anything = new Proxy(function() {}, {
  get: (_target, key) => (key === Symbol.toPrimitive ? () => '' : anything),
  apply: () => anything
});

function plainJSON(value) {
  if (value === null || ['string', 'number', 'boolean'].includes(typeof value)) return true;
  if (Array.isArray(value)) return value.every(plainJSON);
  if (typeof value === 'object' && Object.getPrototypeOf(value) === Object.prototype) {
    return Object.values(value).every(plainJSON);
  }
  return false;
}

function usable(template) {
  return typeof template === 'string' && template.length <= 10000 && template.isWellFormed();
}

function empty(object) {
  return !object || Object.keys(object).length === 0;
}

function recordRender(template, input, extras, helpers = {}, partials = {}) {
  if (!usable(template) || !plainJSON(input)) return;
  if (!extras.every(empty)) return;
  if (empty(helpers) && empty(partials)) {
    renders.push({ template: template, input: JSON.parse(JSON.stringify(input)) });
  } else if (
    Object.values(helpers).every(helper => typeof helper === 'function') &&
    Object.values(partials).every(partial => typeof partial === 'string' && usable(partial))
  ) {
    helperRenders.push({ template, input: JSON.parse(JSON.stringify(input)), helpers, partials });
  }
}

function Bench(template) {
  this.template = template;
  this.input = {};
  this.extras = [];
  this.helpers = {};
  this.partials = {};
}

Bench.prototype.withHelper = function(name, helper) {
  this.helpers[name] = helper;
  return this;
};

Bench.prototype.withHelpers = function(helpers) {
  Object.assign(this.helpers, helpers);
  return this;
};

Bench.prototype.withPartial = function(name, partial) {
  this.partials[name] = partial;
  return this;
};

Bench.prototype.withPartials = function(partials) {
  Object.assign(this.partials, partials);
  return this;
};

['withDecorator', 'withDecorators'].forEach(method => {
  Bench.prototype[method] = function() {
    this.extras.push({ [method]: true });
    return this;
  };
});

Bench.prototype.withInput = function(input) {
  this.input = input;
  return this;
};

Bench.prototype.withCompileOptions = function(options) {
  this.extras.push(options);
  return this;
};

Bench.prototype.withRuntimeOptions = function(options) {
  this.extras.push(options);
  return this;
};

Bench.prototype.withMessage = function() {
  return this;
};

Bench.prototype.toCompileTo = function() {
  recordRender(this.template, this.input, this.extras, this.helpers, this.partials);
  try {
    Handlebars.create().compile(this.template, {})(this.input);
  } catch (_error) {
    return;
  }
};

Bench.prototype.toThrow = function() {
  try {
    Handlebars.create().compile(this.template, {})(this.input);
  } catch (_error) {
    return;
  }
};

function compileTo(template, hashOrArray) {
  let input = hashOrArray;
  let helpers = {};
  let partials = {};
  let extras = [];

  if (Array.isArray(hashOrArray)) {
    [input, helpers, partials] = hashOrArray;
    extras = hashOrArray
      .slice(3)
      .filter(option => option != null && option !== false)
      .map(option => (typeof option === 'object' ? option : { option }));
  }

  recordRender(template, input || {}, extras, helpers || {}, partials || {});
  try {
    Handlebars.create().compile(template)(input || {});
  } catch (_error) {
    return;
  }
}

const suites = [];

global.describe = function(_name, body) {
  const suite = { beforeEach: [], afterEach: [], tests: [] };
  suites.push(suite);
  try {
    body.call(anything);
  } catch (_error) {
    // A suite that needs something this runner doesn't have
  }
  suites.pop();

  suite.tests.forEach(test => {
    const hooks = suites.concat([suite]);
    try {
      hooks.forEach(s => s.beforeEach.forEach(hook => hook.call(anything, () => {})));
      test.call(anything, () => {});
      hooks.forEach(s => s.afterEach.forEach(hook => hook.call(anything, () => {})));
    } catch (_error) {
      // The stand-ins don't assert, so a failure here is a spec needing more than JSON
    }
  });
};

global.describe.skip = () => {};
global.it = (_name, test) => suites[suites.length - 1].tests.push(test);
global.it.skip = () => {};
global.beforeEach = hook => suites[suites.length - 1].beforeEach.push(hook);
global.afterEach = hook => suites[suites.length - 1].afterEach.push(hook);
global.before = global.beforeEach;
global.after = () => {};
global.expect = anything;
global.sinon = anything;
global.equals = global.equal = () => {};
global.shouldThrow = callback => {
  try {
    callback();
  } catch (_error) {
    return;
  }
};
global.expectTemplate = template => new Bench(template);
global.shouldCompileTo = compileTo;
global.shouldCompileToWithPartials = (template, hashOrArray) => compileTo(template, hashOrArray);
global.Handlebars = Handlebars;
global.CompilerContext = {
  compile: (template, options) => Handlebars.create().compile(template, options),
  compileWithPartial: (template, options) => Handlebars.create().compile(template, options)
};

const root = { beforeEach: [() => (global.handlebarsEnv = Handlebars.create())], afterEach: [], tests: [] };
suites.push(root);

const files = fs
  .readdirSync(specDir)
  .filter(file => file.endsWith('.js') && file !== 'spec.js')
  .sort();

const consoleMethods = ['log', 'info', 'warn', 'error'].map(method => [method, console[method]]);
consoleMethods.forEach(([method]) => (console[method] = () => {}));

files.forEach(file => {
  try {
    require(path.join(specDir, file));
  } catch (_error) {
    // A spec file that needs the browser or the build
  }
});

const mustacheDir = path.join(specDir, 'mustache', 'specs');

fs.readdirSync(mustacheDir)
  .filter(file => file.endsWith('.json') && file !== '~lambdas.json')
  .forEach(file => {
    JSON.parse(fs.readFileSync(path.join(mustacheDir, file))).tests.forEach(test => {
      [test.template].concat(Object.values(test.partials || {})).forEach(template => {
        if (!/\{\{=/.test(template)) templates.add(template);
      });
      if (test.partials && !/\{\{=/.test(test.template)) {
        recordRender(test.template, test.data, [], {}, test.partials);
      }
    });
  });

base.parse = parse;
base.parseWithoutProcessing = parseWithoutProcessing;
lexer.setInput = setInput;
consoleMethods.forEach(([method, original]) => (console[method] = original));

function parsed(parse, template, withAST) {
  try {
    const ast = parse(template);
    const print = { print: Parser.print(ast) };
    return withAST ? Object.assign({ ast: JSON.parse(JSON.stringify(ast)) }, print) : print;
  } catch (error) {
    return { error: error.message };
  }
}

const parses = Array.from(templates)
  .filter(usable)
  .sort()
  .map(template => ({
    template: template,
    parse: parsed(Parser.parse, template, true),
    parse_without_processing: parsed(Parser.parseWithoutProcessing, template, false)
  }));

const seen = new Set();
const rendered = renders
  .filter(({ template, input }) => {
    const key = JSON.stringify([template, input]);
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  })
  .map(({ template, input }) => {
    try {
      return { template: template, input: input, output: Handlebars.create().compile(template)(input) };
    } catch (error) {
      return { template: template, input: input, error: error.message };
    }
  });

const renderedWithHelpers = helperRenders
  .filter(({ template, input, helpers, partials }) => {
    const key = JSON.stringify([template, input, helperSources(helpers), partials]);
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  })
  .map(({ template, input, helpers, partials }) => {
    const render = { template, input, helpers: helperSources(helpers), partials };
    try {
      const output = Handlebars.create().compile(template)(JSON.parse(JSON.stringify(input)), {
        helpers,
        partials
      });
      return Object.assign(render, { output: output });
    } catch (error) {
      return Object.assign(render, { error: error.message });
    }
  });

function helperSources(helpers) {
  return Object.fromEntries(Object.entries(helpers).map(([name, helper]) => [name, String(helper)]));
}

function lines(entries) {
  return '[\n' + entries.map(entry => JSON.stringify(entry)).join(',\n') + '\n]';
}

fs.writeFileSync(
  output,
  '{"source": ' +
    JSON.stringify(
      'Templates from handlebars.js ' +
        Handlebars.VERSION +
        ' spec/*.js and its Mustache spec; parses by @handlebars/parser 2.2.4, renders by handlebars ' +
        Handlebars.VERSION
    ) +
    ',\n"parses": ' +
    lines(parses) +
    ',\n"renders": ' +
    lines(rendered) +
    ',\n"helper_renders": ' +
    lines(renderedWithHelpers) +
    '}\n'
);
