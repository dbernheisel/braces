defmodule Braces.HandlebarsParserFixture do
  @moduledoc false

  alias Braces.Handlebars.{Parser, WhitespaceControl}

  # Project IR to the JSON shape used by the upstream Handlebars.js fixtures.
  def parse(source) do
    with {:ok, ir} <- Parser.source_ir(source), do: {:ok, fixture(ir)}
  end

  def processed(source) do
    with {:ok, ir} <- Parser.source_ir(source), do: {:ok, fixture(WhitespaceControl.process(ir))}
  end

  def processed!(source) do
    case processed(source) do
      {:ok, fixture} -> fixture
      {:error, error} -> raise error
    end
  end

  defp fixture(%{body: body} = program) do
    statements = Enum.map(body, &statement/1)

    loc =
      Map.get_lazy(program, :loc, fn ->
        case statements do
          [first | _] -> %{start: first.loc.start, end: List.last(statements).loc.end}
          [] -> nil
        end
      end)

    %{
      type: "Program",
      body: statements,
      loc: loc,
      block_params: Map.get(program, :params),
      chained: Map.get(program, :chained?, false)
    }
  end

  defp fixture(:noop), do: nil

  defp statement({:text, text, source}),
    do: Map.merge(source, %{type: "ContentStatement", value: text})

  defp statement({:comment, text, strip, _, loc}),
    do: %{type: "CommentStatement", value: text, strip: strip, loc: loc}

  defp statement({:output, call, escaped}),
    do: Map.merge(call_fields(call, "MustacheStatement"), %{escaped: escaped, strip: call.strip})

  defp statement({:decorator, call}),
    do: Map.merge(call_fields(call, "Decorator"), %{escaped: true, strip: call.strip})

  defp statement({:partial_call, call, indent}),
    do: Map.merge(partial(call, "PartialStatement"), %{indent: indent, strip: call.strip})

  defp statement({:partial_block_call, call, body, _inlines}),
    do:
      Map.merge(partial(call, "PartialBlockStatement"), %{
        program: fixture(body),
        open_strip: call.open_strip,
        close_strip: call.close_strip
      })

  defp statement({tag, call, body, inverse}) do
    type = if tag == :decorator_block, do: "DecoratorBlock", else: "BlockStatement"

    Map.merge(call_fields(call, type), %{
      program: fixture(body),
      inverse: fixture(inverse),
      open_strip: call.open_strip,
      inverse_strip: call.inverse_strip,
      close_strip: call.close_strip
    })
  end

  defp call_fields(call, type) do
    partial(call, type)
    |> Map.put(:path, expression(call.original))
    |> Map.delete(:name)
  end

  defp partial(call, type),
    do: %{
      type: type,
      name: expression(call.original),
      loc: call.loc,
      params: Enum.map(call.params, &expression/1),
      hash: hash(call.hash, "Hash")
    }

  defp expression({:handlebars_path, path}) do
    path = Map.put(path, :type, "PathExpression")

    if path.dynamic? do
      head = expression(path.head)
      %{path | head: head, parts: [head | path.tail]} |> Map.delete(:dynamic?)
    else
      Map.delete(path, :dynamic?)
    end
  end

  defp expression({:handlebars_call, call}), do: call_fields(call, "SubExpression")

  defp expression({:at, loc, {:hash_literal, hash}}),
    do: %{hash(hash, "HashLiteral") | loc: loc}

  defp expression({:at, loc, :undefined}), do: literal("UndefinedLiteral", nil, loc)
  defp expression({:at, loc, {:literal, nil}}), do: literal("NullLiteral", nil, loc)

  defp expression({:at, loc, {:literal, value}}) when is_binary(value),
    do: literal("StringLiteral", value, loc)

  defp expression({:at, loc, {:literal, value}}) when is_boolean(value),
    do: literal("BooleanLiteral", value, loc)

  defp expression({:at, loc, {:literal, value}}), do: literal("NumberLiteral", value, loc)

  defp literal(type, value, loc), do: %{type: type, value: value, original: value, loc: loc}

  defp hash(nil, _type), do: nil

  defp hash(%{pairs: pairs, loc: loc}, type) do
    pairs =
      Enum.map(pairs, fn {key, value, loc} ->
        %{type: "HashPair", key: key, value: expression(value), loc: loc}
      end)

    %{type: type, pairs: pairs, loc: loc}
  end
end
