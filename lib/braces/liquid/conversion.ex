if Code.ensure_loaded?(Solid) do
  defmodule Braces.Liquid.Conversion do
    @moduledoc """
    How Braces renders Liquid: a Handlebars template that holds the Liquid template's text,
    and the values Solid computes for it. `Braces.Liquid.render/3` renders one, and
    `Braces.Handlebars.from_liquid/2` gives one, to keep as Handlebars.

    The Handlebars it writes uses only variables, `#if` and `#each`, with no helpers, filters or
    comparisons. So the text of the Liquid template stays in the Handlebars template, and
    everything Liquid computes becomes a variable that the caller supplies for each recipient:

      * Each output, such as `{{ first_name | capitalize }}`, becomes `{{first_name_capitalize}}`,
        which Handlebars HTML-escapes (see Escaping, below).
      * `{{ x | default: "there" }}` becomes `{{#if x}}{{x}}{{else}}there{{/if}}`.
      * Each `if`, `elsif`, `unless` and `when` branch becomes `{{#if flag}}`, where `flag` is
        true when Liquid would take that branch.
      * A `for` loop becomes `{{#each list}}`, a list holding one set of variables per
        iteration; its `else` becomes `{{else}}`.
      * `assign` and `capture` produce no output, so they're left out.
      * `tablerow`, `ifchanged`, `cycle`, `increment`, `decrement`, and `for` loops that use
        `break` or `continue` become one variable holding their output.

    The variables are computed by Solid itself: the conversion's `values_template` is your
    template's parse tree with its text left out and every output, branch and loop recorded.
    `render_variables/3` renders it with the data the Liquid template would get.

    ## Escaping

    Liquid writes values as they are, so a value with HTML in it is HTML in the page. The
    converted template escapes them instead, as Handlebars escapes `{{value}}`, unless you
    convert with `escape: false`:

      * An output whose filters end in `escape` or `escape_once`, followed only by filters that
        keep text escaped (`newline_to_br`, `strip`, `lstrip`, `rstrip`, `strip_newlines`), is
        written as it is: `{{{name_escape}}}`.
      * What becomes one variable, such as a `tablerow`, holds your template's markup, so it's
        written as it is, and Solid escapes the outputs inside it. A `cycle` through variables
        is escaped as a whole.
      * A variable the template `capture`s, and never `assign`s or loops over, is written as it
        is, with no filters or the filters above, and Solid escapes the outputs inside the
        capture. So `{% capture button %}<a href="{{ url }}">Go</a>{% endcapture %}{{ button }}`
        keeps its link. Its values only come from the capture: before the capture runs, it's
        empty, not the data's value of the same name. A captured variable that is also
        assigned is escaped where it's output, markup included.

    With `escape: false`, every output is written as it is, `{{{first_name}}}`, and the
    Handlebars renders exactly what Solid renders for the Liquid.

        iex> {:ok, conversion} = Braces.Handlebars.from_liquid(~s(Hi {{ first_name | default: "there" }}!))
        iex> conversion.handlebars
        "Hi {{#if first_name}}{{first_name}}{{else}}there{{/if}}!"
        iex> Braces.Liquid.render_variables(conversion, %{"first_name" => "Ada"})
        {:ok, %{"first_name" => "Ada"}}

    A conversion holds:

      * `ast` - the Handlebars template's `Braces.Handlebars.AST.Program`, as `Braces.Handlebars.parse/2` gives it
        for `handlebars`, without locations.
      * `handlebars` - the Handlebars template, printed from `ast` by `Braces.Handlebars.to_string/1`. It
        uses `{{{name}}}`, `#if` and `#each`, each with `else`, and two other pieces of core
        Handlebars syntax: empty comments, `{{!}}`, which keep Handlebars from removing lines
        around block tags as Liquid doesn't, and `\\{{`, which writes a literal `{{`.
      * `values_template` - a `Solid.Template` that computes the template's variables, built
        from the Liquid template's own parse tree. `Braces.Liquid.render_variables/3`
        renders it for one recipient.
    """

    defstruct [:ast, :handlebars, :values_template]
  end
end
