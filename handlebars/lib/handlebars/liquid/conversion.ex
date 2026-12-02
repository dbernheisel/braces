defmodule Handlebars.Liquid.Conversion do
  @moduledoc """
  The result of `Handlebars.from_liquid/2`.

    * `ast` - the Handlebars template's `Handlebars.AST.Program`, as `Handlebars.parse/2` gives it
      for `handlebars`, without locations.
    * `handlebars` - the Handlebars template, printed from `ast` by `Handlebars.to_string/1`. It uses `{{{name}}}`, `#if` and `#each`, each with
      `else`, from Mailtrap's documented subset, and two pieces of core Handlebars syntax that
      list doesn't name: empty comments, `{{!}}`, which keep Handlebars from removing lines
      around block tags as Liquid doesn't, and `\\{{`, which writes a literal `{{`.
    * `values_template` - a Liquid template that computes the template's variables. Render it
      per recipient with the data the Liquid template would get, with Solid's default tags, and
      pass the result to `Handlebars.Liquid.variables/1`.
  """

  defstruct [:ast, :handlebars, :values_template]
end
