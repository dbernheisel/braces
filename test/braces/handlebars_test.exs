defmodule HandlebarsTest do
  use ExUnit.Case, async: true

  doctest Braces.Handlebars
  doctest Braces.Handlebars.Printer

  describe "decode_json/1" do
    test "keeps the order of keys in nested objects, with JSON.parse's rule for repeated keys" do
      json = ~s({"z": [{"y": 1, "x": {}}, []], "a": {"10": 1, "9": 2, "a": 3, "10": 4}}\n)

      assert Braces.Handlebars.decode_json(json) ==
               {:ok,
                [{"z", [[{"y", 1}, {"x", %{}}], []]}, {"a", [{"10", 4}, {"9", 2}, {"a", 3}]}]}
    end

    test "decodes and fails as JSON.decode/1 does, apart from objects" do
      for json <- [
            "[1, 2.5, \"é\", true, null] \r\n\t",
            "{",
            "",
            "{} x",
            "[1]\u00a0",
            "{\"a\" 1}"
          ] do
        assert Braces.Handlebars.decode_json(json) == JSON.decode(json), inspect(json)
      end
    end
  end
end
