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
      def result(iodata, :html), do: Braces.HTML.__html__(%{html: {:safe, iodata}})
    else
      def result(iodata, :html), do: {:safe, iodata}
    end

    def result(iodata, :text), do: iodata

    @doc """
    Compiles the language's IR and resolves layouts and includes from nearby files.
    """
    def compile(path, name, module, language, opts \\ []) do
      output = opts[:output] || output(path, name)
      opts = [templates: &load(path, &1, module), escape: output != :text]

      ir =
        case path |> File.read!() |> Braces.Template.__ir__(module, opts) do
          {:ok, ir} -> ir
          {:error, error} -> compile_error!(path, language, error)
        end

      quote do
        require Braces.Phoenix

        Braces.Phoenix.defer_ir(
          unquote(Macro.escape(ir)),
          unquote(Braces.HelperImports.calls(ir)),
          unquote(module.__runtime__()),
          unquote(output),
          unquote(path),
          var!(assigns)
        )
      end
    end

    @doc false
    defmacro defer_ir(ir, calls, runtime, output, path, assigns) do
      register(__CALLER__, assigns, {:ir, ir, calls, runtime, output, path})
    end

    @doc false
    defmacro render_handlebars(source, file, helpers, output, strict, assigns) do
      register(__CALLER__, assigns, {:handlebars, source, file, helpers, output, strict})
    end

    # Phoenix inserts the engine's macro in the generated function. Save its lexical
    # imports here, then compile the body after all of the module's functions are known.
    defp register(caller, assigns, template) do
      module = caller.module

      unless Module.has_attribute?(module, :braces_phoenix_templates) do
        Module.register_attribute(module, :braces_phoenix_templates, accumulate: true)
        Module.put_attribute(module, :before_compile, __MODULE__)
      end

      name =
        :"__braces_phoenix_#{length(Module.get_attribute(module, :braces_phoenix_templates))}__"

      Module.put_attribute(module, :braces_phoenix_templates, {name, template, caller})
      quote do: unquote(name)(unquote(assigns))
    end

    @doc false
    defmacro __before_compile__(env) do
      for {name, template, caller} <-
            env.module |> Module.get_attribute(:braces_phoenix_templates) |> Enum.reverse() do
        assigns = Macro.var(:assigns, __MODULE__)
        body = render_body(template, caller, assigns)

        quote do
          defp unquote(name)(unquote(assigns)), do: unquote(body)
        end
      end
    end

    defp render_body({:ir, ir, calls, runtime, output, path}, caller, assigns) do
      imports =
        calls |> Braces.HelperImports.for_calls(caller, path) |> Braces.HelperImports.quoted_map()

      quote do
        case Braces.IR.Renderer.render(unquote(ir), unquote(assigns), unquote(runtime),
               imports: unquote(imports)
             ) do
          {:ok, iodata} -> Braces.Phoenix.result(iodata, unquote(output))
          {:error, error} -> raise error
        end
      end
    end

    defp render_body({:handlebars, source, file, helpers, output, strict}, caller, assigns) do
      aliases = Enum.map(helpers, &Macro.expand(&1, caller))
      given = Braces.Handlebars.Renderer.helpers(aliases)
      imports = Braces.HelperImports.collect(caller)

      hooks =
        for {name, {:imports, functions}} <-
              Map.take(imports, ["helperMissing", "blockHelperMissing"]),
            into: %{} do
          captures =
            for {arity, candidates} <- functions,
                {:ok, target} <- [Braces.HelperImports.resolve(name, arity, candidates, caller)],
                into: %{},
                do: {arity, [Braces.HelperImports.capture(target, arity, caller.module)]}

          {name, quote(do: {:imports, unquote(Braces.HelperImports.quoted_map(captures))})}
        end

      runtime = given |> Map.merge(hooks) |> Braces.HelperImports.quoted_map()

      env =
        given
        |> Map.merge(imports)
        |> Braces.Handlebars.Compiler.env([], {runtime, quote(do: %{})})
        |> Map.put(:caller, caller)

      {_ir, {args, body}} = Braces.Handlebars.Compiler.compile!(source, file, & &1, env)

      quote do
        Braces.Handlebars.Phoenix.Engine.__render__(
          fn unquote_splicing(args) -> unquote(body) end,
          unquote(source),
          unquote(assigns),
          unquote(output),
          strict: unquote(strict)
        )
      end
    end

    # A template that one extends or includes: its name is a path from the template's
    # directory, with or without the template's extensions (`.html.jinja`).
    defp load(path, name, module) do
      dir = Path.dirname(path)
      [_base | extensions] = path |> Path.basename() |> String.split(".")
      extension = Enum.map_join(extensions, &("." <> &1))

      candidates = [name, name <> extension]

      candidates =
        if module == Braces.HubL,
          do: candidates ++ [Path.join(name, "module.html")],
          else: candidates

      candidates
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
