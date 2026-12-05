defmodule Braces.Handlebars.AST.MustacheStatement do
  @moduledoc """
  `{{path params hash}}`; `escaped` is false for `{{{…}}}` and `{{&…}}`.
  """
  defstruct [:path, :hash, :loc, params: [], escaped: true, strip: %{open: false, close: false}]
end
