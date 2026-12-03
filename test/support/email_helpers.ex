defmodule Handlebars.EmailHelpers do
  @moduledoc """
  Helpers defined with `use Handlebars.Helpers`, for the tests.
  """
  use Handlebars.Helpers

  def shout(text, _options), do: String.upcase(text)

  def link(url, options) do
    Handlebars.safe(~s(<a href="#{Handlebars.escape(url)}">#{options.fn.(options.this)}</a>))
  end

  def join(options), do: join(", ", options)
  def join(separator, options), do: Enum.join(options.hash["items"] || [], separator)

  def __not_a_helper__(value), do: value
  def version, do: "1"
end
