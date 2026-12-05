defmodule Braces.Handlebars.Sigil do
  @moduledoc """
  The `~HBS` sigil: a Handlebars template compiled with your code, as HEEx compiles
  `~H`. It gives a `Braces.Handlebars.Template` whose `render` function was generated from the
  template, so `Braces.Handlebars.render/3` runs that code instead of reading the AST, and a path such
  as `{{user.name}}` looks up `:user` and `:name` in atom-keyed data without converting strings
  to atoms. It renders exactly as a template from `Braces.Handlebars.compile/2` does.

      iex> import Braces.Handlebars.Sigil
      iex> template = ~HBS"Hi {{first_name}}!"
      iex> to_string(template)
      "Hi {{first_name}}!"
      iex> Braces.Handlebars.render_to_string(template, %{first_name: "Ana"})
      {:ok, "Hi Ana!"}

  In a module that uses `Braces.Handlebars`, the template calls the helpers and partials that
  `use Braces.Handlebars` gives (see `Braces.Handlebars.__using__/1`); elsewhere it has none. A template that
  doesn't parse, or that can't render whatever its data, such as `{{#if}}` without its
  argument, a decorator, or a helper or partial that isn't defined, raises a `CompileError` at
  its line in your file. The
  message gives the line and column in the template, then the template's line with a caret
  under the error:

      # lib/my_app/email.ex, line 3
      ~HBS\"\"\"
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
  before that function exists, such as in `@preview Braces.Handlebars.render!(@template, data)`,
  `Braces.Handlebars.render/3` reads the template's AST instead. An earlier version of the module that
  is still loaded, as after IEx's `r/1`, only has that function for the same template. Outside
  a module, such as in IEx, the code is an anonymous function.
  """

  alias Braces.Handlebars.{Compiler, Template}

  defmacro sigil_HBS({:<<>>, meta, [source]}, _modifiers) when is_binary(source) do
    line = __line__(meta, __CALLER__)
    module = __CALLER__.module

    {ast, function} =
      Compiler.compile!(source, __CALLER__.file, line, Braces.Handlebars.__env__(module))

    Braces.Handlebars.register_inline_names(module, ast)
    __template__(source, ast, function, __CALLER__)
  end

  @doc false
  # The line in the caller's file of each line of a sigil's template.
  def __line__(meta, caller) do
    first_line = if Keyword.has_key?(meta, :indentation), do: 1, else: 0
    &(caller.line + first_line + &1 - 1)
  end

  @doc false
  # A `Braces.Handlebars.Template` whose render function is compiled into the caller.
  def __template__(source, ast, {args, body}, caller) do
    module = caller.module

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
    unless Module.has_attribute?(module, :braces_templates) do
      Module.register_attribute(module, :braces_templates, accumulate: true)
      Module.put_attribute(module, :before_compile, __MODULE__)
    end

    hash =
      {args, body} |> :erlang.term_to_binary() |> :erlang.md5() |> Base.encode16(case: :lower)

    name = :"__handlebars_template_#{hash}__"

    unless List.keymember?(Module.get_attribute(module, :braces_templates), name, 0),
      do: Module.put_attribute(module, :braces_templates, {name, args, body})

    name
  end

  @doc false
  defmacro __before_compile__(env) do
    for {name, args, body} <- Module.get_attribute(env.module, :braces_templates) do
      quote do
        @doc false
        def unquote(name)(unquote_splicing(args)), do: unquote(body)
      end
    end
  end
end
