defmodule Handlebars.Liquid.Conversion do
  @moduledoc """
  The result of `Handlebars.Liquid.convert/2`.

    * `handlebars` - the Handlebars template, using only Mailtrap's subset: `{{{name}}}`,
      `#if` with `else`, and `#each` with `else`.
    * `values_template` - a Liquid template that computes the template's variables. Render it
      per recipient with the data the Liquid template would get, with Solid's default tags, and
      pass the result to `Handlebars.Liquid.variables/1`.
  """

  defstruct [:handlebars, :values_template]

  @type t :: %__MODULE__{handlebars: String.t(), values_template: String.t()}
end
