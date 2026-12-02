defmodule Handlebars.Liquid.Error do
  @moduledoc """
  A Liquid template that can't be converted. `line` counts from 1 and `column` from 1, in
  characters, as Solid reports them; `description` is `message` without the position.
  """

  defexception [:message, :description, :line, :column]
end
