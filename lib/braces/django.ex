defmodule Braces.Django do
  @moduledoc """
  Django templates, rendered as Django renders them.

  ## Quick start

  Pass the template source and a map of values to render a greeting.

      iex> source = "Hi {{ name }}!"
      iex> data = %{"name" => "Ada"}
      iex> Braces.Django.render_to_string(source, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.Django.to_iodata(source, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Call `compile!/1` to get a `Braces.Template` that you can render with different data.
  Import `Braces.Django` with `only: :sigils` to compile templates with your code using `~DJANGO`.

  ## Paths, filters, and conditions

  Use dotted names for nested values. Filters take an argument after a colon.
  An `if` tag selects a branch, and `endif` closes the block.

      iex> source = "{% if user %}Hi {{ user.name|default:'friend' }}{% else %}Welcome{% endif %}"
      iex> Braces.Django.render_to_string(source, %{"user" => %{"id" => 1}})
      {:ok, "Hi friend"}

  ## Filters and loops

  Django puts filter arguments after a colon. Use `forloop.counter` for numbering and `{% empty %}` for the fallback branch.

      iex> source = "{% for p in people %}{{ forloop.counter }}. {{ p.name|default:'?'|title }} {% empty %}none{% endfor %}"
      iex> Braces.Django.render_to_string(source, %{"people" => [%{"name" => "ada"}, %{}]})
      {:ok, "1. Ada 2. ? "}

  ## Including a template with its own context

  Use `with` to pass values to an include and `only` to limit the context it receives.

      iex> source = ~s({% include "card.html" with name=person.name only %})
      iex> Braces.Django.render_to_string(source, %{"person" => %{"name" => "Ada"}},
      ...>   templates: %{"card.html" => "<b>{{ name }}</b>"}
      ...> )
      {:ok, "<b>Ada</b>"}

  ## Overriding layout blocks

  Use `extends` to select a base template. A matching `block` replaces
  the base content, and `block.super` includes the original block.

      iex> source = "{% extends \\"base\\" %}{% block content %}{{ block.super }} {{name}}{% endblock %}"
      iex> Braces.Django.render_to_string(source, %{"name" => "Ada"}, templates: %{"base" => "<p>{% block content %}Hi{% endblock %}</p>"})
      {:ok, "<p>Hi Ada</p>"}

  ## Built-in filters

  Follow a filter name for the function documentation, including template input
  and rendered output.

  - **Text** — [`capfirst`](`Braces.Helpers.capfirst/2`), [`lower`](`Braces.Helpers.lower/2`),
    [`striptags`](`Braces.Helpers.striptags/2`), [`title`](`Braces.Helpers.title/2`),
    [`truncate`](`Braces.Helpers.truncate/2`), [`upper`](`Braces.Helpers.upper/2`),
    [`urlencode`](`Braces.Helpers.urlencode/2`), [`urlize`](`Braces.Jinja.Helpers.urlize/2`),
    [`wordcount`](`Braces.Jinja.Helpers.wordcount/2`), [`wordwrap`](`Braces.Jinja.Helpers.wordwrap/2`).
  - **Collections** — [`dictsort`](`Braces.Jinja.Helpers.dictsort/2`),
    [`dictsortreversed`](`Braces.Jinja.Helpers.sort/2`), [`first`](`Braces.Helpers.first/2`),
    [`join`](`Braces.Helpers.join/2`), [`last`](`Braces.Helpers.last/2`), [`length`](`Braces.Helpers.length/2`),
    [`slice`](`Braces.Jinja.Helpers.slice/3`).
  - **Numbers and dates** — [`add`](`Braces.Helpers.add/3`), [`date`](`Braces.Helpers.date/3`),
    [`floatformat`](`Braces.Django.Helpers.floatformat/2`),
    [`format_date_string`](`Braces.Django.Helpers.format_date_string/2`).
  - **Defaults and escaping** — [`default`](`Braces.Helpers.default/3`),
    [`default_if_none`](`Braces.Helpers.default/3`), [`escape`](`Braces.Helpers.escape/2`),
    [`force_escape`](`Braces.Helpers.force_escape/2`), [`safe`](`Braces.Helpers.safe/2`).

  ## Custom filters

  Use the `helpers:` render option to supply a filter module, as in the
  [Liquid custom filter example](Braces.Liquid.html#module-custom-filters).
  A filter function receives the piped value, any filter arguments, and a final
  `Braces.Handlebars.Helpers.Options` argument.

      Braces.Django.render_to_string("Hi {{ name|excited }}", %{"name" => "Ada"},
        helpers: MyApp.EmailFilters
      )
      #=> {:ok, "Hi Ada!"}

  For a standalone sigil, pass the helper module when rendering:

      import Braces.Django, only: :sigils

      template = ~DJANGO"Hi {{ name | excited }}"
      Braces.to_iodata(template, %{"name" => "Ada"}, helpers: MyApp.EmailFilters)

  Files embedded by the Phoenix engine can call functions imported into the Phoenix
  module, or functions defined there with `def` or `defp`, in either order relative
  to `embed_templates`.

  ## More rendering examples

  ### Read a list index and format a number

  Django joins a numeric index to a path with a dot. Pass filter arguments after a colon.

      iex> source = "{{ items.0.name }}: {{ total|floatformat:2 }}"
      iex> Braces.Django.render_to_string(source, %{"items" => [%{"name" => "Tea"}], "total" => 2.5})
      {:ok, "Tea: 2.50"}

  ### Bind a value for one block

  Use `with` to give an expression a local name. Use `default_if_none` when the fallback should apply to `nil`.

      iex> source = "{% with who=user.name %}Hi {{ who|default_if_none:'friend' }}{% endwith %}"
      iex> Braces.Django.render_to_string(source, %{"user" => %{"name" => nil}})
      {:ok, "Hi friend"}

  ### Sort objects before looping

  `dictsort` takes a key name and gives the loop the records in that order.

      iex> source = "{% for p in people|dictsort:'name' %}{{ forloop.counter }}. {{ p.name }};{% endfor %}"
      iex> Braces.Django.render_to_string(source, %{"people" => [%{"name" => "Bo"}, %{"name" => "Ada"}]})
      {:ok, "1. Ada;2. Bo;"}

  ## Cycle through values

  A cycle advances each time its tag renders. Give it a name with `as` to
  reuse the same cycle. Add `silent` to update its variable without writing
  the value from the tag itself.

      iex> source = ~s|{% for name in names %}{% cycle "odd" "even" as row silent %}{{row}}: {{name}};{% endfor %}|
      iex> Braces.Django.render_to_string(source, %{"names" => ["Ada", "Bo", "Cy"]})
      {:ok, "odd: Ada;even: Bo;odd: Cy;"}

  ## Load a tag or filter library

  Use `load` to make library members available for the rest of that template.
  `{% load intcomma from humanize %}` selects a single member.

      iex> Braces.Django.render_to_string("{% load humanize %}{{ count|intcomma }}", %{"count" => 12345})
      {:ok, "12,345"}

  Braces ships `humanize` with `intcomma`. Register application libraries in
  `config/config.exs` using an Elixir module that uses `Braces.Handlebars.Helpers`
  for filters. A library may also register standalone tags by name. Tag
  functions take the tag arguments followed by `Braces.Handlebars.Helpers.Options`.

      config :braces, :django_libraries, %{
        "email" => %{
          filters: MyApp.EmailFilters,
          tags: %{"badge" => {MyApp.EmailTags, :badge}}
        }
      }

  This makes `{% load email %}` and `{% load badge from email %}` available
  in templates. Call the tag with `{% badge label %}`. Tag output follows the
  template's HTML escaping setting.

  ## Compatibility notes

  Django templates use HTML escaping by default. Provider-specific Klaviyo
  tags such as `unsubscribe` and `web_view` are parse errors.

  `force_escape` escapes immediately, including values already marked safe.

  ## Phoenix template files

  For templates stored as files in a Phoenix app, register the Django engine in
  `config/config.exs`:

      config :phoenix_template, :template_engines,
        django: Braces.Django.Phoenix.Engine,
        djhtml: Braces.Django.Phoenix.Engine

  With Phoenix's `embed_templates "pages/*"`, either `pages/welcome.djhtml` or
  `pages/welcome.html.django` becomes `welcome/1`. The `.djhtml` extension implies
  HTML. Pass the template data as assigns. See the [Phoenix guide](phoenix.md).
  See `Braces.convert/2` for supported conversions.
  """

  use Braces.Jinja.Language, dialect: :django, sigil: "DJANGO", name: "Django"
end
