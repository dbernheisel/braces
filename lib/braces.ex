defmodule Braces do
  @moduledoc """
  Templates written in braces, `{{ }}`, in Elixir: rendered, compiled into your app, and
  converted from one language to another.

  | Language | Module | Sigil | `convert/2` |
  | --- | --- | --- | --- |
  | Handlebars | `Braces.Handlebars` | `~HBS` | `:handlebars` |
  | Mustache | `Braces.Mustache` | `~MUSTACHE` | `:mustache` |
  | Liquid | `Braces.Liquid` | `~LIQUID` | `:liquid` |
  | Jinja | `Braces.Jinja` | `~JINJA` | `:jinja` |
  | Django | `Braces.Django` | `~DJANGO` | `:django` |
  | Nunjucks | `Braces.Nunjucks` | `~NUNJUCKS` | `:nunjucks` |
  | Twig | `Braces.Twig` | `~TWIG` | `:twig` |
  | Tera | `Braces.Tera` | `~TERA` | `:tera` |
  | HubSpot's HubL | `Braces.HubL` | `~HUBL` | `:hubl` |
  | Mailchimp merge tags | `Braces.Mailchimp` | `~MAILCHIMP` | `:mailchimp` |
  | Mustachio, Postmark's language | `Braces.Mustachio` | `~MUSTACHIO` | `:mustachio` |

  Use `parse/2` to inspect a template's IR, `compile/2` to reuse a compiled template, and
  `render/3` or `to_iodata/3` to render it. Give `language:` when passing source to
  these functions. Compiled templates carry their language. See the
  [Email providers](email-providers.md) guide for
  templates moved from an email provider, and `Braces.SendGrid` for SendGrid's Handlebars
  helpers.

  Parsing and compilation can return `Braces.ParseError`. Rendering can return
  `Braces.RenderError`. Conversion returns `Braces.ConversionError` when the target
  language cannot express a valid source template. Functions ending in `!` raise the error.

  Use `Braces.Formatter` with `mix format` for files and sigils in every supported
  language. See the [rendering guide](rendering.md) for reusable templates and
  iodata examples.

  ## Phoenix template files

  Register the engine for your file extension, then use Phoenix's `embed_templates`.
  For example, configure Jinja in `config/config.exs`:

      config :phoenix_template, :template_engines, jinja: Braces.Jinja.Phoenix.Engine

  Then `embed_templates "pages/*"` turns `pages/welcome.html.jinja` into a
  `welcome/1` function that takes Phoenix assigns. See the [Phoenix guide](phoenix.md)
  for the engine registry, formats, and rendering examples.

  ## Converting

  `convert/2` converts a template from one language to another, by way of `Braces.IR`: the
  source language reads the template into the IR, and the target language writes it. The
  conversion keeps the source's meaning, such as which values are true and how values are
  escaped, or it's a `Braces.ConversionError` saying what the target can't say. See the
  [Conversions](conversions.md) guide.

  For example, a Liquid `for` loop becomes a Handlebars `#each` block, and
  the Liquid `upcase` filter becomes an `upper` helper call.

      iex> source = "{% for p in people %}<li>{{ p.name | upcase }}</li>{% endfor %}"
      iex> Braces.convert(source, from: :liquid, to: :handlebars)
      {:ok, "{{#each people as |p|}}<li>{{{upper p.name}}}</li>{{/each}}"}

  Add `as: :template` to render the converted template with the helper attached.

      iex> source = "{% for p in people %}<li>{{ p.name | upcase }}</li>{% endfor %}"
      iex> template = Braces.convert!(source, from: :liquid, to: :handlebars, as: :template)
      iex> Braces.render_to_string(template, %{"people" => [%{"name" => "Ada"}, %{"name" => "Bo"}]})
      {:ok, "<li>ADA</li><li>BO</li>"}
  """

  @languages %{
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
  }

  @typedoc "A language `convert/2` reads or writes."
  @type language ::
          :handlebars
          | :mustache
          | :liquid
          | :jinja
          | :django
          | :nunjucks
          | :twig
          | :tera
          | :hubl
          | :mailchimp
          | :mustachio

  @doc false
  defdelegate safe(iodata), to: Braces.HTML

  @doc """
  Decodes JSON into template data.

  By default, nonempty objects are ordered lists of string-keyed pairs. A
  repeated key keeps its first position and last value. Empty objects are
  `%{}`, and arrays are lists. Pass `objects: :maps` to decode objects as
  ordinary maps for use with any template language.

      iex> Braces.decode_json(~s({"b": 1, "a": {"c": [true, null]}, "e": {}, "b": 2}))
      {:ok, [{"b", 2}, {"a", [{"c", [true, nil]}]}, {"e", %{}}]}

      iex> Braces.decode_json(~s({"user": {"name": "Ada"}}), objects: :maps)
      {:ok, %{"user" => %{"name" => "Ada"}}}

      iex> Braces.decode_json(~s({"a": 1}x))
      {:error, {:invalid_byte, 8, ?x}}
  """
  def decode_json(json, opts \\ []) when is_binary(json) do
    opts = Keyword.validate!(opts, objects: :ordered)

    case opts[:objects] do
      :ordered -> decode_ordered_json(json)
      :maps -> JSON.decode(json)
      other -> raise ArgumentError, "expected objects: :ordered or :maps, got: #{inspect(other)}"
    end
  end

  defp decode_ordered_json(json) do
    case JSON.decode(json, :ok, object_finish: &object_finish/2) do
      {decoded, :ok, rest} ->
        if json_whitespace?(rest),
          do: {:ok, decoded},
          else: {:error, {:invalid_byte, byte_size(json) - byte_size(rest), :binary.at(rest, 0)}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp json_whitespace?(<<char, rest::binary>>) when char in ~c" \t\n\r",
    do: json_whitespace?(rest)

  defp json_whitespace?(rest), do: rest == ""

  defp object_finish([], old_acc), do: {%{}, old_acc}

  defp object_finish(reversed_pairs, old_acc) do
    pairs = Enum.reverse(reversed_pairs)
    values = Map.new(pairs)

    pairs =
      if map_size(values) == length(pairs),
        do: pairs,
        else: for({key, _value} <- pairs, uniq: true, do: {key, Map.fetch!(values, key)})

    {pairs, old_acc}
  end

  @doc """
  Parses source into `Braces.IR` for the given `language:`. Takes the language's
  parsing options. Includes and layouts are resolved by `compile/2`.
  """
  @spec parse(String.t(), keyword) :: {:ok, Braces.IR.t()} | {:error, Exception.t()}
  def parse(source, opts) when is_binary(source) do
    {language, opts} = Keyword.pop!(opts, :language)
    module = language!(language)

    if language == :handlebars,
      do: Braces.Handlebars.parse(source, opts),
      else: module.to_ir(source, opts)
  end

  @doc "Like `parse/2`, raising the error."
  @spec parse!(String.t(), keyword) :: Braces.IR.t()
  def parse!(source, opts), do: unwrap!(parse(source, opts))

  @doc """
  Compiles source into a reusable `Braces.Template`. Give `language:` and any
  options accepted by that language's `compile/2`.

      iex> template = Braces.compile!("Hi {{ name | upper }}!", language: :jinja)
      iex> Braces.render_to_string(template, %{"name" => "Ada"})
      {:ok, "Hi ADA!"}
  """
  @spec compile(String.t(), keyword) :: {:ok, Braces.Template.t()} | {:error, Exception.t()}
  def compile(source, opts) when is_binary(source) do
    {language, opts} = Keyword.pop!(opts, :language)
    language!(language).compile(source, opts)
  end

  @doc "Like `compile/2`, raising the error."
  @spec compile!(String.t(), keyword) :: Braces.Template.t()
  def compile!(source, opts), do: unwrap!(compile(source, opts))

  @doc """
  Converts `source` from one language to another: `from:` and `to:` name them. Mustache,
  Mailchimp and Mustachio can write portable text and interpolation. Liquid and HubL source
  default to unescaped output. Pass `escape: true` to convert Liquid or HubL used with
  autoescaping, or `escape: false` to convert a plain-text template in another
  language. For Handlebars, `helpers:` identifies helpers called without arguments.

  The default `as: :source` returns target-language source. Pass `as: :template` for a
  compiled `Braces.Template`. Compiled Handlebars conversions carry the conversion helpers
  automatically. For a compiled target with layouts or includes, `templates:` supplies
  those files in the target language.

      iex> Braces.convert("{% if user %}Hi {{ user.name }}{% endif %}", from: :jinja, to: :twig)
      {:ok, ~s<{% if (user or user is same as("0")) %}Hi {{ user.name }}{% endif %}>}

      iex> Braces.convert("{% assign t = title | upcase %}<h1>{{ t }}</h1>", from: :liquid, to: :handlebars)
      {:ok, "<h1>{{{upper this.title}}}</h1>"}

      iex> {:ok, template} =
      ...>   Braces.convert("Hi {{ name | upcase }}!", from: :liquid, to: :handlebars, as: :template)
      iex> Braces.render_to_string(template, %{"name" => "Ada"})
      {:ok, "Hi ADA!"}

      iex> {:error, error} = Braces.convert("{% for p in people %}{% assign last = p %}{% endfor %}{{ last.name }}", from: :liquid, to: :handlebars)
      iex> error.message
      "last has the value of whichever way an if or a loop went on line 1, column 54"
  """
  @spec convert(String.t(), keyword) ::
          {:ok, String.t() | Braces.Template.t()} | {:error, Exception.t()}
  def convert(source, opts) when is_binary(source) do
    opts = Keyword.validate!(opts, [:from, :to, :helpers, :templates, :escape, as: :source])
    {from, to} = {Keyword.fetch!(opts, :from), Keyword.fetch!(opts, :to)}
    target = language!(to)
    read_escape = Keyword.get(opts, :escape, from not in [:liquid, :hubl])
    opts = Keyword.put_new(opts, :escape, true)

    unless opts[:as] in [:source, :template],
      do: raise(ArgumentError, "as: must be :source or :template")

    read =
      if from == :handlebars,
        do: Keyword.take(opts, [:escape, :helpers]),
        else: [escape: read_escape]

    unless function_exported?(target, :from_ir, 2),
      do: raise(ArgumentError, "Braces reads #{inspect(to)} but doesn't write it")

    with {:ok, ir} <- language!(from).to_ir(source, read),
         {:ok, converted} <- apply(target, :from_ir, [ir, [escape: opts[:escape]]]) do
      case opts[:as] do
        :source -> {:ok, converted}
        :template -> compile_conversion(target, converted, opts)
      end
    end
  end

  defp compile_conversion(Braces.Handlebars, source, opts) do
    partials = Keyword.get(opts, :templates, %{})

    unless is_map(partials),
      do: raise(ArgumentError, "templates: must be a map for a compiled Handlebars conversion")

    with {:ok, template} <- Braces.Handlebars.compile(source) do
      defaults = [helpers: [Braces.Handlebars.ConversionHelpers], partials: partials]
      {:ok, %{template | render_options: defaults}}
    end
  end

  defp compile_conversion(Braces.Mustache, source, _opts), do: Braces.Mustache.compile(source)

  defp compile_conversion(target, source, opts) do
    # Liquid and HubL output uses explicit filters for escaped values.
    escape = target not in [Braces.Liquid, Braces.HubL] and opts[:escape]
    target.compile(source, [escape: escape] ++ Keyword.take(opts, [:templates]))
  end

  @doc """
  Like `convert/2`, raising the error.
  """
  @spec convert!(String.t(), keyword) :: String.t() | Braces.Template.t()
  def convert!(source, opts), do: unwrap!(convert(source, opts))

  @doc """
  Renders a `Braces.Template` or source with `data` to iodata. Give `language:` for
  source. Takes the options of that language's `render/3`.

      iex> import Braces.Liquid, only: :sigils
      iex> Braces.render_to_string(~LIQUID"Hi {{ name | upcase }}!", %{"name" => "ada"})
      {:ok, "Hi ADA!"}
  """
  @type renderable :: Braces.Template.t() | String.t()
  @spec render(renderable(), term, keyword) :: {:ok, iodata} | {:error, Exception.t()}
  def render(template, data, opts \\ [])

  def render(%Braces.Template{language: language} = template, data, opts),
    do: apply(language!(language), :render, [template, data, opts])

  def render(source, data, opts) when is_binary(source) do
    {language, opts} = Keyword.pop!(opts, :language)
    language!(language).render(source, data, opts)
  end

  @doc """
  Like `render/3`, raising the error.
  """
  @spec render!(renderable(), term, keyword) :: iodata
  def render!(template, data, opts \\ []), do: unwrap!(render(template, data, opts))

  @doc """
  Like `render/3`, returning iodata on success. The output can be passed directly
  to functions that accept iodata, such as `IO.binwrite/2`.
  """
  @spec to_iodata(renderable(), term, keyword) :: {:ok, iodata} | {:error, Exception.t()}
  def to_iodata(template, data, opts \\ []), do: render(template, data, opts)

  @doc """
  Like `render/3`, giving a string.
  """
  @spec render_to_string(renderable(), term, keyword) ::
          {:ok, String.t()} | {:error, Exception.t()}
  def render_to_string(template, data, opts \\ []) do
    with {:ok, iodata} <- render(template, data, opts), do: {:ok, IO.iodata_to_binary(iodata)}
  end

  defp unwrap!({:ok, value}), do: value
  defp unwrap!({:error, error}), do: raise(error)

  @doc """
  Lists the data a compiled template reads, in any language, as paths from the data's root,
  sorted: what a form or a sample needs to fill in, or a check that data has before it's sent.

      iex> import Braces.Liquid, only: :sigils
      iex> Braces.variables(~LIQUID\"""
      ...> Hi {{ user.first_name }}!
      ...> {% for item in order.items %}{{ item.name }}: {{ item.price | money }}{% endfor %}
      ...> {% assign shipping = order.shipping %}{{ shipping.city }}
      ...> \""")
      ["order.items[].name", "order.items[].price", "order.shipping.city", "user.first_name"]

  A path's segments are joined with dots, and `[]` stands for each element of a list. Only
  the deepest paths are listed, since `user.name` implies `user`. Paths are followed through
  the variables that loops, `with` and `assign` set from the data. A variable set to anything
  else, such as a filter's result or a macro's parameter, isn't data, and neither is a loop
  variable such as `loop.index`.

  A Handlebars template is read by `Braces.Handlebars.variables/2`, whose options this takes.
  """
  @spec variables(Braces.Template.t(), keyword) :: [String.t()]
  def variables(template, opts \\ [])

  def variables(%Braces.Template{language: :handlebars} = template, opts),
    do: Braces.Handlebars.variables(template, opts)

  def variables(template, _opts) do
    template
    |> ir()
    |> Braces.IR.Variables.paths()
    |> Enum.reject(&(&1 == []))
    |> Enum.uniq()
    |> then(fn paths ->
      Enum.reject(paths, fn path ->
        Enum.any?(paths, &(&1 != path and List.starts_with?(&1, path)))
      end)
    end)
    |> Enum.sort()
    |> Enum.map(&Braces.IR.Variables.format/1)
  end

  @doc """
  Finds where a compiled template, in any language, writes a value without HTML escaping:
  for templates that people you don't fully trust write, such as email templates your users
  edit. Gives a list in the template's order, of maps with the `kind`, `:unescaped`, the
  `name` written, a `description`, and the `line` (from 1) and `column` (from 0), which are
  `nil` for Mailchimp and Mustachio, whose templates don't keep them. An empty list means every value the
  template writes is escaped.

      iex> template = Braces.Jinja.compile!("Hi {{ name }}\\n{{ bio|safe }}")
      iex> for found <- Braces.unescaped_outputs(template),
      ...>     do: {found.name, found.line, found.column}
      [{"bio", 2, 0}]

  This inspects where template syntax can bypass escaping, such as Jinja's
  and Django's `safe`, `{% autoescape false %}`, Liquid's `raw`, Mustache's
  `{{{value}}}`, and Mailchimp's `*|HTML:NAME|*`. It cannot establish that the
  result is safe HTML. Literal markup and safe values returned by arbitrary
  helpers or supplied in data are outside this analysis.

  A Handlebars template is read by `Braces.Handlebars.unescaped_outputs/2`, whose options this
  takes, and which also lists block helpers.
  """
  @spec unescaped_outputs(Braces.Template.t(), keyword) :: [map]
  def unescaped_outputs(template, opts \\ [])

  def unescaped_outputs(%Braces.Template{language: :handlebars} = template, opts),
    do: Braces.Handlebars.unescaped_outputs(template, opts)

  def unescaped_outputs(template, _opts) do
    for {name, loc} <- template |> ir() |> Braces.IR.Variables.unescaped() do
      %{
        kind: :unescaped,
        name: name,
        description: "#{inspect(name)} is written without escaping",
        line: loc && loc.line,
        column: loc && loc.column
      }
    end
  end

  # What a template reads and writes, as a Braces.IR: the IR it renders from, or, for a
  # language rendered as Handlebars, its source read again.
  defp ir(%Braces.Template{template: %Braces.IR{} = ir}), do: ir

  defp ir(%Braces.Template{language: language, source: source}) do
    {:ok, ir} = language!(language).to_ir(source, [])
    ir
  end

  @doc """
  The languages `convert/2` reads, and those it writes.
  """
  @spec languages() :: %{read: [language], write: [language]}
  def languages do
    languages = Enum.sort(Map.keys(@languages))

    %{
      read: languages,
      write: Enum.filter(languages, &function_exported?(language!(&1), :from_ir, 2))
    }
  end

  @doc false
  def __module__(language), do: language!(language)

  defp language!(name) do
    case @languages do
      %{^name => module} ->
        Code.ensure_loaded!(module)
        module

      _languages ->
        raise ArgumentError,
              "unknown language #{inspect(name)}; Braces converts #{inspect(Enum.sort(Map.keys(@languages)))}"
    end
  end
end
