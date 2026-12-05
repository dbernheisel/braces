defmodule Braces.Handlebars.AST.PathExpression do
  @moduledoc """
  A path such as `foo.bar`, `../foo`, `this.foo` or `@index`. `head` is the first part, or a sub-expression for `(helper).foo`; `depth` counts `../`.
  """
  defstruct [:head, :original, :loc, data: false, this: false, depth: 0, parts: [], tail: []]
end
