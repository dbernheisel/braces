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
    const compiled = Handlebars.create().compile(input, compileOptions);
    return { output: String(compiled(data, options.runtime || {})).toWellFormed() };
  } catch (error) {
    return { error: error.message };
  }
});

process.stdout.write(JSON.stringify(results));
