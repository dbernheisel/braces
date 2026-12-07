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
  Call `compile!/1` to get a `Braces.Template` that you can render with different data.
  Import `Braces.Liquid` with `only: :sigils` to compile templates with your code using `~LIQUID`.

  ## Output, filters, and conditions

  Double braces output a value. A pipe applies a filter. Use `{% if %}`,
  `{% elsif %}`, and `{% else %}` to select a branch, then close it with
  `{% endif %}`.

      iex> source = "{% if customer.vip %}Hi {{ customer.name | upcase }}{% else %}Welcome{% endif %}"
      iex> Braces.Liquid.render_to_string(source, %{"customer" => %{"name" => "Ada", "vip" => true}})
      {:ok, "Hi ADA"}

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

  To render a snippet once per item, use `render … for … as …`. The snippet gets
  the current item, its own `forloop`, and any named arguments.

      iex> source = "{% render 'card' for people as person, label: 'Guest' %}"
      iex> Braces.Liquid.render_to_string(source, %{"people" => ["Ada", "Bo"]},
      ...>   templates: %{"card" => "{{ forloop.index }}. {{ label }} {{ person }}; "}
      ...> )
      {:ok, "1. Guest Ada; 2. Guest Bo; "}

  ## Output a block when it changes

  Use `ifchanged` to write a heading once for each group of consecutive items.
  Liquid compares the rendered block with the last output from any `ifchanged`
  in the same context.

      iex> source = "{% for group in groups %}{% ifchanged %}{{ group }} {% endifchanged %}{% endfor %}"
      iex> Braces.Liquid.render_to_string(source, %{"groups" => ["A", "A", "B", "A"]})
      {:ok, "A B A "}

  ## Assigning and capturing values

  Use `assign` to store a value and `capture` to store the text produced by
  a block. The captured text can then be reused in later output.

      iex> source = "{% assign name = person | upcase %}{% capture greeting %}Hi {{ name }}{% endcapture %}{{ greeting }}!"
      iex> Braces.Liquid.render_to_string(source, %{"person" => "Ada"})
      {:ok, "Hi ADA!"}

  ## Built-in filters

  Follow a filter name for the function documentation, including template input
  and rendered output.

  - **Text** — [`append`](`Braces.Liquid.Helpers.filter_append/2`),
    [`capitalize`](`Braces.Liquid.Helpers.filter_capitalize/1`),
    [`downcase`](`Braces.Liquid.Helpers.filter_downcase/1`),
    [`lstrip`](`Braces.Liquid.Helpers.filter_lstrip/1`),
    [`newline_to_br`](`Braces.Liquid.Helpers.filter_newline_to_br/1`),
    [`normalize_whitespace`](`Braces.Liquid.Helpers.filter_normalize_whitespace/1`),
    [`number_of_words`](`Braces.Liquid.Helpers.filter_number_of_words/1`),
    [`prepend`](`Braces.Liquid.Helpers.filter_prepend/2`), [`remove`](`Braces.Liquid.Helpers.filter_remove/2`),
    [`remove_first`](`Braces.Liquid.Helpers.filter_remove_first/2`),
    [`remove_last`](`Braces.Liquid.Helpers.filter_remove_last/2`),
    [`replace`](`Braces.Liquid.Helpers.filter_replace/3`),
    [`replace_first`](`Braces.Liquid.Helpers.filter_replace_first/3`),
    [`replace_last`](`Braces.Liquid.Helpers.filter_replace_last/3`),
    [`rstrip`](`Braces.Liquid.Helpers.filter_rstrip/1`), [`slugify`](`Braces.Liquid.Helpers.filter_slugify/1`),
    [`split`](`Braces.Liquid.Helpers.filter_split/2`), [`squish`](`Braces.Liquid.Helpers.filter_squish/1`),
    [`strip`](`Braces.Liquid.Helpers.filter_strip/1`),
    [`strip_html`](`Braces.Liquid.Helpers.filter_strip_html/1`),
    [`strip_newlines`](`Braces.Liquid.Helpers.filter_strip_newlines/1`),
    [`truncate`](`Braces.Liquid.Helpers.filter_truncate/1`),
    [`truncatewords`](`Braces.Liquid.Helpers.filter_truncatewords/1`),
    [`upcase`](`Braces.Liquid.Helpers.filter_upcase/1`).
  - **Collections** — [`array_to_sentence_string`](`Braces.Liquid.Helpers.filter_array_to_sentence_string/1`),
    [`compact`](`Braces.Liquid.Helpers.filter_compact/1`), [`concat`](`Braces.Liquid.Helpers.filter_concat/1`),
    [`first`](`Braces.Liquid.Helpers.filter_first/1`), [`join`](`Braces.Liquid.Helpers.filter_join/1`),
    [`last`](`Braces.Liquid.Helpers.filter_last/1`), [`map`](`Braces.Liquid.Helpers.filter_map/2`),
    [`pop`](`Braces.Liquid.Helpers.filter_pop/1`), [`push`](`Braces.Liquid.Helpers.filter_push/2`),
    [`reverse`](`Braces.Liquid.Helpers.filter_reverse/1`), [`sample`](`Braces.Liquid.Helpers.filter_sample/1`),
    [`shift`](`Braces.Liquid.Helpers.filter_shift/1`), [`size`](`Braces.Liquid.Helpers.filter_size/1`),
    [`slice`](`Braces.Liquid.Helpers.filter_slice/2`), [`sort`](`Braces.Liquid.Helpers.filter_sort/1`),
    [`sort_natural`](`Braces.Liquid.Helpers.filter_sort_natural/1`),
    [`sum`](`Braces.Liquid.Helpers.filter_sum/1`), [`uniq`](`Braces.Liquid.Helpers.filter_uniq/1`),
    [`unshift`](`Braces.Liquid.Helpers.filter_unshift/2`).
  - **Selection and grouping** — [`find`](`Braces.Liquid.Helpers.filter_find/2`),
    [`find_index`](`Braces.Liquid.Helpers.filter_find_index/2`),
    [`find_exp`](Braces.Liquid.Helpers.html#module-find_exp),
    [`find_index_exp`](Braces.Liquid.Helpers.html#module-find_index_exp),
    [`group_by`](`Braces.Liquid.Helpers.filter_group_by/2`),
    [`group_by_exp`](Braces.Liquid.Helpers.html#module-group_by_exp),
    [`has`](`Braces.Liquid.Helpers.filter_has/2`), [`has_exp`](Braces.Liquid.Helpers.html#module-has_exp),
    [`reject`](`Braces.Liquid.Helpers.filter_reject/2`),
    [`reject_exp`](Braces.Liquid.Helpers.html#module-reject_exp),
    [`where`](`Braces.Liquid.Helpers.filter_where/1`),
    [`where_exp`](Braces.Liquid.Helpers.html#module-where_exp).
  - **Numbers** — [`abs`](`Braces.Liquid.Helpers.filter_abs/1`),
    [`at_least`](`Braces.Liquid.Helpers.filter_at_least/2`),
    [`at_most`](`Braces.Liquid.Helpers.filter_at_most/2`), [`ceil`](`Braces.Liquid.Helpers.filter_ceil/1`),
    [`divided_by`](`Braces.Liquid.Helpers.filter_divided_by/2`),
    [`floor`](`Braces.Liquid.Helpers.filter_floor/1`), [`minus`](`Braces.Liquid.Helpers.filter_minus/2`),
    [`modulo`](`Braces.Liquid.Helpers.filter_modulo/2`), [`plus`](`Braces.Liquid.Helpers.filter_plus/2`),
    [`round`](`Braces.Liquid.Helpers.filter_round/1`), [`times`](`Braces.Liquid.Helpers.filter_times/2`),
    [`to_integer`](`Braces.Liquid.Helpers.filter_to_integer/1`).
  - **Dates** — [`date`](`Braces.Liquid.Helpers.filter_date/1`),
    [`date_to_long_string`](`Braces.Liquid.Helpers.filter_date_to_long_string/1`),
    [`date_to_rfc822`](`Braces.Liquid.Helpers.filter_date_to_rfc822/1`),
    [`date_to_string`](`Braces.Liquid.Helpers.filter_date_to_string/1`),
    [`date_to_xmlschema`](`Braces.Liquid.Helpers.filter_date_to_xmlschema/1`).
  - **Encoding and escaping** — [`base64_decode`](`Braces.Liquid.Helpers.filter_base64_decode/1`),
    [`base64_encode`](`Braces.Liquid.Helpers.filter_base64_encode/1`),
    [`cgi_escape`](`Braces.Liquid.Helpers.filter_cgi_escape/1`),
    [`escape`](`Braces.Liquid.Helpers.filter_escape/1`),
    [`escape_once`](`Braces.Liquid.Helpers.filter_escape_once/1`),
    [`inspect`](`Braces.Liquid.Helpers.filter_inspect/1`), [`json`](`Braces.Liquid.Helpers.filter_json/1`),
    [`jsonify`](`Braces.Liquid.Helpers.filter_jsonify/1`), [`raw`](`Braces.Liquid.Helpers.filter_raw/1`),
    [`uri_escape`](`Braces.Liquid.Helpers.filter_uri_escape/1`),
    [`url_decode`](`Braces.Liquid.Helpers.filter_url_decode/1`),
    [`url_encode`](`Braces.Liquid.Helpers.filter_url_encode/1`),
    [`xml_escape`](`Braces.Liquid.Helpers.filter_xml_escape/1`).
  - **Defaults and digests** — [`default`](`Braces.Liquid.Helpers.filter_default/2`),
    [`hmac_sha256`](`Braces.Liquid.Helpers.filter_hmac_sha256/2`),
    [`sha256`](`Braces.Liquid.Helpers.filter_sha256/1`).

  ## Custom filters

  Liquid named arguments such as `{{ value | decorate: prefix: "Hi" }}`
  are passed in the helper's final `options.hash` map with string keys.

  Custom comparison operators can be supplied as a map from names to two-argument
  functions. They bind before `and` and `or`.

      iex> operators = %{"startsWith" => &String.starts_with?/2}
      iex> source = ~s/{% if name startsWith "A" %}Yes{% endif %}/
      iex> Braces.Liquid.render_to_string(source, %{"name" => "Ada"}, operators: operators)
      {:ok, "Yes"}

  Pass custom filters as a module in `helpers:`. Use `Braces.Handlebars.Helpers` in that
  module and define a public function that takes the piped value, any filter arguments,
  and a final `Braces.Handlebars.Helpers.Options` argument.

      defmodule MyApp.EmailFilters do
        use Braces.Handlebars.Helpers

        def excited(text, _options), do: text <> "!"
      end

      Braces.Liquid.render_to_string("Hi {{ name | excited }}", %{"name" => "Ada"},
        helpers: MyApp.EmailFilters
      )
      #=> {:ok, "Hi Ada!"}

  For a standalone sigil, pass the helper module when rendering:

      import Braces.Liquid, only: :sigils

      template = ~LIQUID"Hi {{ name | excited }}"
      Braces.to_iodata(template, %{"name" => "Ada"}, helpers: MyApp.EmailFilters)

  Files embedded by the Phoenix engine can call functions imported into the Phoenix
  module, or functions defined there with `def` or `defp`, in either order relative
  to `embed_templates`.

  ## More rendering examples

  ### Branch on a value and continue a loop

  A `case` chooses a branch. Use `offset: continue` to resume a previous loop over the same list.

      iex> source = "{% case status %}{% when 'paid', 'sent' %}Ready{% else %}Waiting{% endcase %}: {% for n in nums limit: 2 %}{{n}}{% endfor %}|{% for n in nums offset: continue %}{{n}}{% endfor %}"
      iex> Braces.Liquid.render_to_string(source, %{"status" => "sent", "nums" => [1, 2, 3, 4]})
      {:ok, "Ready: 12|34"}

  ### Build table rows and cycle classes

  Use `tablerow` for table cells. In an ordinary loop, `cycle` rotates through a list of values.

      iex> source = "{% tablerow item in items cols: 2 %}{{ item }}{% endtablerow %}"
      iex> Braces.Liquid.render_to_string(source, %{"items" => ["A", "B"]})
      {:ok, "<tr class=\\"row1\\"><td class=\\"col1\\">A</td><td class=\\"col2\\">B</td></tr>"}

      iex> source = "{% for i in (1..3) %}{% cycle 'odd', 'even' %} {% endfor %}"
      iex> Braces.Liquid.render_to_string(source, %{})
      {:ok, "odd even odd "}

  ### Write a multiline Liquid tag

  Within `liquid`, put one statement per line. A raw block preserves its template tags as literal text.

      iex> source = "{% liquid\\n  assign name = 'Ada'\\n  echo name | upcase\\n%} {% raw %}{{ name }}{% endraw %}"
      iex> Braces.Liquid.render_to_string(source, %{})
      {:ok, "ADA {{ name }}"}

  ### Filter records with an expression

  `where_exp` takes the item variable and the condition as strings. Use `map` to extract a property from the results.

      iex> source = "{{ items | where_exp: 'item', 'item.price > 2' | map: 'name' | join: ', ' }}"
      iex> Braces.Liquid.render_to_string(source, %{"items" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]})
      {:ok, "Cake"}

  ## Compatibility notes

  Filters Braces does not recognize return their input. Liquid treats only
  `nil` and `false` as false. Standalone Liquid writes values as-is by default.
  Pass `escape: true` to enable HTML autoescaping or use `| escape` on individual
  outputs. Phoenix's Liquid engine autoescapes `.html.liquid` files.

  Named templates are passed as `templates:`. Dynamic template names and
  `include … for` are unsupported. Conversion targets may reject `ifchanged`, `render … for`, loop
  controls, counters, or expression filters. See [Layouts and includes](layouts.md).

  With autoescaping enabled, a chain such as `escape | append: '!'` can escape
  the result a second time.

  ## Phoenix template files

  For templates stored as files in a Phoenix app, register the Liquid engine in
  `config/config.exs`:

      config :phoenix_template, :template_engines, liquid: Braces.Liquid.Phoenix.Engine

  With Phoenix's `embed_templates "pages/*"`, `pages/welcome.html.liquid` becomes
  `welcome/1`. Pass the template data as assigns. See the [Phoenix guide](phoenix.md).
  See `Braces.convert/2` for supported conversions.
  """

  use Braces.Template,
    language: :liquid,
    name: "Liquid",
    sigil: "LIQUID",
    runtime: Braces.Liquid.Helpers

  @doc group: "Converting"
  @doc """
  Converts Liquid to Handlebars source.
  Returns a `Braces.ParseError` for source that fails to parse or a
  `Braces.ConversionError` when Handlebars cannot express the template.
  Pass `escape: true` to convert Liquid used with HTML autoescaping.
  """
  def convert(liquid, opts \\ []) when is_binary(liquid) do
    with {:ok, ir} <- to_ir(liquid, opts), do: Braces.Handlebars.FromIR.print(ir)
  end

  @doc group: "Converting"
  @doc """
  Like `convert/2`, raising the error.
  """
  def convert!(liquid, opts \\ []) do
    case convert(liquid, opts) do
      {:ok, converted} -> converted
      {:error, error} -> raise error
    end
  end

  @doc group: "Converting"
  @doc """
  Reads Liquid into a `Braces.IR` for `Braces.convert/2`. Pass `escape: true` to
  enable HTML autoescaping. Filters become named calls in the IR.
  """
  def to_ir(liquid, opts \\ []) when is_binary(liquid) do
    opts = Keyword.validate!(opts, escape: false, operators: %{})

    unless is_map(opts[:operators]) and
             Enum.all?(opts[:operators], fn {name, fun} ->
               is_binary(name) and Regex.match?(~r/\A[A-Za-z_][A-Za-z0-9_]*\z/, name) and
                 name not in ["and", "or", "contains"] and is_function(fun, 2)
             end),
           do:
             raise(
               ArgumentError,
               "operators: must map custom operator names to two-argument functions"
             )

    Braces.Liquid.ToIR.convert(liquid, opts)
  end

  @doc group: "Converting"
  @doc """
  Writes a `Braces.IR` as Liquid, or gives a `Braces.ConversionError` for what Liquid can't
  say, such as helpers with no Liquid filter.
  """
  def from_ir(%Braces.IR{} = ir, opts \\ []), do: Braces.Liquid.FromIR.print(ir, opts)
end
