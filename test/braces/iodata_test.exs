defmodule Braces.IodataTest do
  use ExUnit.Case, async: true

  for language <- [
        Braces.Handlebars,
        Braces.Mustache,
        Braces.Liquid,
        Braces.Jinja,
        Braces.Django,
        Braces.Nunjucks,
        Braces.Twig,
        Braces.Tera,
        Braces.HubL,
        Braces.Mailchimp,
        Braces.Mustachio
      ] do
    source = if language == Braces.Mailchimp, do: "Hi *|NAME|*!", else: "Hi {{NAME}}!"

    test "#{inspect(language)} renders to iodata" do
      language = unquote(language)
      template = language.compile!(unquote(source))
      data = %{"NAME" => "Ada"}

      assert {:ok, iodata} = language.to_iodata(template, data)
      assert is_list(iodata)
      assert IO.iodata_to_binary(iodata) == "Hi Ada!"
      assert Braces.to_iodata(template, data) == {:ok, iodata}
      assert language.render_to_string(template, data) == {:ok, "Hi Ada!"}
    end
  end
end
