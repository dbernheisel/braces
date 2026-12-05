defmodule Braces.IR do
  @moduledoc """
  The template that every language converts to and from: each language's parser reads its
  source into a `Braces.IR`, and each language's printer writes one out, so
  `Braces.convert/2` converts from any language to any other.

  It holds what the languages have between them: output, conditions, loops, context changes,
  variables, and expressions of paths, literals, operators and filters. A printer writes what
  its language can say the same way, and gives a `Braces.ConversionError` for what it can't.

  ## The template

    * `body`: the statements.
    * `language`: the language it was read from, such as `:handlebars` or `:jinja`, whose rules
      for writing values a printer follows where it can.
    * `truth`: which values the template's conditions take as false (see `t:truth/0`). Every
      condition, `not`, `and`, `or`, `{% for %}…{% else %}` and falsy `default` of the template
      uses it, so a printer for a language that decides otherwise writes the test out.

  ## Statements

    * `{:text, text}`: text, written as it is.
    * `{:output, expression, escape?}`: a value, HTML-escaped when `escape?` is true.
    * `{:if, [{condition, body}], else_body}`: the body of the first condition that's true,
      or `else_body`, which may be `nil`.
    * `{:for, list, bind, body, else_body, context?}`: the body once for each element of
      `list`, or `else_body` when there are none. `bind` names the element, `{:item, name}`,
      or the key or index and the element, `{:pair, key, value}`, or is `nil`. When
      `context?` is true, the element becomes the context, as in Handlebars' `#each` and Go's
      `range`; when false, the context stays, as in Jinja and Liquid.
    * `{:with, value, bind, body, else_body, context?}`: when `value` is true, the body, with
      `value` named `bind` unless it's `nil`, and as the context when `context?` is true;
      otherwise `else_body`.
    * `{:section, value, inverted?, body}`: a Mustache section: the body once for each element
      of a list, once with a true value as the context, or, inverted, once when it's false.
    * `{:assign, name, expression}` and `{:capture, name, body}`: set a variable.
    * `:break` and `:continue`, in a loop.
    * `{:at, %{line: line, column: column}, statement}`: where a statement is in the source,
      for errors.

  ## Expressions

    * `{:literal, value}`: a string, number, boolean or `nil`.
    * `{:path, base, segments}`: a value read from `base` through `segments`, each a string or
      an expression. `base` is `:this`, the context; `{:up, n}`, the context `n` changes out;
      `:root`, the template's data; `{:local, name}`, a variable; or `:search`, the first
      context out from this one that has the first segment, as Mustache looks names up.
    * `{:data, name}`: a Handlebars data variable, `@name`.
    * `{:loop, field, up}`: a loop's `:index0`, `:index` (from 1), `:revindex0`, `:revindex`
      (from 1), `:first`, `:last`, `:length` or `:key`, of the loop `up` loops out.
    * `{:not, value}`, `{:and, a, b}`, `{:or, a, b}`: by the template's `truth`, as Python's,
      giving one of the values for `and` and `or`.
    * `{:default, value, fallback, mode}`: `fallback` when `value` is `:missing` (`nil`), or
      `:falsy` (false by the template's `truth`), or `:empty` (`nil`, `false`, `""`, `[]` or
      `%{}`).
    * `{:call, name, arguments, keyword_arguments}`: a filter, function or operator, by its
      name in `Braces.Filters`: `{{ a + b }}` is `{:call, "add", [a, b], []}`.
  """

  defstruct body: [], truth: :handlebars, language: nil

  @typedoc """
  Which values a language takes as false:

    * `:handlebars`: `nil`, `false`, `0`, `""` and `[]`.
    * `:python`: those and `%{}`, as Jinja, Django, Tera and Go.
    * `:javascript`: `nil`, `false`, `0` and `""`, as Nunjucks.
    * `:php`: `nil`, `false`, `0`, `""`, `"0"`, `[]` and `%{}`, as Twig.
    * `:liquid`: `nil` and `false`.
    * `:mustache`: `nil`, `false` and `[]`.
  """
  @type truth :: :handlebars | :python | :javascript | :php | :liquid | :mustache

  @type t :: %__MODULE__{body: [term()], truth: truth(), language: atom()}

  @doc """
  Whether `value` is true by `truth`.
  """
  def truthy?(value, truth)
  def truthy?(value, _truth) when value in [nil, false, :undefined], do: false
  def truthy?(_value, :liquid), do: true
  def truthy?(value, :mustache), do: value != []
  def truthy?(value, _truth) when value in [0, "", +0.0, -0.0], do: false
  def truthy?(_value, :javascript), do: true
  def truthy?([], _truth), do: false
  def truthy?(_value, :handlebars), do: true
  def truthy?(map, _truth) when map == %{}, do: false
  def truthy?("0", :php), do: false
  def truthy?(_value, _truth), do: true

  @doc false
  # An expression read from `contexts` contexts and `loops` loops inside where it was written.
  def shift({:path, :this, segments}, contexts, _loops) when contexts > 0,
    do: {:path, {:up, contexts}, segments}

  def shift({:path, {:up, n}, segments}, contexts, _loops),
    do: {:path, {:up, n + contexts}, segments}

  def shift({:loop, field, up}, _contexts, loops), do: {:loop, field, up + loops}

  def shift(tuple, contexts, loops) when is_tuple(tuple),
    do: tuple |> Tuple.to_list() |> Enum.map(&shift(&1, contexts, loops)) |> List.to_tuple()

  def shift(list, contexts, loops) when is_list(list),
    do: Enum.map(list, &shift(&1, contexts, loops))

  def shift(other, _contexts, _loops), do: other
end
