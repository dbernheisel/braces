defmodule Braces.Handlebars.ConversionHelpersTest do
  use ExUnit.Case, async: true

  defp render(source, data \\ %{}) do
    {:ok, rendered} =
      Braces.Handlebars.render_to_string(Braces.Handlebars.compile!(source), data,
        helpers: Braces.Handlebars.ConversionHelpers
      )

    rendered
  end

  test "comparisons treat numbers and numeric strings alike" do
    assert render(
             ~s({{eq "18" 18}} {{ne 1 "a"}} {{gt "10" 9}} {{gt "b" "a"}} {{lte 2 2}} {{lt nope 1}})
           ) ==
             "true true true true true false"
  end

  test "Python's truthiness in and, or, not and default" do
    data = %{"e" => [], "m" => %{}, "z" => 0, "s" => "x"}

    assert render(
             "{{not e}} {{not m}} {{not z}} {{or z s}} {{and s z}} {{default m \"d\"}} {{default z 1 undefined=true}}",
             data
           ) ==
             "true true true x 0 d 0"
  end

  test "in and is" do
    data = %{"l" => [1, "2"], "m" => %{"k" => 1}, "s" => "abc"}

    assert render(
             ~s({{in "2" l}} {{in "k" m}} {{in "b" s}} {{in "z" s}} {{is 4 "even"}} {{is s "string_startingwith" "ab"}}),
             data
           ) ==
             "true true true false true true"
  end

  test "text and lists" do
    data = %{"t" => " <b>Hello</b> world ", "l" => ["a", "b"]}

    assert render(
             ~S<{{trim (striptags t)}}|{{join l ", "}}|{{first l}}{{last l}}|{{replace "a-b" "-|+"}}|{{replace "aa" "a" "b"}}>,
             data
           ) ==
             "Hello world|a, b|ab|a+b|bb"

    assert render(
             ~s({{append "a" "b"}}{{prepend "a" "b"}} {{split "a,b" ","}} {{reverse l}} {{length t}}),
             data
           ) ==
             "abba a,b b,a 20"
  end

  test "numbers" do
    assert render(
             ~S<{{add 1 "2"}} {{subtract 1 3}} {{multiply 2 1.5}} {{divide 7 2}} {{divide 7.5 2}} {{modulo 7 3}} {{round 2.5}} {{round 2.345 2}} {{abs -3}} {{int "4.7"}} {{float 2}} {{floatformat 2.0}} {{floatformat 2.25 1}}>
           ) ==
             "3 -2 3 3 3.75 1 3 2.35 3 4 2 2 2.3"
  end

  test "date formats with PHP's and Django's characters" do
    data = %{"d" => "2016-02-01T16:06:08-05:00"}

    assert render(~S<{{date d "D, l jS F Y, \n\o\w g:i:s A (H) m/d/y N w z t L P"}}>, data) ==
             "Mon, Monday 1st February 2016, now 9:06:08 PM (21) 02/01/16 1 1 31 29 1 +00:00"

    assert render(~s({{date d "c U"}}), %{"d" => ~U[2020-01-01 00:00:00Z]}) ==
             "2020-01-01T00:00:00Z 1577836800"

    assert render(~s({{date d "Y"}}), %{"d" => "nope"}) == ""
  end
end
