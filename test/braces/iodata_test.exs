defmodule Braces.IodataTest do
  use ExUnit.Case, async: true

  for {language, module} <- [
        handlebars: Braces.Handlebars,
        mustache: Braces.Mustache,
        liquid: Braces.Liquid,
        jinja: Braces.Jinja,
        django: Braces.Django,
        nunjucks: Braces.Nunjucks,
        twig: Braces.Twig,
        tera: Braces.Tera,
        hubl: Braces.HubL,
        mailchimp: Braces.Mailchimp,
        mustachio: Braces.Mustachio
      ] do
    source = if language == :mailchimp, do: "Hi *|NAME|*!", else: "Hi {{NAME}}!"

    test "#{inspect(module)} renders to iodata through Braces and its language module" do
      language = unquote(language)
      module = unquote(module)
      source = unquote(source)

      assert %Braces.Template{source: ^source, template: %Braces.IR{}} =
               template = Braces.compile!(source, language: language)

      assert template == module.compile!(source)
      assert %Braces.IR{language: ^language} = Braces.parse!(source, language: language)
      assert to_string(template) == source

      data = %{"NAME" => "Ada"}
      assert {:ok, iodata} = module.to_iodata(template, data)
      assert is_list(iodata)
      assert IO.iodata_to_binary(iodata) == "Hi Ada!"
      assert Braces.to_iodata(template, data) == {:ok, iodata}
      assert Braces.render_to_string(source, data, language: language) == {:ok, "Hi Ada!"}
      assert module.render_to_string(template, data) == {:ok, "Hi Ada!"}
    end
  end
end
