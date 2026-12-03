// Renders [{template, data, options}] from the JSON file named by the first argument with
// Handlebars.js, printing [{output}] or [{error}] as JSON. options may hold:
//
// - `compile` and `runtime`: Handlebars.compile's options and the template function's options;
// - `textJoins: true`: Handlebars.js joins a block's outputs with JavaScript's `+`, so when a
//   block starts with unescaped numbers or booleans it adds them ({{{a}}}{{{b}}} with 1 and 2
//   gives 3). This joins them as text instead, as Handlebars.render/3 does;
// - `handlebarsParser: true`: parse with @handlebars/parser, the parser Handlebars.parse
//   ports, and render its AST, instead of parsing with the parser Handlebars.js bundles. Their
//   whitespace control differs in a few cases.
// - `partials`: partial name to source, parsed as the template is, and `helpers`: helper name
//   to JavaScript function source, evaluated with `Handlebars` in scope.

const fs = require('fs');
const Handlebars = require('handlebars');
const Parser = require('@handlebars/parser');

for (const method of ['log', 'info', 'warn', 'error', 'debug']) {
  console[method] = () => {};
}

const compiler = Handlebars.JavaScriptCompiler.prototype;
const appendToBuffer = compiler.appendToBuffer;
let textJoins = false;

compiler.appendToBuffer = function(source, location, explicit) {
  if (textJoins) {
    source = ['"" + ('].concat(Array.isArray(source) ? source : [source], [')']);
  }
  return appendToBuffer.call(this, source, location, explicit);
};

const cases = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));

const results = cases.map(({ template, data, options = {} }) => {
  textJoins = !!options.textJoins;
  try {
    const compileOptions = options.compile || {};
    const input = options.handlebarsParser ? Parser.parse(template) : template;
    if (options.handlebarsParser) compileOptions.ignoreStandalone = true;
    const env = Handlebars.create();
    const compiled = env.compile(input, compileOptions);
    const runtime = Object.assign({}, options.runtime || {});
    if (options.partials) {
      runtime.partials = options.handlebarsParser
        ? parsedPartials(env, options.partials, compileOptions)
        : options.partials;
    }
    if (options.helpers) runtime.helpers = helpers(options.helpers);
    return { output: String(compiled(data, runtime)).toWellFormed() };
  } catch (error) {
    return { error: error.message };
  }
});

function parsedPartials(env, partials, compileOptions) {
  return Object.fromEntries(
    Object.entries(partials).map(([name, source]) => [
      name,
      (context, options) => env.compile(Parser.parse(source), compileOptions)(context, options)
    ])
  );
}

function helpers(sources) {
  return Object.fromEntries(
    Object.entries(sources).map(([name, source]) => [
      name,
      new Function('Handlebars', 'return (' + source + ');')(Handlebars)
    ])
  );
}

process.stdout.write(JSON.stringify(results));
