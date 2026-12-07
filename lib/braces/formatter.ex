defmodule Braces.Formatter do
  @moduledoc """
  Formats Braces templates through `mix format` or `format/2`.

      # .formatter.exs
      [
        plugins: [Braces.Formatter],
        inputs: ["{lib,test}/**/*.{ex,exs}", "templates/**/*.{hbs,liquid,jinja,djhtml}"]
      ]

  Mix selects the language by sigil or final file extension. For example,
  `welcome.djhtml` and `welcome.html.django` both use the Django formatter.
  Pass `language:` when calling the formatter directly.

      iex> Braces.Formatter.format("Hello {{name}}", language: :jinja)
      "Hello {{ name }}"

      iex> Braces.Formatter.format("Hi {{ first_name }}!", language: :handlebars)
      "Hi {{first_name}}!"

  ## Blocks and whitespace control

  Handlebars normalizes spacing between helper arguments. Liquid, Jinja,
  Django, Nunjucks, Twig, Tera, and HubL normalize padding at the delimiters
  and preserve spacing within expressions.

      iex> Braces.Formatter.format("  {{#if   ready}}Hi {{ name }}{{/if}}\\n", extension: ".hbs")
      "  {{#if ready}}Hi {{name}}{{/if}}\\n"

      iex> Braces.Formatter.format("{%-if ready-%}{{name|upcase}}{%-endif-%}", extension: ".liquid")
      "{%- if ready -%}{{ name|upcase }}{%- endif -%}"

      iex> Braces.Formatter.format("{{~name~}}", extension: ".twig")
      "{{~ name ~}}"

  Mustache and Mustachio trim delimiter padding when it preserves the IR.
  Mailchimp trims conditional tag arguments.

      iex> Braces.Formatter.format("Hi {{ name }}", extension: ".mustache")
      "Hi {{name}}"

      iex> Braces.Formatter.format("*|IF: VIP |*Hi *|FNAME|**|END:IF|*", extension: ".mailchimp")
      "*|IF:VIP|*Hi *|FNAME|**|END:IF|*"

  ## Newlines and rendered output

  The formatter preserves whitespace between tags, including indentation,
  blank lines, and the presence or absence of a final newline. It preserves
  comments, raw text, and whitespace control markers. The language still
  applies its normal trimming rules when rendering.

  Handlebars can collapse newlines within a single tag when reprinting its
  arguments. The other formatters leave multiline tags as written.

      iex> Braces.Formatter.format(~s(A {{lookup\\n    person\\n    "name" }} B), extension: ".hbs")
      ~s(A {{lookup person "name"}} B)

      iex> Braces.Formatter.format("{%liquid\\n  assign name = 'Ada'\\n%}{{name}}", extension: ".liquid")
      "{%liquid\\n  assign name = 'Ada'\\n%}{{ name }}"

  Braces reparses the result and keeps the original source when it cannot
  preserve the template's IR. See the [formatter guide](compiled-templates.md#formatting)
  for examples across all languages.
  """

  if Code.ensure_loaded?(Mix.Tasks.Format) do
    @behaviour Mix.Tasks.Format
  end

  alias Braces.Handlebars

  @formats [
    {:handlebars, :HBS, ~w(.hbs .handlebars)},
    {:mustache, :MUSTACHE, ~w(.mustache)},
    {:liquid, :LIQUID, ~w(.liquid)},
    {:jinja, :JINJA, ~w(.jinja .jinja2 .j2)},
    {:django, :DJANGO, ~w(.django .djhtml)},
    {:nunjucks, :NUNJUCKS, ~w(.njk .nunjucks)},
    {:twig, :TWIG, ~w(.twig)},
    {:tera, :TERA, ~w(.tera)},
    {:hubl, :HUBL, ~w(.hubl)},
    {:mailchimp, :MAILCHIMP, ~w(.mailchimp)},
    {:mustachio, :MUSTACHIO, ~w(.mustachio)}
  ]

  @sigils Map.new(@formats, fn {language, sigil, _extensions} -> {sigil, language} end)
  @extensions for {language, _sigil, extensions} <- @formats,
                  extension <- extensions,
                  into: %{},
                  do: {extension, language}

  @doc false
  def features(_opts), do: [sigils: Map.keys(@sigils), extensions: Map.keys(@extensions)]

  @doc """
  Formats a template. Accepts `language:` or the `sigil:` or `extension:`
  supplied by Mix. Raises `Braces.ParseError` for source Braces cannot parse.
  """
  def format(source, opts) do
    language = opts[:language] || @sigils[opts[:sigil]] || @extensions[opts[:extension]]

    case language do
      :handlebars -> format_handlebars(source)
      nil -> raise ArgumentError, "expected a Braces language, sigil, or file extension"
      language -> format_source(source, language)
    end
  end

  defp format_handlebars(source) do
    ir =
      case Handlebars.Parser.source_ir(source) do
        {:ok, ir} -> ir
        {:error, error} -> raise error
      end

    with {:ok, formatted} <- print(ir),
         {:ok, formatted_ir} <- Handlebars.Parser.source_ir(formatted),
         true <- comparable_handlebars(formatted_ir.body) == comparable_handlebars(ir.body) do
      formatted
    else
      _unsafe -> source
    end
  end

  defp print(ir) do
    {:ok, Handlebars.Source.print(ir)}
  rescue
    ArgumentError -> :error
  end

  defp comparable_handlebars({:at, _loc, expression}), do: comparable_handlebars(expression)

  defp comparable_handlebars(%{start: _, end: _}), do: nil

  defp comparable_handlebars(%{parts: _} = path),
    do: path |> Map.delete(:original) |> comparable_handlebars_map()

  defp comparable_handlebars(map) when is_map(map), do: comparable_handlebars_map(map)

  defp comparable_handlebars(list) when is_list(list),
    do: Enum.map(list, &comparable_handlebars/1)

  defp comparable_handlebars(tuple) when is_tuple(tuple),
    do: tuple |> Tuple.to_list() |> comparable_handlebars() |> List.to_tuple()

  defp comparable_handlebars(value), do: value

  defp comparable_handlebars_map(map) do
    map
    |> Map.delete(:loc)
    |> Map.new(fn {key, value} -> {key, comparable_handlebars(value)} end)
  end

  defp format_source(source, language) do
    ir = Braces.parse!(source, language: language)
    formatted = rewrite(source, spans(source, language), language)

    with false <- formatted == source,
         {:ok, formatted_ir} <- Braces.parse(formatted, language: language),
         true <- comparable(ir.body) == comparable(formatted_ir.body) do
      formatted
    else
      _ -> source
    end
  end

  defp spans(source, :mustache), do: Braces.Mustache.format_spans(source)
  defp spans(source, :liquid), do: Braces.Liquid.ToIR.format_spans(source)
  defp spans(source, :mailchimp), do: Braces.Mailchimp.format_spans(source)
  defp spans(source, :mustachio), do: Braces.Mustachio.format_spans(source)
  defp spans(source, dialect), do: Braces.Jinja.format_spans(source, dialect)

  defp rewrite(source, spans, language) do
    {parts, offset} =
      Enum.map_reduce(spans, 0, fn span, offset ->
        {start, length} = {elem(span, 0), elem(span, 1)}
        prefix = binary_part(source, offset, start - offset)
        tag = binary_part(source, start, length)

        formatted =
          if String.contains?(tag, ["\n", "\r"]), do: tag, else: format_tag(tag, language, span)

        {[prefix, formatted], start + length}
      end)

    IO.iodata_to_binary([parts, binary_part(source, offset, byte_size(source) - offset)])
  end

  defp format_tag(<<"*|", rest::binary>> = tag, :mailchimp, _span) do
    inner = binary_part(rest, 0, byte_size(rest) - 2)

    case String.split(inner, ":", parts: 2) do
      [kind, condition] when kind in ["IF", "IFNOT", "ELSEIF"] ->
        ["*|", kind, ":", String.trim(condition), "|*"]

      _ ->
        tag
    end
  end

  defp format_tag(tag, _language, {_start, _length, opening, closing}),
    do: trim_tag(tag, opening, closing)

  defp format_tag(tag, language, _span) do
    <<open::binary-size(2), rest::binary>> = tag
    size = byte_size(rest) - 2
    <<inner::binary-size(^size), close::binary-size(2)>> = rest
    markers = markers(language, open)
    {left, inner} = take_marker(inner, markers, :leading)
    {right, inner} = take_marker(inner, markers, :trailing)

    [open, left, " ", String.trim(inner), " ", right, close]
  end

  defp markers(:twig, _), do: ["-", "~"]
  defp markers(language, "{%") when language in [:jinja, :hubl], do: ["-", "+"]
  defp markers(_, _), do: ["-"]

  defp take_marker("", _markers, _side), do: {"", ""}

  defp take_marker(inner, markers, :leading) do
    <<marker::binary-size(1), rest::binary>> = inner
    if marker in markers, do: {marker, rest}, else: {"", inner}
  end

  defp take_marker(inner, markers, :trailing) do
    size = byte_size(inner) - 1
    <<rest::binary-size(^size), marker::binary-size(1)>> = inner
    if marker in markers, do: {marker, rest}, else: {"", inner}
  end

  defp trim_tag(tag, opening, closing) do
    inner_size = byte_size(tag) - opening - closing

    <<open::binary-size(^opening), inner::binary-size(^inner_size), close::binary-size(^closing)>> =
      tag

    [open, String.trim(inner), close]
  end

  defp comparable({:django_cycle, _key, values, name, silent, escape}),
    do: {:django_cycle, comparable(values), name, silent, escape}

  defp comparable({:at, %{mustache_section: raw}, node}), do: {raw, comparable(node)}
  defp comparable({:at, _location, node}), do: comparable(node)
  defp comparable({:literal, _value} = literal), do: literal
  defp comparable(list) when is_list(list), do: Enum.map(list, &comparable/1)

  defp comparable(tuple) when is_tuple(tuple),
    do: tuple |> Tuple.to_list() |> comparable() |> List.to_tuple()

  defp comparable(term), do: term
end
