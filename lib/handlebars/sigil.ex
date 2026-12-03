defmodule Handlebars.Sigil do
  @moduledoc """
  The `~HANDLEBARS` sigil: a Handlebars template compiled with your code, as HEEx compiles
  `~H`. It gives a `Handlebars.Template` whose `render` function was generated from the
  template, so `Handlebars.render/3` runs that code instead of reading the AST, and a path such
  as `{{user.name}}` looks up `:user` and `:name` in atom-keyed data without converting strings
  to atoms. It renders exactly as a template from `Handlebars.compile/2` does.

      iex> import Handlebars.Sigil
      iex> template = ~HANDLEBARS"Hi {{first_name}}!"
      iex> to_string(template)
      "Hi {{first_name}}!"
      iex> Handlebars.render_to_string(template, %{first_name: "Ana"})
      {:ok, "Hi Ana!"}

  In a module that uses `Handlebars`, the template calls the helpers and partials that
  `use Handlebars` gives (see `Handlebars.__using__/1`); elsewhere it has none. A template that
  doesn't parse, or that can't render whatever its data, such as `{{#if}}` without its
  argument, a decorator, or a helper or partial that isn't defined, raises a `CompileError` at
  its line in your file. The
  message gives the line and column in the template, then the template's line with a caret
  under the error:

      # lib/my_app/email.ex, line 3
      ~HANDLEBARS\"\"\"
      {{#if member}}
        Welcome back
      {{/unless}}
      \"\"\"
      # ** (CompileError) lib/my_app/email.ex:4: Handlebars template error: if doesn't match unless - 1:3
      #
      #     {{#if member}}
      #        ^

  In a module, each template's code is a hidden function of the module, named after a hash of
  that code, so the template can be kept in a module attribute. While the module compiles,
  before that function exists, such as in `@preview Handlebars.render!(@template, data)`,
  `Handlebars.render/3` reads the template's AST instead. An earlier version of the module that
  is still loaded, as after IEx's `r/1`, only has that function for the same template. Outside
  a module, such as in IEx, the code is an anonymous function.
  """

  alias Handlebars.{Compiler, Template}

  defmacro sigil_HANDLEBARS({:<<>>, meta, [source]}, _modifiers) when is_binary(source) do
    first_line = if Keyword.has_key?(meta, :indentation), do: 1, else: 0
    line = &(__CALLER__.line + first_line + &1 - 1)
    module = __CALLER__.module

    {ast, {args, body}} =
      Compiler.compile!(source, __CALLER__.file, line, Handlebars.__env__(module))

    Handlebars.register_inline_names(module, ast)

    render =
      if module && Module.open?(module) do
        name = define(module, args, body)
        quote do: &(unquote(module).unquote(name) / 2)
      else
        quote do: fn unquote_splicing(args) -> unquote(body) end
      end

    quote do
      %Template{source: unquote(source), ast: unquote(Macro.escape(ast)), render: unquote(render)}
    end
  end

  defp define(module, args, body) do
    unless Module.has_attribute?(module, :handlebars_templates) do
      Module.register_attribute(module, :handlebars_templates, accumulate: true)
      Module.put_attribute(module, :before_compile, __MODULE__)
    end

    hash =
      {args, body} |> :erlang.term_to_binary() |> :erlang.md5() |> Base.encode16(case: :lower)

    name = :"__handlebars_template_#{hash}__"

    unless List.keymember?(Module.get_attribute(module, :handlebars_templates), name, 0),
      do: Module.put_attribute(module, :handlebars_templates, {name, args, body})

    name
  end

  @doc false
  defmacro __before_compile__(env) do
    for {name, args, body} <- Module.get_attribute(env.module, :handlebars_templates) do
      quote do
        @doc false
        def unquote(name)(unquote_splicing(args)), do: unquote(body)
      end
    end
  end
end
