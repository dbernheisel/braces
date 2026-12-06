defmodule Braces.JSONTest do
  use ExUnit.Case, async: true

  describe "decode_json/1" do
    test "keeps the order of keys in nested objects, with JSON.parse's rule for repeated keys" do
      json = ~s({"z": [{"y": 1, "x": {}}, []], "a": {"10": 1, "9": 2, "a": 3, "10": 4}}\n)

      assert Braces.decode_json(json) ==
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
        assert Braces.decode_json(json) == JSON.decode(json), inspect(json)
      end
    end
  end

  test "map decoding supplies nested data to any language" do
    assert {:ok, data} = Braces.decode_json(~s({"user": {"name": "Ada"}}), objects: :maps)

    for language <- [
          :handlebars,
          :mustache,
          :liquid,
          :jinja,
          :django,
          :nunjucks,
          :twig,
          :tera,
          :hubl,
          :mustachio
        ] do
      assert Braces.render_to_string("{{user.name}}", data, language: language) == {:ok, "Ada"}
    end

    assert {:ok, "Ada"} =
             Braces.render_to_string("*|NAME|*", %{"NAME" => data["user"]["name"]},
               language: :mailchimp
             )
  end
end
