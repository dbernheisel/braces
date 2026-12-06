defmodule Braces.Handlebars.Helpers do
  @moduledoc """
  Built-in and custom helpers for Handlebars templates. Pass helper arguments
  after the name, as in `{{lookup person field}}`. Inside another call, wrap
  the expression in parentheses, as in `{{#if (lookup settings "enabled")}}`.

  ## Built-in helpers

  ### `if` and `unless`

  `if` renders its block when the expression is truthy. `unless` renders its
  block when the expression is falsey. Both accept an `else` branch.

      iex> source = "{{#if active}}Active{{else}}Paused{{/if}}. {{#unless confirmed}}Confirm your email.{{/unless}}"
      iex> Braces.Handlebars.render_to_string(source, %{"active" => true, "confirmed" => false})
      {:ok, "Active. Confirm your email."}

  ### `each`

  Repeat the block for every element. `this` is the current element and
  `@index` starts at zero. An empty list renders the `else` branch.

      iex> source = "{{#each items}}{{@index}}={{this}};{{else}}Empty{{/each}}"
      iex> Braces.Handlebars.render_to_string(source, %{"items" => ["Tea", "Cake"]})
      {:ok, "0=Tea;1=Cake;"}
      iex> Braces.Handlebars.render_to_string(source, %{"items" => []})
      {:ok, "Empty"}

  ### `with`

  Render a block in the context of a value. A block parameter gives the value
  a name for the duration of the block.

      iex> source = "{{#with person as |p|}}{{p.name}}{{else}}Guest{{/with}}"
      iex> Braces.Handlebars.render_to_string(source, %{"person" => %{"name" => "Ada"}})
      {:ok, "Ada"}

  ### `lookup`

  Read a property or array index determined by another value.

      iex> source = "{{lookup person field}}"
      iex> Braces.Handlebars.render_to_string(source, %{"person" => %{"name" => "Ada"}, "field" => "name"})
      {:ok, "Ada"}

  ### `log`

  Send values to Elixir's `Logger`. The tag contributes no rendered text.
  Use the `level` hash argument to select the log level.

      iex> Braces.Handlebars.render_to_string(~s(Hi{{log "preview" level="debug"}}!), %{})
      {:ok, "Hi!"}

  ## Fallback hooks

  ### `helperMissing`

  Register this hook to handle missing values and unknown helpers. The options
  contain the original helper or value name.

      iex> helpers = %{"helperMissing" => fn options -> "missing \#{options.name}" end}
      iex> Braces.Handlebars.render_to_string("{{nickname}}", %{}, helpers: helpers)
      {:ok, "missing nickname"}

  ### `blockHelperMissing`

  Register this hook to handle a block whose name resolves to a value.
  Use the block options to render its body with an explicit context.

      iex> helpers = %{"blockHelperMissing" => fn value, options -> options.fn.(value) end}
      iex> Braces.Handlebars.render_to_string("{{#person}}{{name}}{{/person}}", %{"person" => %{"name" => "Ada"}}, helpers: helpers)
      {:ok, "Ada"}

  ## Additional helper packs

  `Braces.Handlebars.ConversionHelpers` adds filters and operators used by
  converted templates. `Braces.SendGrid` adds the helpers used by SendGrid
  dynamic templates. Pass the relevant module through `helpers:`.

  ## Custom helpers

  A helper takes the template's arguments in order, then a `Braces.Handlebars.Helpers.Options`, as
  a Handlebars.js helper does. Define helpers as the public functions of a module that uses
  `Braces.Handlebars.Helpers`, or as anonymous functions in a map, and pass them as `helpers:`:

      defmodule MyApp.EmailHelpers do
        use Braces.Handlebars.Helpers

        def shout(text, _options), do: String.upcase(text)

        def link(url, options) do
          Braces.HTML.safe(~s(<a href="\#{Braces.Handlebars.escape(url)}">\#{options.fn.(options.this)}</a>))
        end
      end

      Braces.Handlebars.render(template, data, helpers: MyApp.EmailHelpers)
      Braces.Handlebars.render(template, data, helpers: %{"shout" => fn text, _options -> String.upcase(text) end})

  `helpers:` takes a module, a map of names to functions, or a list of them; later ones win.
  A helper with three arguments in the template is called with four: the three and the
  options. A module can define a helper for several numbers of arguments.

  What a helper returns is written as a value: escaped in `{{helper}}` unless it's made with
  `Braces.HTML.safe/1`, and written as it is by a block helper (`{{#helper}}…{{/helper}}`),
  whose `options.fn` gives text that's already escaped.

  Custom helpers take the place of built-in ones of the same name. A `helperMissing` helper is
  called, with the name in `options.name`, for a helper that isn't defined and a value that's
  missing, and `blockHelperMissing` for a block named after a value, as in Handlebars.js.
  """

  alias Braces.Handlebars.Helpers.Options

  defmacro __using__(_opts) do
    quote do
      @before_compile Braces.Handlebars.Helpers
    end
  end

  @doc false
  defmacro __before_compile__(env) do
    helpers =
      for {name, arity} <- Module.definitions_in(env.module, :def),
          arity >= 1,
          not String.starts_with?(Atom.to_string(name), "__"),
          into: %{},
          do: {Atom.to_string(name), name}

    quote do
      @doc false
      def __braces_helpers__, do: unquote(Macro.escape(helpers))
    end
  end

  @doc """
  Renders a block helper's block with `context`, as `options.fn.(context)` does, with more
  `@` variables or block params, as Handlebars.js's `options.fn(context, {data, blockParams})`.

    * `data: %{"index" => 0}` adds `@index` on top of the block's `@` variables;
    * `block_params: [item, index]` gives the values of `as |item index|`.

  A helper that repeats its block, with `@n` and `as |n|`:

      iex> helpers = %{
      ...>   "times" => fn count, options ->
      ...>     Enum.map_join(1..count, fn n ->
      ...>       Braces.Handlebars.Helpers.render_block(options, options.this, data: %{"n" => n}, block_params: [n])
      ...>     end)
      ...>   end
      ...> }
      iex> template = Braces.Handlebars.compile!("{{#times 3 as |n|}}{{@n}}{{n}} {{/times}}")
      iex> Braces.Handlebars.render_to_string(template, %{}, helpers: helpers)
      {:ok, "11 22 33 "}
  """
  def render_block(%Options{} = options, context, opts \\ []),
    do: options.render.(:fn, context, opts)

  @doc """
  Renders a block helper's `{{else}}` block, as `render_block/3` renders the block.
  """
  def render_inverse(%Options{} = options, context, opts \\ []),
    do: options.render.(:inverse, context, opts)
end
