defmodule Braces.Handlebars.ConversionHelpers do
  @modules [
    Braces.Helpers,
    Braces.Jinja.Helpers,
    Braces.HubL.Helpers,
    Braces.Liquid.Helpers,
    Braces.Django.Helpers,
    Braces.Twig.Helpers,
    Braces.Mailchimp.Helpers
  ]

  Enum.each(@modules, &Code.ensure_compiled!/1)

  @catalog Enum.map_join(@modules, "\n\n", fn module ->
             label =
               if module == Braces.Helpers,
                 do: "Shared operations",
                 else: "`#{inspect(module)}`"

             names = module.__braces_helpers__() |> Map.keys() |> Enum.sort()

             "**#{label}**\n\n" <> Enum.map_join(names, ", ", &"`#{&1}`") <> "."
           end)

  @moduledoc """
  Helpers for templates converted to Handlebars with `Braces.convert/2`.

  A conversion with `as: :template` carries this module automatically. Pass it as
  `helpers:` when rendering exported Handlebars source.

      {:ok, source} = Braces.convert("Hi {{ name | upcase }}!", from: :liquid, to: :handlebars)
      Braces.render_to_string(source, %{"name" => "Ada"},
        language: :handlebars,
        helpers: Braces.Handlebars.ConversionHelpers
      )
      #=> {:ok, "Hi ADA!"}

  ## Call helpers from Handlebars

  Supply input and arguments after the helper name. Use parentheses to
  pass the output of one helper to another.

      iex> helpers = Braces.Handlebars.ConversionHelpers
      iex> source = ~s|Hi {{upper (default name "friend")}}!|
      iex> Braces.Handlebars.render_to_string(source, %{}, helpers: helpers)
      {:ok, "Hi FRIEND!"}

  Use comparison helpers inside block conditions and arithmetic helpers in
  output tags.

      iex> helpers = Braces.Handlebars.ConversionHelpers
      iex> source = "{{#if (gte count 2)}}Total: {{multiply count price}}{{else}}One item{{/if}}"
      iex> Braces.Handlebars.render_to_string(source, %{"count" => 3, "price" => 5}, helpers: helpers)
      {:ok, "Total: 15"}

  Collection helpers can be chained in subexpressions.

      iex> helpers = Braces.Handlebars.ConversionHelpers
      iex> source = ~s|{{join (sort items) ", "}}|
      iex> Braces.Handlebars.render_to_string(source, %{"items" => ["Tea", "Cake"]}, helpers: helpers)
      {:ok, "Cake, Tea"}

  ## Helper catalog

  These names are exported by this pack. The linked modules show the
  corresponding operations in their source template languages.

  #{@catalog}
  """

  @doc false
  def __braces_helpers__, do: Braces.Handlebars.Renderer.helpers(@modules)
end
