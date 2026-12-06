defmodule Braces.Handlebars.Executable do
  @moduledoc false

  alias Braces.Handlebars.Renderer
  alias Braces.IR

  # Resolve helper and partial names, then remove source annotations from executable IR.
  def prepare(%IR{body: body} = ir) do
    %{ir | validation: validate(body), body: instructions(body)}
  end

  defp instructions(body) do
    statements = Enum.flat_map(body, &instruction/1)

    case inlines(body) do
      [] -> statements
      inlines -> [{:inline_partials, inlines} | statements]
    end
  end

  defp inlines(body) do
    for {:decorator_block, %{original: {:handlebars_path, %{original: "inline"}}} = call, body,
         _inverse} <- body do
      {value(List.first(call.params)), block(body), call.loc}
    end
  end

  defp instruction({:text, text, _source}), do: [{:text, text}]
  defp instruction({:comment, _, _, _, _}), do: []

  defp instruction({:output, call, escaped}),
    do: [{:output, call(call, false), escaped}]

  defp instruction({:block_call, call, body, inverse}),
    do: [{:block_call, call(call, false), block(body), block(inverse)}]

  defp instruction({:partial_call, call, indent}),
    do: [{:partial_call, partial(call), indent}]

  defp instruction({:partial_block_call, call, body, _inlines}),
    do: [{:partial_block_call, partial(call), block(body), inlines(body.body)}]

  defp instruction(
         {:decorator_block, %{original: {:handlebars_path, %{original: "inline"}}}, _, _}
       ),
       do: []

  defp instruction(instruction),
    do: [{:unsupported_decorator, elem(instruction, 1).loc}]

  defp block(:noop), do: :noop

  defp block(%{body: body, params: params, chained?: chained?}),
    do: %{body: instructions(body), params: params || [], chained?: chained?}

  defp call(call, subexpression?) do
    %{
      path: call_path(call.original),
      original: value(call.original),
      params: Enum.map(call.params, &value/1),
      hash: hash(call.hash),
      loc: call.loc,
      subexpression?: subexpression?,
      raw?: Map.get(call, :raw?, false)
    }
  end

  defp partial(call) do
    %{
      name: partial_name(call.original),
      params: Enum.map(call.params, &value/1),
      hash: hash(call.hash),
      loc: call.loc
    }
  end

  defp call_path({:handlebars_path, path}), do: path(path)
  defp call_path({:handlebars_call, _}), do: nil
  defp call_path({:at, _, {:hash_literal, _}}), do: nil

  defp call_path({:at, loc, literal}) do
    original = literal_name(literal)

    %{
      original: original,
      loc: loc,
      parts: [original],
      depth: 0,
      data: false,
      this: false,
      dynamic?: false
    }
  end

  defp partial_name({:handlebars_call, call}), do: {:dynamic, call(call, true)}
  defp partial_name({:handlebars_path, %{original: "@partial-block"}}), do: :partial_block
  defp partial_name({:handlebars_path, path}), do: {:path, path(path)}
  defp partial_name({:at, _, literal}), do: {:literal, literal_name(literal)}

  defp literal_name({:literal, value}), do: Renderer.js_string(value)
  defp literal_name(:undefined), do: "undefined"

  defp hash(nil), do: nil
  defp hash(%{pairs: pairs}), do: Enum.map(pairs, fn {key, term, _} -> {key, value(term)} end)

  defp path(path), do: Map.drop(path, [:head, :tail])

  defp value({:handlebars_path, path}), do: {:handlebars_path, path(path)}
  defp value({:handlebars_call, call}), do: {:handlebars_call, call(call, true)}
  defp value({:at, _, {:hash_literal, _}}), do: :unsupported
  defp value({:at, _, literal}), do: literal
  defp value(nil), do: :unsupported

  defp validate(body) do
    Enum.each(body, &validate_instruction/1)
  catch
    {:invalid_instruction, description, loc} -> {:error, description, loc}
  end

  defp validate_instruction({:output, call, _escaped}), do: validate_call(call)

  defp validate_instruction({:block_call, call, body, inverse}) do
    validate_call(call)
    validate_block(body)
    validate_block(inverse)
  end

  defp validate_instruction({:partial_call, call, _indent}), do: validate_partial(call)

  defp validate_instruction({:partial_block_call, call, body, _inlines}) do
    validate_partial(call)
    validate_block(body)
  end

  defp validate_instruction(
         {:decorator_block, %{original: {:handlebars_path, %{original: "inline"}}} = call, body,
          inverse}
       ) do
    validate_arguments(call)
    validate_block(body)
    validate_block(inverse)
  end

  defp validate_instruction(instruction)
       when elem(instruction, 0) in [:decorator, :decorator_block] do
    call = elem(instruction, 1)

    name =
      case call.original do
        {:handlebars_path, path} -> path.original
        {:at, _, {:literal, value}} -> value
        _other -> nil
      end

    invalid(~s(Missing decorator: "#{name}"), call.loc)
  end

  defp validate_instruction(_), do: :ok

  defp validate_block(:noop), do: :ok
  defp validate_block(%{body: body}), do: Enum.each(body, &validate_instruction/1)

  defp validate_partial(%{params: [_, _ | _]} = call),
    do: invalid("Unsupported number of partial arguments: #{length(call.params)}", call.loc)

  defp validate_partial(call), do: validate_arguments(call)

  defp validate_call(%{original: {:at, _, {:hash_literal, _}}, loc: loc}),
    do: invalid("Hash literals aren't supported", loc)

  defp validate_call(%{original: {:handlebars_call, _}, loc: loc}),
    do: invalid("A subexpression as a helper name isn't supported", loc)

  defp validate_call(call), do: validate_arguments(call)

  defp validate_arguments(call) do
    validate_value(call.original)
    Enum.each(call.params, &validate_value/1)
    validate_hash(call.hash)
  end

  defp validate_value({:handlebars_path, %{dynamic?: true, loc: loc}}),
    do: invalid("Paths that start with a subexpression aren't supported", loc)

  defp validate_value({:handlebars_call, call}), do: validate_call(call)
  defp validate_value({:at, _, {:hash_literal, hash}}), do: validate_hash(hash)
  defp validate_value(_), do: :ok

  defp validate_hash(nil), do: :ok

  defp validate_hash(%{pairs: pairs}),
    do: Enum.each(pairs, fn {_, value, _} -> validate_value(value) end)

  defp invalid(description, loc), do: throw({:invalid_instruction, description, loc})
end
