if Code.ensure_loaded?(Solid) do
  defmodule Handlebars.Liquid.Conversion do
    @moduledoc """
    The result of `Handlebars.from_liquid/2`.

      * `ast` - the Handlebars template's `Handlebars.AST.Program`, as `Handlebars.parse/2` gives it
        for `handlebars`, without locations.
      * `handlebars` - the Handlebars template, printed from `ast` by `Handlebars.to_string/1`. It
        uses `{{{name}}}`, `#if` and `#each`, each with `else`, and two other pieces of core
        Handlebars syntax: empty comments, `{{!}}`, which keep Handlebars from removing lines
        around block tags as Liquid doesn't, and `\\{{`, which writes a literal `{{`.
      * `values_template` - a `Solid.Template` that computes the template's variables, built
        from the Liquid template's own parse tree. `Handlebars.Liquid.render_variables/3`
        renders it for one recipient.
    """

    defstruct [:ast, :handlebars, :values_template]
  end
end
