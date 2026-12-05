defmodule Braces.SendGridTest do
  use ExUnit.Case, async: true

  defp render(source, data) do
    {:ok, rendered} =
      Braces.Handlebars.render_to_string(Braces.Handlebars.compile!(source), data,
        helpers: Braces.SendGrid
      )

    rendered
  end

  test "formatDate, as SendGrid's documentation shows it" do
    data = %{"at" => "2020-01-01T23:00:00.000Z"}

    assert render(~s({{formatDate at "MMMM DD, YYYY h:mm:ss A"}}), data) ==
             "January 01, 2020 11:00:00 PM"

    assert render(~s({{formatDate at "MMMM DD, YYYY h:mm:ss A" "-0800"}}), data) ==
             "January 01, 2020 3:00:00 PM"

    assert render(
             ~s({{formatDate at "dddd ddd MMM M D YY HH H hh mm m ss s a ZZ Z" "-08:00"}}),
             data
           ) ==
             "Wednesday Wed Jan 1 1 20 15 15 03 00 0 00 0 pm -0800 -08:00"

    assert render(~s({{formatDate at "YYYY-MM-DD"}}), %{"at" => 1_577_919_600_000}) ==
             "2020-01-01"

    assert render(~s({{formatDate at "YYYY"}}), %{"at" => "not a date"}) == ""
  end

  test "comparisons, with else" do
    assert render(~s({{#equals 3 "3"}}y{{else}}n{{/equals}}), %{}) == "y"
    assert render(~s({{#equals a "x"}}y{{else}}n{{/equals}}), %{"a" => "y"}) == "n"
    assert render(~s({{#notEquals 3 "3"}}y{{else}}n{{/notEquals}}), %{}) == "n"
    assert render("{{#greaterThan a 2}}y{{else}}n{{/greaterThan}}", %{"a" => 3}) == "y"
    assert render("{{#lessThan a 2}}y{{else}}n{{/lessThan}}", %{"a" => 3}) == "n"
  end

  test "and and or: missing, false, \"\" and 0 are false" do
    assert render("{{#and a b}}y{{else}}n{{/and}}", %{"a" => 1, "b" => "x"}) == "y"
    assert render("{{#and a b}}y{{else}}n{{/and}}", %{"a" => 1, "b" => 0}) == "n"
    assert render(~s({{#or a b ""}}y{{else}}n{{/or}}), %{"a" => "", "b" => 0}) == "n"
    assert render("{{#or a b}}y{{else}}n{{/or}}", %{"b" => -1}) == "y"
  end

  test "length and insert" do
    assert render("{{length s}} {{length l}} {{length n}}", %{
             "s" => "a😀",
             "l" => [1, 2],
             "n" => 5
           }) == "3 2 0"

    assert render("{{#greaterThan (length cart) 0}}full{{else}}empty{{/greaterThan}}", %{
             "cart" => []
           }) ==
             "empty"

    assert render(~s({{insert name "default=Customer"}} {{insert other "you"}}), %{"other" => ""}) ==
             "Customer you"

    assert render(~s({{insert name "default=Customer"}}), %{"name" => "Ada"}) == "Ada"
  end
end
