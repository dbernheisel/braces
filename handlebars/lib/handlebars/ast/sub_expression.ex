defmodule Handlebars.AST.SubExpression do
  @moduledoc """
  `(path params hash)`.
  """
  defstruct [:path, :hash, :loc, params: []]
end
