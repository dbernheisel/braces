if Code.ensure_loaded?(Solid) do
  defmodule Handlebars.Liquid.Record do
    @moduledoc false

    defstruct [:kind, :name, body: []]

    def value(name, body), do: %__MODULE__{kind: :value, name: name, body: List.flatten(body)}
    def flag(name), do: %__MODULE__{kind: :flag, name: name}
    def loop(name, body), do: %__MODULE__{kind: :loop, name: name, body: List.flatten(body)}
    def frame(body), do: %__MODULE__{kind: :frame, body: List.flatten(body)}

    defimpl Solid.Renderable do
      def render(%{kind: :flag, name: name}, context, _options), do: {[{:flag, name}], context}

      def render(%{kind: :value} = record, context, options) do
        {output, context} = render_until_interrupted(record.body, context, options)
        {[{:value, record.name, IO.iodata_to_binary(output)}], context}
      end

      def render(%{kind: kind} = record, context, options) do
        {output, context} = Solid.render(record.body, context, options)
        {[{kind, record.name, output}], context}
      end

      defp render_until_interrupted(body, context, options) do
        Solid.render(body, context, options)
      catch
        {interrupt, output, context} when interrupt in [:break_exp, :continue_exp] ->
          {output, context}
      end
    end
  end
end
