// A Jest setup file for LiquidJS's own test suite: records every template its tests render
// with the default options, with its data, as JSON lines in $LIQUIDJS_CORPUS_OUT. See
// scripts/extract_liquidjs_corpus.sh.
const fs = require('fs')
const path = require('path')
const { Liquid } = require(path.join(process.cwd(), 'src/liquid'))

const out = process.env.LIQUIDJS_CORPUS_OUT
const defaults = signature(new Liquid().options)

function signature (options) {
  return JSON.stringify(options, (key, value) => (typeof value === 'function' ? undefined : value))
}

// Data that's only JSON: no functions, Dates, class instances or undefined.
function plain (value) {
  if (value === null || ['string', 'number', 'boolean'].includes(typeof value)) {
    return typeof value !== 'number' || Number.isFinite(value)
  }
  if (Array.isArray(value)) return value.every(plain)
  if (typeof value === 'object' && Object.getPrototypeOf(value) === Object.prototype) {
    return Object.values(value).every(plain)
  }
  return false
}

for (const method of ['parseAndRender', 'parseAndRenderSync']) {
  const original = Liquid.prototype[method]
  Liquid.prototype[method] = function (template, data, ...rest) {
    data = data || {}
    if (typeof template === 'string' && rest.length === 0 && plain(data) &&
        signature(this.options) === defaults && Object.keys(this.filters || {}).length >= 0) {
      const name = expect.getState().currentTestName
      const file = path.relative(process.cwd(), expect.getState().testPath)
      fs.appendFileSync(out, JSON.stringify({ file, name, template, data }) + '\n')
    }
    return original.call(this, template, data, ...rest)
  }
}
