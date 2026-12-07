defmodule Braces.Mailchimp do
  @moduledoc """
  Mailchimp's merge tags, `*|FNAME|*`, rendered as Mailchimp fills them in, with the merge
  fields as the data, by their tags' names.

  ## Quick start

  Pass the template source and a map of values to render a greeting.

      iex> source = "Hi *|FNAME|*!"
      iex> data = %{"FNAME" => "Ada"}
      iex> Braces.Mailchimp.render_to_string(source, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.Mailchimp.to_iodata(source, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Call `compile!/1` to get a `Braces.Template` that you can render with different data.
  Import `Braces.Mailchimp` with `only: :sigils` to compile templates with your code using `~MAILCHIMP`.

  ## Merge tags and HTML values

  Merge fields use uppercase names in `*|…|*` tags. Use `HTML:` when the
  field contains markup your application has prepared for the email.

      iex> source = "*|NAME|* | *|HTML:NAME|*"
      iex> Braces.Mailchimp.render_to_string(source, %{"NAME" => "<b>Ada</b>"})
      {:ok, "&lt;b&gt;Ada&lt;/b&gt; | <b>Ada</b>"}

  ## Formatting merge fields

  Prefix a field with `UPPER:` to render it in uppercase.

      iex> Braces.Mailchimp.render_to_string("Hi *|UPPER:FNAME|*!", %{"FNAME" => "Ada"})
      {:ok, "Hi ADA!"}

  ## Conditional content

  Use `IF` and `ELSE` to select a message based on a merge field. End the block with `END:IF`.

      iex> source = "Hi *|FNAME|*! *|IF:AGE >= 18|*Welcome.*|ELSE:|*Ask a parent.*|END:IF|*"
      iex> Braces.Mailchimp.render_to_string(source, %{"FNAME" => "Ada", "AGE" => 36})
      {:ok, "Hi Ada! Welcome."}

  ## Chaining conditions

  Use `ELSEIF` for another condition before the final `ELSE`. The first
  matching branch supplies the output.

      iex> source = "*|IF:COUNT > 1|*Many*|ELSEIF:COUNT = 1|*One*|ELSE:|*None*|END:IF|*"
      iex> Braces.Mailchimp.render_to_string(source, %{"COUNT" => 1})
      {:ok, "One"}

  ## Merge-field modifiers

  Mailchimp uses tag prefixes to transform values. Prefixes apply from the
  field outward. In `*|TITLE:UPPER:FNAME|*`, `UPPER` runs before `TITLE`.

  | Modifier | Effect |
  | --- | --- |
  | `UPPER:` | Uppercases the field. |
  | `LOWER:` | Lowercases the field. |
  | `TITLE:` | Title-cases the field. |
  | `URL:` | URL-encodes the field. |
  | `HTML:` | Interpolates the field as HTML. |

  ## Preparing merge fields in Elixir

  Merge tags read named fields and can apply built-in modifiers such as `UPPER:`.
  Compute application-specific values before rendering and pass them as fields.
  For example, pass `%{"GREETING" => greeting_for(recipient)}` for `*|GREETING|*`.

  ## More rendering examples

  ### Use provider fields from the model

  Pass provider values such as `UNSUB` in the render data. A `LIST:` field uses its full tag as the key.

      iex> source = "*|LIST:COMPANY|* · *|UNSUB|*"
      iex> Braces.Mailchimp.render_to_string(source, %{"LIST:COMPANY" => "Tea & Cake", "UNSUB" => "https://example.com/unsubscribe"})
      {:ok, "Tea &amp; Cake · https://example.com/unsubscribe"}

  ### Format an automation position

  The automation position can be rendered in words or as an ordinal.

      iex> source = "*|AUTOMATION:CURRENTPOSITION(TEXTORDINAL)|*"
      iex> Braces.Mailchimp.render_to_string(source, %{"AUTOMATION:CURRENTPOSITION" => 2})
      {:ok, "second"}

  ## Compatibility notes

  Pass `escape: false` for plain text. Groups, RSS blocks, polls, and tags
  with `[$…]` parameters are parse errors. Unknown text inside tag delimiters
  can remain literal.

  ## Phoenix template files

  For templates stored as files in a Phoenix app, register the Mailchimp engine in
  `config/config.exs`:

      config :phoenix_template, :template_engines, mailchimp: Braces.Mailchimp.Phoenix.Engine

  With Phoenix's `embed_templates "pages/*"`, `pages/welcome.html.mailchimp` becomes
  `welcome/1`. Pass the template data as assigns. See the [Phoenix guide](phoenix.md).
  See `Braces.convert/2` for supported conversions.
  """

  use Braces.Template,
    language: :mailchimp,
    name: "Mailchimp",
    sigil: "MAILCHIMP",
    runtime: Braces.Handlebars.Runtime

  alias Braces.Parser.{Combinators, Syntax}

  alias Braces.Dialect

  @operators %{"=" => "eq", "!=" => "ne", ">" => "gt", "<" => "lt", ">=" => "gte", "<=" => "lte"}
  @modifiers %{"UPPER" => "upper", "LOWER" => "lower", "TITLE" => "title", "URL" => "urlencode"}
  # Blocks and tags that render Mailchimp's own content from parameters.
  @unsupported ~w(INTERESTED RSSFEED RSSITEMS RSSITEM RSS FEEDBLOCK FEEDITEMS FEEDITEM FEED
                  POLL DISCOUNT_CODE)
  @number_formats %{
    "DIGIT" => nil,
    "DIGITORDINAL" => "ordinal",
    "TEXT" => "number_words",
    "TEXTORDINAL" => "ordinal_words"
  }

  @doc """
  Converts merge tags to Handlebars source.
  Returns a `Braces.ParseError` for source that fails to parse or a
  `Braces.ConversionError` when Handlebars cannot express the template.
  Takes `escape: false` to write values without HTML escaping.
  """
  def convert(source, opts \\ []) when is_binary(source) do
    with {:ok, ir} <- to_ir(source, opts), do: Braces.Handlebars.FromIR.print(ir)
  end

  @doc """
  Reads merge tags into a `Braces.IR`, for `Braces.convert/2`. Takes `escape: false`, as
  `convert/2` does.
  """
  def to_ir(source, opts \\ []) when is_binary(source) do
    opts = Keyword.validate!(opts, escape: true)
    tokens = tokenize(source)

    with {:ok, body, []} <- body(tokens, source, opts[:escape], nil) do
      {:ok, %Braces.IR{body: body, truth: :handlebars, language: :mailchimp}}
    else
      {:ok, _body, [{:tag, tag, offset} | _rest]} ->
        {:error, Dialect.error("*|#{tag}|* has no *|IF|* to belong to", source, offset)}

      {:error, %Braces.ParseError{} = error} ->
        {:error, error}

      {:error, description} ->
        {:error, Braces.ParseError.exception(description: description, loc: nil)}
    end
  end

  @doc "Writes portable text and interpolations in Mailchimp syntax."
  def from_ir(%Braces.IR{} = ir, _opts \\ []),
    do: Braces.InterpolationTarget.print(ir, :mailchimp)

  @doc false
  def __plain_field__?(name) do
    case classify(name) do
      {:out, statement} -> statement.(true) == Dialect.out(Dialect.path([name]), true)
      _other -> false
    end
  end

  @doc """
  Like `convert/2`, raising the error.
  """
  def convert!(source, opts \\ []) do
    case convert(source, opts) do
      {:ok, converted} -> converted
      {:error, error} -> raise error
    end
  end

  @doc false
  def format_spans(source) do
    for {start, finish, _opener, _inner} <- Syntax.tags(source, :mailchimp_tag),
        do: {start, finish - start}
  end

  defp tokenize(source) do
    {tokens, last} =
      source
      |> Syntax.tags(:mailchimp_tag)
      |> Enum.flat_map_reduce(0, fn {start, finish, _opener, inner}, position ->
        text = {:text, binary_part(source, position, start - position)}
        {[text, {:tag, inner, start}], finish}
      end)

    tokens ++ [{:text, binary_part(source, last, byte_size(source) - last)}]
  end

  # The statements up to a tag that ends a block: ELSEIF, ELSE or END:IF.
  defp body(tokens, source, escape, opening), do: body(tokens, source, escape, opening, [])

  defp body([], source, _escape, {tag, offset}, _acc),
    do: {:error, Dialect.error("*|#{tag}|* has no *|END:IF|*", source, offset)}

  defp body([], _source, _escape, nil, acc), do: {:ok, Enum.reverse(acc), []}

  defp body([{:text, text} | rest], source, escape, opening, acc),
    do: body(rest, source, escape, opening, [Dialect.text(text) | acc])

  defp body([{:tag, tag, offset} = token | rest], source, escape, opening, acc) do
    case classify(tag) do
      {:end_block, _kind} ->
        {:ok, Enum.reverse(acc), [token | rest]}

      {:open, negate, condition} ->
        open(negate, condition, tag, offset, rest, source, escape, opening, acc)

      {:out, statement} ->
        body(rest, source, escape, opening, [statement.(escape) | acc])

      :text ->
        body(rest, source, escape, opening, [Dialect.text("*|#{tag}|*") | acc])

      {:unsupported, name} ->
        {:error, Dialect.error("*|#{name}|* isn't supported", source, offset)}

      {:error, description} ->
        {:error, Dialect.error(description, source, offset)}
    end
  end

  defp open(negate, condition, tag, offset, rest, source, escape, opening, acc) do
    with {:ok, block, rest} <- block(negate, condition, {tag, offset}, rest, source, escape) do
      body(rest, source, escape, opening, [block | acc])
    end
  end

  # An IF block from its body to its END:IF, with its ELSEIF and ELSE.
  defp block(negate, condition, opening, tokens, source, escape) do
    with {:ok, program, rest} <- body(tokens, source, escape, opening),
         {:ok, inverse, rest} <- inverse(rest, opening, source, escape) do
      helper = if negate, do: "unless", else: "if"
      {:ok, Dialect.block(helper, [condition], program, inverse), rest}
    end
  end

  defp inverse([{:tag, tag, offset} | rest], opening, source, escape) do
    case classify(tag) do
      {:end_block, :end} ->
        {:ok, nil, rest}

      {:end_block, :else} ->
        with {:ok, inverse, rest} <- body(rest, source, escape, opening),
             {:ok, nil, rest} <- inverse(rest, opening, source, escape) do
          {:ok, inverse, rest}
        else
          {:ok, _inverse, _rest} ->
            {:error, Dialect.error("*|#{tag}|* is followed by another branch", source, offset)}

          error ->
            error
        end

      {:end_block, {:else_if, condition}} ->
        with {:ok, block, rest} <- block(false, condition, opening, rest, source, escape),
             do: {:ok, Dialect.chained(block), rest}
    end
  end

  defp classify(tag) do
    if String.contains?(tag, "[$"), do: {:unsupported, tag}, else: classify_tag(tag)
  end

  defp classify_tag(tag) do
    case String.split(tag, ":", parts: 2) do
      ["IF", condition] ->
        open(false, condition)

      ["IFNOT", condition] ->
        open(true, condition)

      ["ELSEIF", condition] ->
        else_if(condition)

      ["ELSE" | _] ->
        {:end_block, :else}

      ["END", "IF"] ->
        {:end_block, :end}

      ["END", other] ->
        {:unsupported, "END:#{other}"}

      ["CURRENT_YEAR"] ->
        {:out, fn _escape -> date("Y") end}

      ["DATE", format] ->
        {:out, fn _escape -> date(if(format == "", do: "F j, Y", else: format)) end}

      [prefix | _] when prefix in @unsupported ->
        {:unsupported, tag}

      ["UNSUB", _url] ->
        {:unsupported, tag}

      _other ->
        value(tag)
    end
  end

  defp open(negate, text) do
    case condition(text) do
      {:ok, condition} -> {:open, negate, condition}
      :error -> {:error, "*|IF:#{text}|* isn't a condition"}
    end
  end

  defp else_if(text) do
    case condition(text) do
      {:ok, condition} -> {:end_block, {:else_if, condition}}
      :error -> {:error, "*|ELSEIF:#{text}|* isn't a condition"}
    end
  end

  # A value compared with: a number when it's written as one, as Mailchimp compares numbers,
  # and text otherwise, such as a ZIP code with a leading zero.
  defp compared(text) do
    number =
      case {Integer.parse(text), Float.parse(text)} do
        {{integer, ""}, _float} -> integer
        {_integer, {float, ""}} -> float
        _text -> nil
      end

    if number != nil and to_string(number) == text,
      do: Dialect.number(number),
      else: Dialect.string(text)
  end

  defp condition(text) do
    case Combinators.mailchimp_condition(text) do
      {:ok, [name, operator, value], "", _, _, _} ->
        value = Regex.replace(~r/\s+\z/, value, "")

        if String.contains?(value, "\n"),
          do: :error,
          else: {:ok, Dialect.sub(@operators[operator], [Dialect.path([name]), compared(value)])}

      {:error, _, _, _, _, _} ->
        name = String.trim(text)
        if merge_name?(name), do: {:ok, Dialect.path([name])}, else: :error
    end
  end

  defp merge_name?(name), do: match?({:ok, _, "", _, _, _}, Combinators.mailchimp_name(name))

  # A merge field with modifiers: UPPER:TITLE:FNAME, HTML:BIO.
  # *|AUTOMATION:CURRENTPOSITION(TEXTORDINAL)|*: a number written in a format.
  defp value(tag) do
    case Regex.run(~r/\A([A-Za-z0-9_:]+)\((DIGIT|DIGITORDINAL|TEXT|TEXTORDINAL)\)\z/, tag) do
      [_all, name, format] ->
        path = Dialect.path([name])

        expression =
          case @number_formats[format] do
            nil -> path
            helper -> Dialect.sub(helper, [path])
          end

        {:out, fn escape -> Dialect.out(expression, escape) end}

      nil ->
        modified_value(tag)
    end
  end

  defp modified_value(tag) do
    {modifiers, name} = modifiers(String.split(tag, ":"), [])

    cond do
      # *|AUTOMATION:WORKFLOWADDURL(id)|*: a value named by the whole tag.
      modifiers == [] and Regex.match?(~r/\A[A-Za-z0-9_]+(:[A-Za-z0-9_]+)*\([\w-]*\)\z/, tag) ->
        {:out, fn escape -> Dialect.out(Dialect.path([tag]), escape) end}

      not merge_name?(name) ->
        :text

      true ->
        html? = "HTML" in modifiers

        expression =
          modifiers
          |> Enum.reject(&(&1 == "HTML"))
          |> Enum.reverse()
          |> Enum.reduce(Dialect.path([name]), &Dialect.sub(@modifiers[&1], [&2]))

        {:out, fn escape -> Dialect.out(expression, escape and not html?) end}
    end
  end

  defp modifiers([modifier | rest], acc)
       when rest != [] and (modifier == "HTML" or is_map_key(@modifiers, modifier)),
       do: modifiers(rest, [modifier | acc])

  defp modifiers(parts, acc), do: {Enum.reverse(acc), Enum.join(parts, ":")}

  defp date(format),
    do: Dialect.out(Dialect.sub("date", [Dialect.sub("now", []), Dialect.string(format)]))
end
