// Renders [{template, data}] from the JSON file named by the first argument with
// Handlebars.js, printing [{output}] or [{error}] as JSON.

const fs = require('fs');
const Handlebars = require('handlebars');

const cases = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));

const results = cases.map(({ template, data }) => {
  try {
    return { output: Handlebars.create().compile(template)(data) };
  } catch (error) {
    return { error: error.message };
  }
});

process.stdout.write(JSON.stringify(results));
