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
      output = output(path, name)

      source =
        case path |> File.read!() |> module.convert() do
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
