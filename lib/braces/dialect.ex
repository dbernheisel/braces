defmodule Braces.Dialect do
  @moduledoc false
  # Builds the Braces.IR that the converters from other template languages give, with names
  # from Handlebars: `block("each", …)`, `path(["index"], data: true)`.

  def text(value), do: {:text, value}

  def path(parts, opts \\ []) when is_list(parts) do
    cond do
      opts[:data] -> data(parts)
      (opts[:depth] || 0) > 0 -> {:path, {:up, opts[:depth]}, parts}
      true -> {:path, :this, parts}
    end
  end

  @loop %{"index" => :index0, "first" => :first, "last" => :last, "key" => :key}

  defp data(["root" | parts]), do: {:path, :root, parts}
  defp data([name]) when is_map_key(@loop, name), do: {:loop, @loop[name], 0}
  defp data([name]), do: {:data, name}

  def this(depth \\ 0), do: path([], depth: depth)

  def string(value), do: {:literal, value}
  def number(value), do: {:literal, value}
  def boolean(value), do: {:literal, value}
  def null, do: {:literal, nil}

  def sub(name, params, hash \\ []), do: {:call, name, params, hash}

  # {{value}}, or {{helper params}} for a call.
  def out(expression, escaped \\ true), do: {:output, expression, escaped}

  def block(name, params, body, inverse \\ nil, block_params \\ nil)

  def block("if", [condition], body, inverse, nil), do: conditional(condition, body, inverse)

  def block("unless", [condition], body, inverse, nil),
    do: conditional({:not, condition}, body, inverse)

  # A loop with block params is a Jinja loop: its context doesn't change.
  def block("each", [list], body, inverse, nil), do: {:for, list, nil, body, inverse, true}

  def block("each", [list], body, inverse, [name]),
    do: {:for, list, {:item, name}, body, inverse, false}

  def block("each", [list], body, inverse, [value, key]),
    do: {:for, list, {:pair, key, value}, body, inverse, false}

  def block("with", [value], body, inverse, nil), do: {:with, value, nil, body, inverse, true}

  defp conditional(condition, body, {:chained, {:if, branches, else_body}}),
    do: {:if, [{condition, body} | branches], else_body}

  defp conditional(condition, body, inverse), do: {:if, [{condition, body}], inverse}

  # An inverse that is an `{{else if}}`.
  def chained({:if, _branches, _else} = block), do: {:chained, block}

  @doc """
  Prints a body as Handlebars source that renders its text as written.
  """
  def print(body, truth \\ :handlebars),
    do: Braces.Handlebars.FromIR.print(%Braces.IR{body: body, truth: truth})

  # The line (from 1) and column (from 0) of a byte offset.
  def position(source, offset) do
    before = binary_part(source, 0, offset)
    lines = String.split(before, "\n")
    {length(lines), lines |> List.last() |> String.length()}
  end

  def error(description, source, offset) do
    {line, column} = position(source, offset)

    Braces.ConversionError.exception(
      description: description,
      loc: %{start: %{line: line, column: column}}
    )
  end
end
