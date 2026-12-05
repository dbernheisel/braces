defmodule Braces.EmailHelpers do
  @moduledoc """
  Helpers defined with `use Braces.Handlebars.Helpers`, for the tests.
  """
  use Braces.Handlebars.Helpers

  def shout(text, _options), do: String.upcase(text)

  def link(url, options) do
    Braces.Handlebars.safe(
      ~s(<a href="#{Braces.Handlebars.escape(url)}">#{options.fn.(options.this)}</a>)
    )
  end

  def join(options), do: join(", ", options)
  def join(separator, options), do: Enum.join(options.hash["items"] || [], separator)

  def __not_a_helper__(value), do: value
  def version, do: "1"
end
