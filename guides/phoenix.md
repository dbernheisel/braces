# Phoenix

Phoenix apps use Braces in two ways:

- **Templates in your code.** `.hbs`, `.mustache`, `.liquid`, `.jinja`, `.django`, `.djhtml`, `.njk`,
  `.twig`, `.tera`, `.hubl`, `.mailchimp` and `.mustachio` files that render like `.heex` files, from controllers, components and
  `Phoenix.Template`. They are compiled with your app, so a mistake fails the build.
- **Templates in your data.** Templates your users write, such as email templates kept in the
  database, rendered at runtime with `Braces.render/3` and a `language:` option.
  LiveViews can preview these with `Braces.HTML`.

The integration is defined only when its optional dependencies are installed. A Phoenix app
already has them. Use `phoenix_template` for the engine for each language,
`phoenix_live_view` for `Braces.HTML`, and `phoenix_html` for using
`Braces.HTML.safe/1` values as safe HTML.

```elixir
# mix.exs
def deps do
  [
    {:braces, "~> 0.1"},
    # ...
  ]
end
```

## Register the template engines

Register an engine for each extension you use in `config/config.exs`.

```elixir
config :phoenix_template, :template_engines,
  hbs: Braces.Handlebars.Phoenix.Engine,
  mustache: Braces.Mustache.Phoenix.Engine,
  jinja: Braces.Jinja.Phoenix.Engine,
  django: Braces.Django.Phoenix.Engine,
  djhtml: Braces.Django.Phoenix.Engine,
  njk: Braces.Nunjucks.Phoenix.Engine,
  twig: Braces.Twig.Phoenix.Engine,
  tera: Braces.Tera.Phoenix.Engine,
  liquid: Braces.Liquid.Phoenix.Engine,
  hubl: Braces.HubL.Phoenix.Engine,
  mailchimp: Braces.Mailchimp.Phoenix.Engine,
  mustachio: Braces.Mustachio.Phoenix.Engine
```

Use Phoenix's `embed_templates` to compile files with the registered engines.
This module can embed `pages/welcome.html.jinja` and
`pages/receipt.html.liquid` together.

```elixir
defmodule MyAppWeb.PageHTML do
  use Phoenix.Component

  embed_templates "pages/*"
end
```

In `welcome.html.jinja`, `<h1>Hi {{ name }}!</h1>` reads `:name` from the
assigns passed to `welcome/1`. The engine validates the source when the
module compiles and configures escaping for the template's format. Missing
values follow the language's rules.

For Django, `welcome.djhtml` and `welcome.html.django` both embed as `welcome/1`.
The `.djhtml` extension implies HTML. Use `welcome.text.django` for a text template.

To compile a template inside a module instead of from a file, use its language's sigil,
such as `~JINJA` (`import Braces.Jinja, only: :sigils`), and render it with
`Braces.render/3`.

### Handlebars example

With the `hbs:` engine registered, a controller can render the Handlebars
templates its view module embeds.

```elixir
# lib/my_app_web/controllers/page_html.ex
defmodule MyAppWeb.PageHTML do
  use MyAppWeb, :html

  embed_templates "page_html/*"
end
```

```handlebars
{{! lib/my_app_web/controllers/page_html/home.html.hbs }}
<h1>Hi {{first_name}}</h1>
<ul>
  {{#each items}}<li>{{name}}</li>{{else}}<li>Nothing yet</li>{{/each}}
</ul>
```

```elixir
# lib/my_app_web/controllers/page_controller.ex
def home(conn, _params) do
  render(conn, :home, first_name: "Ada", items: [%{name: "Tea & cake"}])
end
```

The template is rendered inside your app's layouts as a `.heex` template would be.

- **Assigns are the data.** `{{first_name}}` reads `@first_name`. Structs work too: `{{user.name}}`
  reads the `name` field of `@user`.
- **Components.** In a `Phoenix.Component` module, `home/1` is a function component:
  `<MyAppWeb.PageHTML.home first_name="Ada" items={[]} />`.
- **Escaping.** Values are escaped once, as Handlebars.js escapes them; Phoenix doesn't escape
  the result again. Phoenix's safe values, such as `Phoenix.HTML.raw/1`'s, and
  `Braces.HTML.safe/1` values aren't escaped.
- **Formats.** A file needs its format, as in Phoenix: `home.hbs` fails compilation, since
  Phoenix can't tell whether to escape it. Name it `home.html.hbs`. In formats that aren't
  HTML, such as `home.text.hbs`, values are written as they are, as Phoenix writes them in
  `.text.eex`.
- **Strict.** A missing value raises a `Braces.RenderError`, as a missing assign does in
  HEEx.

### One template in several formats

`home.html.hbs` and `home.text.hbs` both become `home/1`, so embed each format with its own
pattern and suffix, as with any Phoenix template:

```elixir
defmodule MyAppWeb.Notifications do
  import Phoenix.Template, only: [embed_templates: 2]

  embed_templates "notifications/*.html", suffix: "_html"
  embed_templates "notifications/*.text", suffix: "_text"
end

MyAppWeb.Notifications.home_html(assigns)
MyAppWeb.Notifications.home_text(assigns)
Phoenix.Template.render_to_string(MyAppWeb.Notifications, "home_text", "text", assigns)
```

### Compile errors

The file is compiled into Elixir code with your module, as `Braces.Handlebars.embed_templates/2`
compiles it (see [Compiled templates](compiled-templates.md)), so a template that doesn't
parse, or that can't render whatever its data, fails the build at its line:

```
** (CompileError) lib/my_app_web/controllers/page_html/home.html.hbs:2: Handlebars template error: if doesn't match unless - 2:3

    {{#if member}}
       ^
```

### Helpers and partials

A Phoenix-embedded Handlebars file can call a function defined with `def` or
`defp` in the embedding module, even below `embed_templates`. It can also call
a function brought into scope with an Elixir import:

```elixir
defmodule MyAppWeb.EmailHelpers do
  def shout(name, _options), do: String.upcase(name)
end

defmodule MyAppWeb.Emails do
  use MyAppWeb, :html
  import MyAppWeb.EmailHelpers, only: [shout: 2]

  embed_templates "emails/*"
end
```

`emails/welcome.html.hbs` can then use `{{shout first_name}}`. Liquid and the
Jinja-family engines make those functions available through their native filter syntax,
such as `{{ first_name | shout }}`.

For Handlebars files that need named partials, use Braces' standalone embedding API and
pass the helper modules and partial pattern explicitly:

```elixir
defmodule MyAppWeb.Receipts do
  use Braces.Handlebars, helpers: MyAppWeb.ReceiptHelpers, partials: "receipts/partials/*.hbs"

  embed_templates "receipts/*.hbs"
end
```

Its functions return iodata, which HEEx would escape again. Mark it as safe HTML where you
render it:

```heex
<section>{Phoenix.HTML.raw(MyAppWeb.Receipts.summary(%{order: @order}))}</section>
```

Keep that module apart from your `Phoenix.Component` modules: both import an
`embed_templates` macro, and they clash.

## Templates in your data

Templates that your users write are parsed at runtime. `Braces.Handlebars.render/3` reads them
without generating code or creating atoms, so they can't run code or exhaust the atom table.

### Validating on save

Reject a template that doesn't parse when it's saved, with the error's description. An HTML
template is also rejected when it can write a value without escaping, which
`Braces.Handlebars.unescaped_outputs/2` finds (see [Security](security.md)):

```elixir
defmodule MyApp.Notifications.Template do
  use Ecto.Schema
  import Ecto.Changeset

  schema "notification_templates" do
    field :subject, :string
    field :body, :string
    timestamps()
  end

  def changeset(template, attrs) do
    template
    |> cast(attrs, [:subject, :body])
    |> validate_required([:subject, :body])
    # The subject is text, rendered with no_escape: true, so it may write values as they are.
    |> validate_handlebars(:subject, html: false)
    |> validate_handlebars(:body, html: true)
  end

  defp validate_handlebars(changeset, field, html: html?) do
    validate_change(changeset, field, fn field, source ->
      with {:ok, template} <- Braces.Handlebars.compile(source),
           [] <- if(html?, do: Braces.Handlebars.unescaped_outputs(template), else: []) do
        []
      else
        {:error, error} ->
          [{field, error.description}]

        [found | _rest] ->
          [{field, "#{found.description}, on line #{found.line}"}]
      end
    end)
  end
end
```

`{{#if a}}` gives `body: "Parse error on line 1, column 9: unexpected \"\""`, and `{{{bio}}}`
gives `body: "\"bio\" is written without escaping, on line 1"`. A template that
parses can still fail to render with some data, for example in strict mode, so handle
`{:error, %Braces.RenderError{}}` where you render it.

### Previewing in a LiveView

`Braces.HTML.render/1` is a function component that renders a template in HEEx, as safe
HTML. Give it the source as the user types, and it shows the error instead of crashing the
LiveView:

```elixir
defmodule MyAppWeb.TemplateEditorLive do
  use MyAppWeb, :live_view

  def mount(_params, _session, socket) do
    sample = %{"first_name" => "Ada", "items" => [%{"name" => "Tea & cake"}]}
    {:ok, assign(socket, body: "<p>Hi {{first_name}}</p>", sample: sample)}
  end

  def render(assigns) do
    ~H"""
    <form phx-change="change">
      <textarea name="body" phx-debounce="300">{@body}</textarea>
    </form>

    <Braces.HTML.render template={@body} language={:handlebars} data={@sample}>
      <:error :let={error}><pre class="error">{error.message}</pre></:error>
    </Braces.HTML.render>
    """
  end

  def handle_event("change", %{"body" => body}, socket) do
    {:noreply, assign(socket, body: body)}
  end
end
```

- `template` accepts source and its `language`, a compiled template, or parsed Handlebars IR.
  Source is parsed on each render.
- The `:error` slot gets the `Braces.ParseError` or `Braces.RenderError`. Its
  `message` has the line and a caret under the error. Without the slot, the error is raised.
- For Handlebars, `opts={[strict: true]}` makes a missing value an error and can catch
  a misspelled variable in the preview.

Pass each language's render options through `opts`:

```heex
<Braces.HTML.render template={@body} language={:liquid} data={@sample} opts={[templates: @partials]}>
  <:error :let={error}><pre class="error">{Exception.message(error)}</pre></:error>
</Braces.HTML.render>
```

### Rendering in HEEx

Use `Braces.HTML.render!/3` in HEEx to render a compiled template or parsed Handlebars IR as
`{:safe, iodata}`. HEEx inserts that result directly:

```heex
<div>{Braces.HTML.render!(@template, @data, helpers: MyAppWeb.ReceiptHelpers)}</div>
<div>{Braces.HTML.render!(@liquid_template, @data)}</div>
```

`Braces.HTML.safe/1` works directly in HEEx. Every Braces language also
accepts Phoenix's `{:safe, iodata}` values, including results from
`Phoenix.HTML.raw/1` and `Phoenix.HTML.html_escape/1`.
For a custom struct that implements `Phoenix.HTML.Safe`, use
`Phoenix.HTML.html_escape/1` to get a safe tuple before passing it to Braces.

### Escaping user-written templates

Values are escaped in `{{value}}`, but a template's author can write them as they are: with
`{{{value}}}` or `{{&value}}`, and with a block helper, whose result isn't escaped, as
`{{#lookup . "bio"}}{{/lookup}}`. Reject those when the template is saved (see
[Validating on save](#validating-on-save)).

The template's own text is HTML too: its author can write a `<script>`. When the person who
writes a template isn't trusted with your page, render it where its HTML can't do harm, such as
a sandboxed `<iframe srcdoc>`, or sanitize the result. See [Security](security.md).

## Testing

Function components render with `Phoenix.LiveViewTest.rendered_to_string/1`, and templates
with `Phoenix.Template.render_to_string/4`:

```elixir
test "home greets the user" do
  html = Phoenix.Template.render_to_string(MyAppWeb.PageHTML, "home", "html",
    first_name: "<Ada>", items: [])

  assert html =~ "Hi &lt;Ada&gt;"
end
```
