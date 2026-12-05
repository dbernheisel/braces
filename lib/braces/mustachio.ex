defmodule Braces.Mustachio do
  @moduledoc """
  Mustachio templates, the language of Postmark's templates, rendered as Mustachio renders
  them.

  ## Quick start

  Pass the template source and a map of values to render a greeting.

      iex> source = "Hi {{ name }}!"
      iex> data = %{"name" => "Ada"}
      iex> Braces.Mustachio.render_to_string(source, data)
      {:ok, "Hi Ada!"}
      iex> {:ok, output} = Braces.Mustachio.to_iodata(source, data)
      iex> IO.iodata_length(output)
      7

  Use `to_iodata/2` when writing to an API that accepts iodata, such as `File.write/2`.
  Call `compile!/1` once to reuse a template with different data.
  Import `Braces.Mustachio` with `only: :sigils` to compile templates with your code using `~MUSTACHIO`.

  ## Sections and fallback content

  A section changes the context to its value. Use `{{^company}}` inside the section to provide a fallback.

      iex> source = "Hi {{ name }}! {{#company}}{{ name }}{{^company}}No company{{/company}}"
      iex> Braces.Mustachio.render_to_string(source, %{"name" => "Ada", "company" => %{"name" => "Acme"}})
      {:ok, "Hi Ada! Acme"}

  ## Looping through nested data

  Use `#each` for lists. In a dotted path, each `../` goes up one segment, so `../../name` here reads the company name.

      iex> source = "{{#each company.employees}}{{name}} at {{../../name}}. {{/each}}"
      iex> data = %{"company" => %{"name" => "Acme", "employees" => [%{"name" => "Ada"}, %{"name" => "Bo"}]}}
      iex> Braces.Mustachio.render_to_string(source, data)
      {:ok, "Ada at Acme. Bo at Acme. "}

  `Braces.Mustachio.Phoenix.Engine` renders `.mustachio` files in Phoenix.
  See `Braces.convert/2` for supported conversions.

  ## What renders

    * `{{ name }}`, `{{{ name }}}`, and paths, `{{ company.name }}`.
    * `{{#company}}…{{/company}}` renders its block once, with `company` as the context, when
      it's there, even for a list; `{{^company}}` in the block is its else.
    * `{{#each list}}` repeats its block for each item.
    * `../` goes up one segment of the path: in `{{#each company.employees}}`,
      `{{../../name}}` is the company's `name`.
    * A block tag alone on its line keeps the line.
    * `{{{ @content }}}`, in a layout, is the template's HTML: render the layout with
      `data: %{"content" => Braces.Handlebars.safe(html)}`.
    * `{{{ pm:unsubscribe }}}` is the value `pm:unsubscribe`, so give it in the data.

  Braces differs from Mustachio in three ways: it writes `false` as `false` where Mustachio
  writes `False`, it escapes `` ` `` and `=`, and an empty map is true.

  A template Mustachio would reject, with an invalid path, or a block that isn't closed, is a
  `Braces.ConversionError`.
  """

  use Braces.Template, language: :mustachio, name: "Mustachio", sigil: "MUSTACHIO"

  alias Braces.Dialect

  @tag ~r/\{\{\{([^{}]+?)\}\}\}|\{\{([^{}]+?)\}\}/
  @path ~r/\A(\.\.\/)*([\w]+(\.[\w]+)*|\.)\z/u

  @doc """
  Converts a Mustachio template to Handlebars source, or gives a `Braces.ConversionError`
  with the tag's line and column.
  """
  def convert(source, _opts \\ []) when is_binary(source) do
    with {:ok, ir} <- to_ir(source), do: Braces.Handlebars.FromIR.print(ir)
  end

  @doc """
  Reads a Mustachio template into a `Braces.IR`, for `Braces.convert/2`.
  """
  def to_ir(source, _opts \\ []) when is_binary(source) do
    scope = %{frames: [], contexts: [[]]}

    with {:ok, body, []} <- body(tokenize(source), source, scope, {nil, 0, nil}) do
      {:ok, %Braces.IR{body: body, truth: :handlebars, language: :mustachio}}
    else
      {:ok, _body, [{tag, offset, _token} | _rest]} ->
        {:error, Dialect.error("{{#{tag}}} closes a block that isn't open", source, offset)}

      {:error, %Braces.ConversionError{} = error} ->
        {:error, error}

      {:error, description} ->
        {:error, Braces.ConversionError.exception(description: description, loc: nil)}
    end
  end

  @doc """
  Like `convert/2`, raising `Braces.ConversionError` when the template can't be converted.
  """
  def convert!(source, opts \\ []) do
    case convert(source, opts) do
      {:ok, converted} -> converted
      {:error, error} -> raise error
    end
  end

  defp tokenize(source) do
    {tokens, last} =
      @tag
      |> Regex.scan(source, return: :index)
      |> Enum.flat_map_reduce(0, fn [{start, length} | groups], position ->
        text = {:text, binary_part(source, position, start - position)}
        {triple?, inner} = inner(source, groups)
        tag = binary_part(source, start + 2, length - 4)
        {[text, {tag, start, token(String.trim(inner), triple?)}], start + length}
      end)

    tokens ++ [{:text, binary_part(source, last, byte_size(source) - last)}]
  end

  defp inner(source, [{start, length}]) when start >= 0,
    do: {true, binary_part(source, start, length)}

  defp inner(source, [_triple, {start, length}]), do: {false, binary_part(source, start, length)}

  defp token("@content", _triple?), do: :content
  defp token("pm:unsubscribe", triple?), do: {:special, "pm:unsubscribe", not triple?}
  defp token(inner, true), do: {:value, inner, false}
  defp token("#each " <> path, false), do: {:each, String.trim(path)}
  defp token("/each", false), do: :end_each
  defp token("#" <> path, false), do: {:section, String.trim(path)}
  defp token("^" <> path, false), do: {:inverted, String.trim(path)}
  defp token("/" <> path, false), do: {:close, String.trim(path)}
  defp token("&" <> path, false), do: {:value, String.trim(path), false}
  defp token("!" <> _comment, false), do: :comment
  defp token(path, false), do: {:value, path, true}

  # Statements up to the tag that closes `opening`.
  defp body(tokens, source, scope, opening), do: body(tokens, source, scope, opening, [])

  defp body([], _source, _scope, {nil, 0, nil}, acc), do: {:ok, Enum.reverse(acc), []}

  defp body([], source, _scope, {tag, offset, _kind}, _acc),
    do: {:error, Dialect.error("{{#{tag}}} isn't closed", source, offset)}

  defp body([{:text, text} | rest], source, scope, opening, acc),
    do: body(rest, source, scope, opening, [Dialect.text(text) | acc])

  defp body([{tag, offset, token} = current | rest], source, scope, opening, acc) do
    error = fn description -> {:error, Dialect.error(description, source, offset)} end

    case token do
      :comment ->
        body(rest, source, scope, opening, acc)

      :content ->
        out = Dialect.out(Dialect.path(["content"], data: true), false)
        body(rest, source, scope, opening, [out | acc])

      {:special, name, escaped} ->
        body(rest, source, scope, opening, [Dialect.out(Dialect.path([name]), escaped) | acc])

      {:value, path, escaped} ->
        with {:ok, path} <- convert_path(path, scope, error) do
          body(rest, source, scope, opening, [Dialect.out(path, escaped) | acc])
        end

      {:section, path} when elem(opening, 2) == {:inverted, path} ->
        {:ok, Enum.reverse(acc), [current | rest]}

      {:inverted, path} when elem(opening, 2) == {:section, path} ->
        {:ok, Enum.reverse(acc), [current | rest]}

      {kind, path} when kind in [:section, :inverted, :each] ->
        with {:ok, block, rest} <-
               block(kind, path, {tag, offset, {kind, path}}, rest, source, scope, error) do
          body(rest, source, scope, opening, [block | acc])
        end

      _closing ->
        {:ok, Enum.reverse(acc), [current | rest]}
    end
  end

  defp block(:each, path, opening, tokens, source, scope, error) do
    with {:ok, target} <- target(path, scope, error),
         {:ok, list} <- convert_path(path, scope, error),
         inner = enter(scope, target ++ ["[]"], true),
         {:ok, program, [{_tag, _offset, :end_each} | rest]} <-
           body(tokens, source, inner, opening) do
      {:ok, Dialect.block("each", [list], program), rest}
    else
      {:ok, _program, [{tag, _offset, _token} | _rest]} ->
        error.("{{#{elem(opening, 0)}}} is closed by {{#{tag}}}")

      other ->
        other
    end
  end

  # {{#x}}…{{^x}}…{{/x}}, and {{^x}}…{{#x}}…{{/x}}.
  defp block(kind, path, opening, tokens, source, scope, error) do
    with {:ok, target} <- target(path, scope, error),
         {:ok, value} <- convert_path(path, scope, error),
         {:ok, first, rest} <-
           body(tokens, source, enter(scope, target, kind == :section), opening),
         {:ok, second, rest} <-
           other_branch(kind, path, target, opening, rest, source, scope, error) do
      {program, inverse} = if kind == :section, do: {first, second}, else: {second, first}
      with_block = if program == [], do: [], else: [Dialect.block("with", [value], program)]
      inverse = if inverse == [], do: nil, else: inverse
      {:ok, Dialect.block("if", [value], with_block, inverse), rest}
    end
  end

  defp other_branch(kind, path, target, opening, tokens, source, scope, error) do
    other = other(kind)

    case tokens do
      [{_tag, _offset, {^other, ^path}} | rest] ->
        with {:ok, second, rest} <-
               body(rest, source, enter(scope, target, other == :section), opening),
             {:ok, rest} <- close(path, opening, rest, error),
             do: {:ok, second, rest}

      rest ->
        with {:ok, rest} <- close(path, opening, rest, error), do: {:ok, [], rest}
    end
  end

  defp other(:section), do: :inverted
  defp other(:inverted), do: :section
  defp other(:each), do: nil

  defp close(path, _opening, [{_tag, _offset, {:close, path}} | rest], _error), do: {:ok, rest}

  defp close(_path, opening, [{tag, _offset, _token} | _rest], error),
    do: error.("{{#{elem(opening, 0)}}} is closed by {{#{tag}}}")

  # Mustachio's context is a path of segments; Handlebars' context changes only in blocks that
  # change it, `with` and `each`, which `contexts` lists, innermost first.
  defp enter(scope, frames, true),
    do: %{scope | frames: frames, contexts: [frames | scope.contexts]}

  defp enter(scope, frames, false), do: %{scope | frames: frames}

  defp target(path, scope, error) do
    case Regex.run(@path, path) do
      nil ->
        error.("{{#{path}}} isn't a valid path")

      _match ->
        ups = path |> String.split("../") |> length() |> Kernel.-(1)
        rest = String.replace_prefix(path, String.duplicate("../", ups), "")
        parts = if rest == ".", do: [], else: String.split(rest, ".")
        base = Enum.drop(scope.frames, -ups)
        {:ok, base ++ parts}
    end
  end

  defp convert_path(path, scope, error) do
    with {:ok, target} <- target(path, scope, error) do
      found =
        scope.contexts
        |> Enum.with_index()
        |> Enum.find_value(fn {context, depth} ->
          if List.starts_with?(target, context) do
            remainder = Enum.drop(target, length(context))
            if "[]" not in remainder, do: {depth, remainder}
          end
        end)

      case found do
        {depth, []} -> {:ok, Dialect.this(depth)}
        {depth, parts} -> {:ok, Dialect.path(parts, depth: depth)}
        nil -> error.("{{#{path}}} can't be reached")
      end
    end
  end
end
