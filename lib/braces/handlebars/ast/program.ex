defmodule Braces.Handlebars.AST.Program do
  @moduledoc """
  A list of statements: the template, or a block's body or `{{else}}` body. `chained` marks an `{{else if …}}` body.
  """
  defstruct [:loc, body: [], block_params: nil, chained: false]
end
