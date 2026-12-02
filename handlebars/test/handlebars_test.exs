defmodule HandlebarsTest do
  use ExUnit.Case
  doctest Handlebars

  test "greets the world" do
    assert Handlebars.hello() == :world
  end
end
