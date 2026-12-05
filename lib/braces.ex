defmodule Braces do
  @moduledoc """
  Templates written in braces, `{{ }}`, in Elixir: rendered, compiled into your app, and
  converted from one language to another.

  | Language | Module | Sigil | `convert/2` reads | `convert/2` writes |
  | --- | --- | --- | --- | --- |
  | Handlebars | `Braces.Handlebars` | `~HBS` | `:handlebars` | `:handlebars` |
  | Mustache | `Braces.Mustache` | `~MUSTACHE` | | |
  | Liquid | `Braces.Liquid` | `~LIQUID` | `:liquid` | `:liquid` |
  | Jinja | `Braces.Jinja` | `~JINJA` | `:jinja` | `:jinja` |
  | Django | `Braces.Django` | `~DJANGO` | `:django` | `:django` |
  | Nunjucks | `Braces.Nunjucks` | `~NUNJUCKS` | `:nunjucks` | `:nunjucks` |
  | Twig | `Braces.Twig` | `~TWIG` | `:twig` | `:twig` |
  | Tera | `Braces.Tera` | `~TERA` | `:tera` | `:tera` |
  | HubSpot's HubL | `Braces.HubL` | `~HUBL` | `:hubl` | `:hubl` |
  | Mailchimp merge tags | `Braces.Mailchimp` | `~MAILCHIMP` | `:mailchimp` | |
  | Mustachio, Postmark's language | `Braces.Mustachio` | `~MUSTACHIO` | `:mustachio` | |

  Each language renders as its own engine does: its module's `render/3` renders source, and
  `compile/2` or its sigil, `import Braces.Jinja, only: :sigils`, gives a template for
  `render/3`. Each has a Phoenix engine, such as `Braces.Jinja.Phoenix.Engine` (see the
  [Phoenix](phoenix.md) guide). See the [Email providers](email-providers.md) guide for
  templates moved from an email provider, and `Braces.SendGrid` for SendGrid's Handlebars
  helpers.

  ## Converting

  `convert/2` converts a template from one language to another, by way of `Braces.IR`: the
  source language reads the template into the IR, and the target language writes it. The
  conversion keeps the source's meaning, such as which values are true and how values are
  escaped, or it's a `Braces.ConversionError` saying what the target can't say. See the
  [Conversions](conversions.md) guide.

      iex> Braces.convert("{% for p in people %}{{ p.name }}{% endfor %}", from: :liquid, to: :jinja)
      {:ok, "{% for p in people %}{{ p.name }}{% endfor %}"}
  """

  @languages %{
    handlebars: Braces.Handlebars,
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
          | :liquid
          | :jinja
          | :django
          | :nunjucks
          | :twig
          | :tera
          | :hubl
          | :mailchimp
          | :mustachio

  @doc """
  Converts `source` from one language to another: `from:` and `to:` name them. Mailchimp and
  Mustachio are read but not written. Takes `escape: false` for a template whose values
  aren't HTML-escaped, and, from Handlebars, `helpers:`, the names of the helpers the template
  calls without arguments.

      iex> Braces.convert("{% if user %}Hi {{ user.name }}{% endif %}", from: :jinja, to: :twig)
      {:ok, ~s<{% if (user or user is same as("0")) %}Hi {{ user.name }}{% endif %}>}

      iex> Braces.convert("{% assign t = title | upcase %}<h1>{{ t }}</h1>", from: :liquid, to: :handlebars)
      {:ok, "<h1>{{upper this.title}}</h1>"}

      iex> {:error, error} = Braces.convert("{% for p in people %}{% assign last = p %}{% endfor %}{{ last.name }}", from: :liquid, to: :handlebars)
      iex> error.message
      "last has the value of whichever way an if or a loop went on line 1, column 54"
  """
  @spec convert(String.t(), keyword) :: {:ok, String.t()} | {:error, Exception.t()}
  def convert(source, opts) when is_binary(source) do
    opts = Keyword.validate!(opts, [:from, :to, :helpers, escape: true])
    {from, to} = {Keyword.fetch!(opts, :from), Keyword.fetch!(opts, :to)}
    target = language!(to)

    read =
      if from == :handlebars, do: Keyword.take(opts, [:helpers]), else: [escape: opts[:escape]]

    unless function_exported?(target, :from_ir, 2),
      do: raise(ArgumentError, "Braces reads #{inspect(to)} but doesn't write it")

    with {:ok, ir} <- language!(from).to_ir(source, read),
         do: apply(target, :from_ir, [ir, [escape: opts[:escape]]])
  end

  @doc """
  Like `convert/2`, raising the error.
  """
  @spec convert!(String.t(), keyword) :: String.t()
  def convert!(source, opts) do
    case convert(source, opts) do
      {:ok, converted} -> converted
      {:error, error} -> raise error
    end
  end

  @doc """
  Renders a compiled template in any language with `data`, to iodata: a `Braces.Template`, a
  `Braces.Handlebars.Template` or a `Braces.Mustache.Template`, from a language module's
  `compile/2` or its sigil. Takes the options of the language's `render/3`.

      iex> import Braces.Liquid, only: :sigils
      iex> Braces.render_to_string(~LIQUID"Hi {{ name | upcase }}!", %{"name" => "ada"})
      {:ok, "Hi ADA!"}
  """
  @spec render(struct, term, keyword) :: {:ok, iodata} | {:error, Exception.t()}
  def render(template, data, opts \\ [])

  def render(%Braces.Template{language: language} = template, data, opts),
    do: apply(language!(language), :render, [template, data, opts])

  def render(%Braces.Handlebars.Template{} = template, data, opts),
    do: Braces.Handlebars.render(template, data, opts)

  def render(%Braces.Mustache.Template{} = template, data, opts),
    do: Braces.Mustache.render(template, data, opts)

  @doc """
  Like `render/3`, raising the error.
  """
  @spec render!(struct, term, keyword) :: iodata
  def render!(template, data, opts \\ []) do
    case render(template, data, opts) do
      {:ok, iodata} -> iodata
      {:error, error} -> raise error
    end
  end

  @doc """
  Like `render/3`, returning iodata on success. The output can be passed directly
  to functions that accept iodata, such as `IO.binwrite/2`.
  """
  @spec to_iodata(struct, term, keyword) :: {:ok, iodata} | {:error, Exception.t()}
  def to_iodata(template, data, opts \\ []), do: render(template, data, opts)

  @doc """
  Like `render/3`, giving a string.
  """
  @spec render_to_string(struct, term, keyword) :: {:ok, String.t()} | {:error, Exception.t()}
  def render_to_string(template, data, opts \\ []) do
    with {:ok, iodata} <- render(template, data, opts), do: {:ok, IO.iodata_to_binary(iodata)}
  end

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
  @spec variables(struct, keyword) :: [String.t()]
  def variables(template, opts \\ [])

  def variables(%Braces.Handlebars.Template{} = template, opts),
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

  A value is listed when it's written as it is: Jinja's and Django's `safe`, `{% autoescape
  false %}`, Liquid's `raw`, Mustache's `{{{value}}}`, and Mailchimp's `*|HTML:NAME|*`.
  Text the template writes itself isn't listed, nor is what Liquid's `capture` holds, or a
  macro writes, as their values were escaped where they were written. The template's own text
  is HTML too, so render templates you don't trust where their HTML can't do harm, such as an
  `<iframe sandbox>`.

  A Handlebars template is read by `Braces.Handlebars.unescaped_outputs/2`, whose options this
  takes, and which also lists block helpers.
  """
  @spec unescaped_outputs(struct, keyword) :: [map]
  def unescaped_outputs(template, opts \\ [])

  def unescaped_outputs(%Braces.Handlebars.Template{} = template, opts),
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

  defp ir(%Braces.Mustache.Template{} = template), do: Braces.Mustache.__ir__(template)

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
