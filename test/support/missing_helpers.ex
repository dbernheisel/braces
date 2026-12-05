defmodule Braces.MissingHelpers do
  @moduledoc """
  `helperMissing` and `blockHelperMissing` that write how they're called, as `@js` does in
  Handlebars.js, where a missing value is `undefined`.
  """
  use Braces.Handlebars.Helpers

  alias Braces.Handlebars.Renderer

  @js %{
    "helperMissing" =>
      "function() { var o = arguments[arguments.length - 1]; return 'HM(' + o.name + ',' + (arguments.length - 1) + ',' + (typeof o.fn) + ')'; }",
    "blockHelperMissing" => "function(c, o) { return 'BHM(' + o.name + ',' + c + ')'; }"
  }

  def js, do: @js

  def helperMissing(options), do: "HM(#{options.name},0,#{fn_type(options)})"
  def helperMissing(_a, options), do: "HM(#{options.name},1,#{fn_type(options)})"

  def blockHelperMissing(nil, options), do: "BHM(#{options.name},undefined)"

  def blockHelperMissing(context, options),
    do: "BHM(#{options.name},#{Renderer.js_string(context)})"

  defp fn_type(%{fn: nil}), do: "undefined"
  defp fn_type(_options), do: "function"
end
