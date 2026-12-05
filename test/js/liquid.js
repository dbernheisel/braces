// Renders [{template, data, options}] from the JSON file named by the first argument with
// LiquidJS, printing [{output}] or [{error}] as JSON. options may hold `filters`: filter name
// to JavaScript function source, and `templates`: the sources layouts and includes load, by
// name.

const fs = require('fs')
const { Liquid } = require('liquidjs')

const cases = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'))

const results = cases.map(({ template, data, options = {} }) => {
  try {
    const engine = new Liquid(options.templates ? { templates: options.templates } : {})
    for (const [name, source] of Object.entries(options.filters || {})) {
      engine.registerFilter(name, new Function('return (' + source + ');')())
    }
    return { output: String(engine.parseAndRenderSync(template, data)).toWellFormed() }
  } catch (error) {
    return { error: error.message }
  }
})

process.stdout.write(JSON.stringify(results))
