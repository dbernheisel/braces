defmodule Braces.Handlebars.AST.Decorator do
  @moduledoc """
  `{{* path params hash}}`.
  """
  defstruct [:path, :hash, :loc, params: [], escaped: true, strip: %{open: false, close: false}]
end
