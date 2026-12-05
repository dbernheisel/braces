if Code.ensure_loaded?(Phoenix.HTML.Safe) do
  defimpl Phoenix.HTML.Safe, for: Braces.Handlebars.SafeString do
    def to_iodata(%{value: value}), do: value
  end
end
