defmodule Braces.Liquid do
  @moduledoc """
  Liquid templates, rendered as Liquid renders them.

  ## Quick start

  Pass the template source and a map of values to render a greeting.

      iex> source = "Hi {{ name }}!"
      iex> data = %{"name" => "Ada"}
      iex> Braces.Liquid.render_to_string(source, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.Liquid.to_iodata(source, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Call `compile!/1` once to reuse a template with different data.
  Import `Braces.Liquid` with `only: :sigils` to compile templates with your code using `~LIQUID`.

  ## Filters and loops

  Use `default` for a missing name and `forloop.index` to number items in render order.

      iex> source = "{% for p in people reversed %}{{ forloop.index }}. {{ p.name | default: 'someone' }} {% endfor %}"
      iex> Braces.Liquid.render_to_string(source, %{"people" => [%{"name" => "ada"}, %{}]})
      {:ok, "1. someone 2. ada "}

  ## Rendering a named template

  Pass named templates through `templates:`. Use `render` with named arguments to give the child the values it needs.

      iex> source = ~s({% for p in people %}{% render "card", name: p.name %}{% endfor %})
      iex> Braces.Liquid.render_to_string(source, %{"people" => [%{"name" => "Ada"}]},
      ...>   templates: %{"card" => "<b>{{ name }}</b>"}
      ...> )
      {:ok, "<b>Ada</b>"}

  `Braces.Liquid.Phoenix.Engine` renders `.liquid` files in Phoenix.
  See `Braces.convert/2` for supported conversions.

  ## What renders

    * Values: `{{ user.name }}`, `{{ user["first name"] }}`, `{{ items[0] }}`,
      `{{ items.size }}`, `.first`, `.last` and `.length`, a string's characters, `{{ s[0] }}`,
      with filters: `{{ name | upcase }}`,
      `{{ price | times: 2 }}`, `{{ name | default: "friend" }}`.
    * `{% if %}`, `{% elsif %}`, `{% else %}` and `{% unless %}`, with `==`, `!=`, `<>`, `<`,
      `>`, `<=`, `>=`, `contains`, `and` and `or`, grouped from the right as Liquid groups
      them, and comparisons with `empty` and `blank`.
    * `{% case %}` with `{% when a, b or c %}` and `{% else %}`, rendering each `when` that
      matches, as LiquidJS does.
    * `{% for item in items %}` with `{% else %}`, `reversed`, `limit:`, `offset:` and
      `offset: continue`, over a
      list or a range, `(1..5)`; `forloop.index`, `index0`, `rindex`, `rindex0`, `first`,
      `last`, `length` and `parentloop`; `{% break %}` and `{% continue %}`.
    * `{% tablerow %}` with `cols:`, `limit:` and `offset:`, and `tablerowloop`;
      `{% cycle %}`, with or without a group; `{% increment %}` and `{% decrement %}`.
    * `{% assign %}`, `{% capture %}` and `{% echo %}`, and `{% liquid %}`, a tag per line.
    * `{% raw %}`, `{% comment %}`, `{% # inline comments %}` and `{% doc %}`, and whitespace
      control, `{{-` and `-%}`.
    * `{% layout "base" %}` and `{% block %}`, with `{{ block.super }}`, and
      `{% include "card" %}` and `{% render "card", key: value %}`, from the templates given as
      `templates:`. See [Layouts and includes](layouts.md).

  Filters are LiquidJS's standard filters, Jekyll's among them: `where`, `map` and `sort` by a
  key path, `"a.b"` or `'a["b c"]'`; `where_exp`, `reject_exp`, `find_exp`, `find_index_exp`,
  `has_exp` and `group_by_exp`, whose expression in a string is read with the template;
  `slugify`, `number_of_words` with `"cjk"`, `date_to_xmlschema`, `date_to_rfc822`,
  `date_to_string`, `date_to_long_string` and `sample`. Give `helpers:` for others. A filter
  Braces doesn't know gives its input, as in LiquidJS. Only `nil` and `false` are false, and
  values are compared and written as LiquidJS does, as JavaScript would. `date` writes times
  in UTC, at an offset given in minutes, or in a time zone named, `"America/New_York"`, when
  Elixir has a time zone database, such as `tzdata`'s, configured.

  Values are HTML-escaped, where Liquid writes them as they are, except those written with
  `escape` or `escape_once`, and the markup a `capture` holds. Pass `escape: false` to write
  them as Liquid does.

  `ifchanged`, `render … for`, filters' named arguments other than `default`'s `allow_false`,
  and a template named by a variable are a `Braces.ConversionError` with the line and column.
  Converting to another language, `cycle`, `increment`, `decrement`, `tablerow`, `break`,
  `continue` and the filters of an expression are a `Braces.ConversionError`, as other
  languages have nothing like them.
  """

  use Braces.Template,
    language: :liquid,
    name: "Liquid",
    sigil: "LIQUID",
    runtime: Braces.Liquid.Runtime

  @doc group: "Converting"
  @doc """
  Converts Liquid to Handlebars source, or gives a `Braces.ConversionError` with the line
  and column of what can't be converted. Takes `escape: false` to write values without HTML
  escaping, as Liquid does.
  """
  def convert(liquid, opts \\ []) when is_binary(liquid) do
    with {:ok, ir} <- to_ir(liquid, opts), do: Braces.Handlebars.FromIR.print(ir)
  end

  @doc group: "Converting"
  @doc """
  Like `convert/2`, raising `Braces.ConversionError`.
  """
  def convert!(liquid, opts \\ []) do
    case convert(liquid, opts) do
      {:ok, converted} -> converted
      {:error, error} -> raise error
    end
  end

  @doc group: "Converting"
  @doc """
  Reads Liquid into a `Braces.IR`, for `Braces.convert/2`: values are HTML-escaped unless
  `escape: false` is given. Filters become `Braces.Filters` calls.
  """
  def to_ir(liquid, opts \\ []) when is_binary(liquid) do
    opts = Keyword.validate!(opts, escape: true)
    Braces.Liquid.ToIR.convert(liquid, opts)
  end

  @doc group: "Converting"
  @doc """
  Writes a `Braces.IR` as Liquid, or gives a `Braces.ConversionError` for what Liquid can't
  say, such as helpers with no Liquid filter.
  """
  def from_ir(%Braces.IR{} = ir, opts \\ []), do: Braces.Liquid.FromIR.print(ir, opts)
end
