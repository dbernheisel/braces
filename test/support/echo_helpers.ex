defmodule Braces.EchoHelpers do
  @moduledoc """
  `echo`, a helper that writes its name, arguments, hash, whether it has a block and whether
  it's called in the root context as JSON, as `@js` does in Handlebars.js, for any number of
  arguments.
  """
  use Braces.Handlebars.Helpers

  @js """
  function() {
    var o = arguments[arguments.length - 1];
    var args = Array.prototype.slice.call(arguments, 0, -1);
    var hash = Object.keys(o.hash).sort().map(function(k) { return [k, o.hash[k]]; });
    return JSON.stringify([o.name, args, hash, typeof o.fn, o.data.root === this]);
  }
  """

  def js, do: @js

  def echo(options), do: json([], options)
  def echo(a, options), do: json([a], options)
  def echo(a, b, options), do: json([a, b], options)
  def echo(a, b, c, options), do: json([a, b, c], options)
  def echo(a, b, c, d, options), do: json([a, b, c, d], options)

  defp json(args, options) do
    hash = options.hash |> Enum.sort() |> Enum.map(&Tuple.to_list/1)
    fn_type = if options.fn, do: "function", else: "undefined"
    JSON.encode!([options.name, args, hash, fn_type, options.data["root"] == options.this])
  end
end
