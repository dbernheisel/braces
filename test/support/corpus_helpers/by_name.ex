defmodule Braces.CorpusHelpers.ByName do
  @moduledoc """
  The Handlebars.js spec's `helper`, `helperMissing` and `blockHelperMissing` that write their
  name, whatever their arguments: `function() { return 'ran: ' + arguments[arguments.length - 1].name; }`.
  """
  use Braces.Handlebars.Helpers

  def helper(options), do: "ran: " <> options.name
  def helper(_param, options), do: helper(options)

  def helperMissing(options), do: "helper missing: " <> options.name
  def helperMissing(_param, options), do: helperMissing(options)

  def blockHelperMissing(options), do: "missing: " <> options.name
  def blockHelperMissing(_context, options), do: blockHelperMissing(options)
end
