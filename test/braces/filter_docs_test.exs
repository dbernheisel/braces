defmodule Braces.FilterDocsTest do
  use ExUnit.Case, async: true

  doctest Braces.Helpers
  doctest Braces.Django.Helpers
  doctest Braces.Jinja.Helpers
  doctest Braces.Liquid.Helpers
  doctest Braces.Twig.Helpers
end
