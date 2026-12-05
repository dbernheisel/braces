if Code.ensure_loaded?(Phoenix.Template) do
  defmodule Braces.Phoenix do
    @moduledoc false
    # What the Phoenix engines of each language share: which files are HTML, and how their
    # output is given to Phoenix.

    @doc """
    `:html` when Phoenix escapes the file's format as HTML, as it decides for `.eex`
    templates, or `:text`. A file without a format, `welcome.hbs`, raises a `CompileError`.
    """
    def output(path, name) do
      extension = Path.extname(path)

      case path |> Path.rootname() |> Path.extname() do
        "." <> format ->
          if html_format?(format), do: :html, else: :text

        "" ->
          raise CompileError,
            file: path,
            line: 1,
            description:
              "template paths in Phoenix require the format extension, " <>
                "such as #{name}.html#{extension}, got: #{Path.basename(path)}"
      end
    end

    defp html_format?(format) do
      Phoenix.Template.format_encoder(format) == Phoenix.HTML.Engine or
        format in Enum.map(
          Application.get_env(:phoenix_template, :html_formats, []),
          &to_string/1
        )
    end

    @doc """
    Rendered output as Phoenix takes it: safe HTML, which Phoenix doesn't escape again, or text.
    """
    if Code.ensure_loaded?(Phoenix.Component) do
      def result(iodata, :html), do: Braces.Handlebars.HTML.__html__(%{html: {:safe, iodata}})
    else
      def result(iodata, :html), do: {:safe, iodata}
    end

    def result(iodata, :text), do: iodata

    @doc """
    Compiles a template that Braces renders by converting it with `module.convert/1`, rendered
    with `helpers`, as Phoenix's engines do.
    """
    def compile(path, name, module, language, helpers) do
      if module.__runtime__(),
        do: compile_ir(path, name, module, language, helpers),
        else: compile_handlebars(path, name, module, language, helpers)
    end

    # A language rendered from its Braces.IR: the IR is compiled into the module.
    defp compile_ir(path, name, module, language, helpers) do
      output = output(path, name)
      opts = [templates: &load(path, &1), escape: output != :text]

      ir =
        case path |> File.read!() |> Braces.Template.__ir__(module, opts) do
          {:ok, ir} -> ir
          {:error, error} -> compile_error!(path, language, error)
        end

      quote do
        case Braces.IR.Renderer.render(
               unquote(Macro.escape(ir)),
               var!(assigns),
               unquote(module.__runtime__()),
               helpers: unquote(helpers)
             ) do
          {:ok, iodata} -> Braces.Phoenix.result(iodata, unquote(output))
          {:error, error} -> raise error
        end
      end
    end

    defp compile_handlebars(path, name, module, language, helpers) do
      output = output(path, name)

      source =
        case path
             |> File.read!()
             |> Braces.Template.__convert__(module, templates: &load(path, &1)) do
          {:ok, source} -> source
          {:error, error} -> compile_error!(path, language, error)
        end

      env =
        Braces.Handlebars.Compiler.env(
          Braces.Handlebars.Renderer.helpers(helpers),
          [],
          if(helpers != [],
            do: quote(do: {Braces.Handlebars.Renderer.helpers(unquote(helpers)), %{}})
          )
        )

      {_ast, {args, body}} =
        Braces.Handlebars.Compiler.compile!(source, path, fn _line -> 1 end, env)

      quote do
        Braces.Handlebars.Phoenix.Engine.__render__(
          fn unquote_splicing(args) -> unquote(body) end,
          unquote(source),
          var!(assigns),
          unquote(output),
          strict: false
        )
      end
    end

    # A template that one extends or includes: its name is a path from the template's
    # directory, with or without the template's extensions (`.html.jinja`).
    defp load(path, name) do
      dir = Path.dirname(path)
      [_base | extensions] = path |> Path.basename() |> String.split(".")
      extension = Enum.map_join(extensions, &("." <> &1))

      [name, name <> extension]
      |> Enum.map(&Path.expand(&1, dir))
      |> Enum.find(&File.regular?/1)
      |> case do
        nil -> :error
        file -> {:ok, File.read!(file)}
      end
    end

    @doc """
    Raises a `CompileError` for a template in `language` that doesn't convert or parse.
    """
    def compile_error!(path, language, %{line: line, message: message}) do
      raise CompileError,
        file: path,
        line: line || 1,
        description: "#{language} template error: " <> message
    end

    @doc """
    Assigns with string keys, as Liquid reads its data, all the way down.
    """
    def string_keys(%_{} = struct) do
      if String.Chars.impl_for(struct),
        do: struct,
        else: struct |> Map.from_struct() |> string_keys()
    end

    def string_keys(map) when is_map(map),
      do: Map.new(map, fn {key, value} -> {to_string(key), string_keys(value)} end)

    def string_keys(list) when is_list(list), do: Enum.map(list, &string_keys/1)
    def string_keys(value), do: value
  end
end
