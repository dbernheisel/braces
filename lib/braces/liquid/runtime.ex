defmodule Braces.Liquid.Runtime do
  @moduledoc false
  # How Liquid's values behave, as LiquidJS has them, for Braces.IR.Renderer: which are true,
  # how they're written, compared and looked up, and Liquid's standard filters, by the names
  # Braces.Liquid.ToIR gives them. Numbers, comparisons and text follow JavaScript, as LiquidJS
  # does: `1.0` is written `1`, `10 | divided_by: 4` is `2.5`, and `"10" > 9` is true.

  import Kernel, except: [to_string: 1]

  alias Braces.Handlebars.SafeString

  defmodule Group do
    @moduledoc false
    # A group of group_by, which LiquidJS writes as {"name": …, "items": …}, in that order.
    defstruct [:name, :items]
  end

  # The names Braces.Liquid.ToIR gives filters, back to Liquid's.
  @liquid_names %{
    "upper" => "upcase",
    "lower" => "downcase",
    "add" => "plus",
    "subtract" => "minus",
    "multiply" => "times",
    "divide" => "divided_by",
    "length" => "size",
    "trim" => "strip",
    "striptags" => "strip_html",
    "urlencode" => "url_encode",
    "strftime" => "date"
  }

  ## Values

  def truthy?(value), do: value not in [nil, false, :undefined]
  def truthy?(value, _truth), do: truthy?(value)

  @doc "A value as Liquid writes it."
  def text(nil), do: ""
  def text(:undefined), do: ""
  def text(:empty), do: ""
  def text(:blank), do: ""
  def text(value) when is_binary(value), do: value
  def text(%SafeString{} = safe), do: Kernel.to_string(safe)
  def text(true), do: "true"
  def text(false), do: "false"
  def text(value) when is_integer(value), do: Integer.to_string(value)
  def text(value) when is_float(value), do: Braces.Handlebars.Renderer.js_string(value)
  def text(list) when is_list(list), do: Enum.map_join(list, &text/1)
  def text(%Date{} = date), do: Date.to_string(date)
  def text(%DateTime{} = date), do: DateTime.to_iso8601(date)
  def text(%NaiveDateTime{} = date), do: NaiveDateTime.to_iso8601(date)
  def text(map) when is_map(map), do: "[object Object]"
  def text(value) when is_atom(value), do: Atom.to_string(value)

  @escapes %{"&" => "&amp;", "<" => "&lt;", ">" => "&gt;", "\"" => "&#34;", "'" => "&#39;"}

  @doc "HTML-escapes text, as Liquid's `escape` does."
  def escape(text), do: String.replace(text, ["&", "<", ">", "\"", "'"], &@escapes[&1])

  @doc "A key of a value: a map's, by string then atom; a list's index, from the end when negative."
  def lookup(%SafeString{}, _key), do: nil

  def lookup(map, key) when is_map(map) do
    key = key_string(key)

    case map do
      %{^key => value} ->
        value

      %{} when key == "size" and not is_struct(map) ->
        if Map.has_key?(map, :size), do: map.size, else: map_size(map)

      _map ->
        atom =
          try do
            String.to_existing_atom(key)
          rescue
            ArgumentError -> nil
          end

        if atom, do: Map.get(map, atom), else: nil
    end
  end

  def lookup(list, "size") when is_list(list), do: length(list)
  def lookup(list, "first") when is_list(list), do: List.first(list)
  def lookup(list, "last") when is_list(list), do: List.last(list)
  def lookup(string, "size") when is_binary(string), do: filter_size(string)

  # JavaScript's length, of a string and an array, and a string's characters by index.
  def lookup(list, "length") when is_list(list), do: length(list)
  def lookup(string, "length") when is_binary(string), do: filter_size(string)

  def lookup(string, key) when is_binary(string) do
    case index(key) do
      i when is_integer(i) and i >= 0 -> String.at(string, i)
      _other -> nil
    end
  end

  def lookup(list, key) when is_list(list) do
    case index(key) do
      nil -> nil
      i when i < 0 -> Enum.at(list, length(list) + i)
      i -> Enum.at(list, i)
    end
  end

  def lookup(_value, _key), do: nil

  defp key_string(key) when is_binary(key), do: key
  defp key_string(key), do: text(key)

  defp index(key) when is_integer(key), do: key
  defp index(key) when is_float(key) and key == trunc(key), do: trunc(key)

  defp index(key) when is_binary(key) do
    case Integer.parse(key) do
      {i, ""} -> i
      _other -> nil
    end
  end

  defp index(_key), do: nil

  @doc "The items a for loop goes through: a list's, a map's `[key, value]` pairs, or a string."
  def items(value, _bind), do: items(value)

  def items(list) when is_list(list), do: list
  def items(""), do: []
  def items(string) when is_binary(string), do: [string]
  def items(%SafeString{} = safe), do: items(Kernel.to_string(safe))

  def items(map) when is_map(map) and not is_struct(map),
    do: Enum.map(map, fn {k, v} -> [k, v] end)

  def items(_value), do: []

  ## Calls: operators and filters

  @doc """
  A call by the name Braces.Liquid.ToIR gives it: an operator, or one of Liquid's filters. A
  filter Liquid doesn't have gives its input, as LiquidJS's do.
  """
  def call(name, args, kwargs \\ %{})

  # Braces.IR's map and sum, of an `attribute`.
  def call(name, [value], %{"attribute" => attribute}) when name in ["map", "sum"],
    do: filter(name, [value, attribute])

  # Braces.IR's sort, with Jinja's keyword arguments: Liquid's sort is case_sensitive, and
  # sort_natural isn't.
  def call("sort", [value], kwargs) when is_map(kwargs) do
    attribute = Map.get(kwargs, "attribute", :undefined)

    sorted =
      if kwargs["case_sensitive"] in [true, "true"],
        do: filter_sort(value, attribute),
        else: filter_sort_natural(value, attribute)

    {:ok, if(kwargs["reverse"] in [true, "true"], do: Enum.reverse(sorted), else: sorted)}
  end

  def call(name, [value, property, nil], %{"null" => true})
      when name in ~w(where reject has find find_index),
      do: filter(name, [value, property, :null])

  def call(name, args, _kwargs) do
    case operator(name, args) do
      {:ok, value} -> {:ok, value}
      :unknown -> filter(Map.get(@liquid_names, name, name), args)
    end
  end

  defp filter(name, args) do
    function =
      try do
        String.to_existing_atom("filter_" <> name)
      rescue
        ArgumentError -> nil
      end

    arities = for {^function, arity} <- __MODULE__.__info__(:functions), do: arity
    given = length(args)

    cond do
      arities == [] ->
        {:ok, List.first(args)}

      given in arities ->
        filter_with(function, args, given)

      Enum.any?(arities, &(&1 > given)) ->
        filter_with(function, args, Enum.min(Enum.filter(arities, &(&1 > given))))

      true ->
        filter_with(function, args, Enum.max(arities))
    end
  end

  defp filter_with(function, args, arity) do
    args = Enum.take(args ++ List.duplicate(:undefined, arity), arity)
    {:ok, apply(__MODULE__, function, args)}
  catch
    {:liquid_error, description} -> {:error, description}
  end

  # A filter's error, as LiquidJS throws it.
  defp fail(description), do: throw({:liquid_error, description})

  defp operator("eq", [a, b]), do: {:ok, equals?(a, b)}
  defp operator("ne", [a, b]), do: {:ok, not equals?(a, b)}
  defp operator("lt", [a, b]), do: {:ok, js_compare(a, b, &</2)}
  defp operator("gt", [a, b]), do: {:ok, js_compare(a, b, &>/2)}
  defp operator("lte", [a, b]), do: {:ok, js_compare(a, b, &<=/2)}
  defp operator("gte", [a, b]), do: {:ok, js_compare(a, b, &>=/2)}
  defp operator("in", [item, container]), do: {:ok, contains?(container, item)}
  defp operator("is", [value, "liquid_empty"]), do: {:ok, empty?(value)}
  defp operator("is", [value, "blank"]), do: {:ok, blank?(value)}
  defp operator("liquid_range", [from, to]), do: {:ok, range(from, to)}

  defp operator("liquid_offset", [list, n]),
    do: {:ok, list |> items() |> Enum.drop(max(trunc(to_number(n)), 0))}

  defp operator("liquid_limit", [list, n]),
    do: {:ok, list |> items() |> Enum.take(max(trunc(to_number(n)), 0))}

  defp operator("liquid_limit", [list, n, offset]),
    do: operator("liquid_limit", [list, trunc(to_number(n)) + min(trunc(to_number(offset)), 0)])

  defp operator(_name, _args), do: :unknown

  @doc "Liquid's `==`: JavaScript's `===`, comparing lists item by item."
  def equals?(a, b) when a in [:empty, :blank] and b in [:empty, :blank], do: false
  def equals?(:empty, b), do: empty?(b)
  def equals?(a, :empty), do: empty?(a)
  def equals?(:blank, b), do: blank?(b)
  def equals?(a, :blank), do: blank?(a)

  def equals?(a, b) when is_list(a),
    do:
      is_list(b) and length(a) == length(b) and
        Enum.all?(Enum.zip(a, b), fn {x, y} -> equals?(x, y) end)

  def equals?(a, b) when is_number(a) and is_number(b), do: a == b
  def equals?(%SafeString{} = a, b), do: equals?(Kernel.to_string(a), b)
  def equals?(a, %SafeString{} = b), do: equals?(a, Kernel.to_string(b))
  def equals?(a, b) when a in [nil, :undefined], do: b in [nil, :undefined] and a == b
  def equals?(a, b), do: a === b

  defp empty?(value) when is_binary(value) or is_list(value), do: value in ["", []]
  defp empty?(%SafeString{} = safe), do: Kernel.to_string(safe) == ""
  defp empty?(map) when is_map(map) and not is_struct(map), do: map_size(map) == 0
  defp empty?(_value), do: false

  defp blank?(value) when value in [false, nil, :undefined], do: true

  defp blank?(value) when is_binary(value),
    do: String.trim(value, " ") |> then(&(&1 =~ ~r/\A\s*\z/))

  defp blank?(value), do: empty?(value)

  defp contains?(list, item) when is_list(list), do: Enum.any?(list, &equals?(&1, item))
  defp contains?(string, item) when is_binary(string), do: String.contains?(string, text(item))
  defp contains?(%SafeString{} = safe, item), do: contains?(Kernel.to_string(safe), item)
  defp contains?(_value, _item), do: false

  # JavaScript's <, >, <= and >=: strings compare as strings, anything else as numbers, and
  # a comparison with NaN, or with undefined, is false.
  defp js_compare(a, b, op) when a in [:empty, :blank] or b in [:empty, :blank],
    do: false && op

  # LiquidJS compares nothing with null.
  defp js_compare(a, b, _op) when a in [nil, :undefined] or b in [nil, :undefined], do: false

  defp js_compare(a, b, op) do
    case {primitive(a), primitive(b)} do
      {a, b} when is_binary(a) and is_binary(b) ->
        op.(utf16(a), utf16(b))

      {a, b} ->
        case {js_number(a), js_number(b)} do
          {x, y} when is_number(x) and is_number(y) -> op.(x, y)
          _nan -> false
        end
    end
  end

  defp utf16(string), do: :unicode.characters_to_binary(string, :utf8, :utf16)

  defp primitive(%SafeString{} = safe), do: Kernel.to_string(safe)
  defp primitive(list) when is_list(list), do: Enum.map_join(list, ",", &js_join_text/1)
  defp primitive(map) when is_map(map), do: "[object Object]"
  defp primitive(value), do: value

  defp js_join_text(value) when value in [nil, :undefined], do: ""
  defp js_join_text(value), do: js_string(value)

  @doc "JavaScript's Number(value): a number, or :nan."
  def js_number(value) when is_number(value), do: value
  def js_number(nil), do: 0
  def js_number(:undefined), do: :nan
  def js_number(true), do: 1
  def js_number(false), do: 0
  def js_number(%SafeString{} = safe), do: js_number(Kernel.to_string(safe))
  def js_number(list) when is_list(list), do: list |> primitive() |> js_number()

  def js_number(string) when is_binary(string) do
    trimmed = String.trim(string)

    cond do
      trimmed == "" -> 0
      trimmed in ["Infinity", "+Infinity"] -> :nan
      trimmed =~ ~r/\A[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?\z/ -> parse_number(trimmed)
      true -> :nan
    end
  end

  def js_number(_value), do: :nan

  defp parse_number(text) do
    if text =~ ~r/[.eE]/ do
      {float, ""} = Float.parse(normalize_float(text))
      integral(float)
    else
      String.to_integer(String.trim_leading(text, "+"))
    end
  end

  defp normalize_float(text) do
    text = String.trim_leading(text, "+")

    text
    |> String.replace(~r/\A(-?)\./, "\\g{1}0.")
    |> String.replace(~r/\.(?=[eE]|\z)/, ".0")
    |> then(&if(&1 =~ ~r/[.]/, do: &1, else: String.replace(&1, ~r/([eE])/, ".0\\1")))
  end

  defp integral(float) when float == trunc(float) and abs(float) < 1.0e15, do: trunc(float)
  defp integral(float), do: float

  @doc "LiquidJS's toNumber: Number(value), or 0."
  def to_number(value) do
    case js_number(value) do
      :nan -> 0
      number -> number
    end
  end

  # JavaScript's String(value): a list's items joined with commas.
  defp js_string(list) when is_list(list), do: Enum.map_join(list, ",", &js_join_text/1)
  defp js_string(value), do: text(value)

  defp range(from, to) do
    from = trunc(to_number(from))
    to = trunc(to_number(to))
    Enum.to_list(from..to//1)
  end

  defp str(value), do: text(value)

  defp list(value) when value in [nil, :undefined], do: []
  defp list(value) when is_list(value), do: value
  defp list(value), do: [value]

  defp number(result) when is_float(result), do: integral(result)
  defp number(result), do: result

  ## Filters: LiquidJS's, by their Liquid names.

  def filter_escape(v), do: escape(str(v))
  def filter_xml_escape(v), do: escape(str(v))

  def filter_escape_once(v),
    do: Regex.replace(~r/&(?!(?:[a-zA-Z]+|#\d+);)|<|>|"|'/, str(v), &@escapes[&1])

  def filter_newline_to_br(v), do: String.replace(str(v), ~r/\r?\n/, "<br />\n")

  def filter_strip_html(v) do
    str(v)
    |> String.replace(~r/<script[\s\S]*?<\/script>/, "")
    |> String.replace(~r/<style[\s\S]*?<\/style>/, "")
    |> String.replace(~r/<!--[\s\S]*?-->/, "")
    |> String.replace(~r/<[\s\S]*?>/, "")
  end

  def filter_abs(v), do: v |> to_number() |> abs()
  def filter_at_least(v, n), do: max(to_number(v), to_number(n)) |> number()
  def filter_at_most(v, n), do: min(to_number(v), to_number(n)) |> number()
  def filter_ceil(v), do: v |> to_number() |> Kernel.*(1.0) |> Float.ceil() |> trunc()
  def filter_floor(v), do: v |> to_number() |> Kernel.*(1.0) |> Float.floor() |> trunc()
  def filter_plus(a, b), do: number(to_number(a) + to_number(b))
  def filter_minus(a, b), do: number(to_number(a) - to_number(b))
  def filter_times(a, b), do: number(to_number(a) * to_number(b))

  def filter_divided_by(a, b), do: filter_divided_by(a, b, false)

  def filter_divided_by(a, b, integer) do
    {a, b} = {to_number(a), to_number(b)}

    cond do
      b == 0 -> if(a == 0, do: nil, else: nil)
      integer not in [false, nil, :undefined] -> floor(a / b)
      true -> number(a / b)
    end
  end

  def filter_modulo(a, b) do
    {a, b} = {to_number(a), to_number(b)}

    cond do
      b == 0 -> nil
      is_integer(a) and is_integer(b) -> Integer.mod(a, b)
      true -> number(:math.fmod(:math.fmod(a, b) + b, b))
    end
  end

  def filter_round(v), do: filter_round(v, 0)

  def filter_round(v, digits) when is_integer(v) and is_integer(digits) and digits >= 0, do: v

  # LiquidJS's round: the number's decimal digits shifted, `1.005` to `100.5`, rounded half up,
  # and shifted back, so 1.005 rounds to 1.01 where 1.005 * 100 would give 100.49999.
  def filter_round(v, digits) do
    v = to_number(v)
    digits = trunc(to_number(digits))

    rounded =
      v
      |> abs()
      |> shift_digits(digits)
      |> Kernel.+(0.5)
      |> Float.floor()
      |> shift_digits(-digits)

    number(if v < 0, do: -rounded, else: rounded)
  end

  defp shift_digits(number, digits) do
    [mantissa | exponent] =
      number |> Kernel.*(1.0) |> :erlang.float_to_binary([:short]) |> String.split("e")

    exponent = String.to_integer(List.first(exponent, "0")) + digits
    String.to_float(mantissa <> "e" <> Integer.to_string(exponent))
  end

  def filter_url_decode(v) do
    decoded = str(v) |> String.replace("+", " ") |> URI.decode()
    if String.valid?(decoded), do: decoded, else: fail("URI malformed")
  rescue
    ArgumentError -> fail("URI malformed")
  end

  def filter_url_encode(v),
    do:
      str(v)
      |> URI.encode(&(URI.char_unreserved?(&1) or &1 in ~c"!'()*"))
      |> String.replace("%20", "+")

  def filter_cgi_escape(v),
    do: str(v) |> URI.encode(&URI.char_unreserved?/1) |> String.replace("%20", "+")

  def filter_uri_escape(v),
    do:
      str(v) |> URI.encode(&(URI.char_reserved?(&1) or URI.char_unreserved?(&1) or &1 in ~c"[]"))

  def filter_join(v, sep) do
    sep = if sep in [nil, :undefined], do: " ", else: str(sep)
    v |> list() |> Enum.map_join(sep, &js_join_text/1)
  end

  def filter_join(v), do: filter_join(v, :undefined)

  def filter_first(v) when is_list(v), do: List.first(v)
  def filter_first(v) when is_binary(v), do: String.first(v) || ""
  def filter_first(_v), do: ""
  def filter_last(v) when is_list(v), do: List.last(v)
  def filter_last(v) when is_binary(v), do: String.last(v) || ""
  def filter_last(_v), do: ""
  def filter_reverse(v), do: v |> list() |> Enum.reverse()

  def filter_sort(v), do: filter_sort(v, :undefined)

  def filter_sort(v, property),
    do: v |> list() |> Enum.sort_by(&sort_key(&1, property), &ordered/2)

  def filter_sort_natural(v), do: filter_sort_natural(v, :undefined)

  def filter_sort_natural(v, property) do
    v
    |> list()
    |> Enum.sort_by(
      &case sort_key(&1, property) do
        key when is_binary(key) -> String.downcase(key)
        key -> key
      end,
      &ordered/2
    )
  end

  defp sort_key(item, property) when property in [nil, :undefined], do: item
  defp sort_key(item, property), do: property |> path() |> Enum.reduce(item, &lookup(&2, &1))

  # A property, as LiquidJS reads it: a path of keys, `a.b`, `a["b c"]`, `a['b'][0]`.
  defp path(property) when is_integer(property), do: [property]

  defp path(property) do
    property = str(property)

    case Regex.scan(
           ~r/\[\s*(?:"((?:[^"\\]|\\.)*)"|'((?:[^'\\]|\\.)*)'|(-?\d+))\s*\]|[^.\[\]]+/,
           property
         ) do
      [] -> [property]
      parts -> Enum.map(parts, &path_part/1)
    end
  end

  defp path_part([_all, double]), do: unescape(double)
  defp path_part([_all, "", single]), do: unescape(single)
  defp path_part([_all, "", "", index]), do: String.to_integer(index)
  defp path_part([key]), do: key

  defp unescape(text), do: String.replace(text, ~r/\\(.)/, "\\1")

  # Nil sorts last; otherwise JavaScript's `<`.
  defp ordered(a, b) when a in [nil, :undefined], do: b in [nil, :undefined]
  defp ordered(_a, b) when b in [nil, :undefined], do: true
  defp ordered(a, b), do: not js_compare(a, b, &>/2)

  def filter_size(v) when is_list(v), do: length(v)
  def filter_size(v) when is_binary(v), do: v |> utf16() |> byte_size() |> div(2)
  def filter_size(v) when is_map(v) and not is_struct(v), do: map_size(v)
  def filter_size(_v), do: 0

  def filter_map(v, property), do: v |> list() |> Enum.map(&sort_key(&1, property))

  def filter_sum(v), do: filter_sum(v, :undefined)

  def filter_sum(v, property) do
    v
    |> list()
    |> Enum.map(&if(property in [nil, :undefined], do: &1, else: lookup(&1, str(property))))
    |> Enum.map(&js_number/1)
    |> Enum.map(&if(&1 == :nan, do: 0, else: &1))
    |> Enum.sum()
    |> number()
  end

  def filter_compact(v), do: v |> list() |> Enum.reject(&(&1 in [nil, :undefined]))
  def filter_concat(v), do: list(v)
  def filter_concat(v, other), do: list(v) ++ list(other)
  def filter_push(v, item), do: list(v) ++ [item]
  def filter_unshift(v, item), do: [item | list(v)]
  def filter_pop(v), do: v |> list() |> Enum.drop(-1)
  def filter_shift(v), do: v |> list() |> Enum.drop(1)

  def filter_slice(v, begin), do: filter_slice(v, begin, 1)

  def filter_slice(v, _begin, _length) when v in [nil, :undefined], do: []

  def filter_slice(v, begin, length) do
    {begin, length} =
      {trunc(to_number(begin)), if(length == :undefined, do: 1, else: trunc(to_number(length)))}

    if is_list(v) do
      begin = if begin < 0, do: length(v) + begin, else: begin
      if begin < 0 or length < 0, do: [], else: Enum.slice(v, begin, length)
    else
      chars = String.codepoints(str(v))
      begin = if begin < 0, do: length(chars) + begin, else: begin
      if begin < 0 or length < 0, do: "", else: chars |> Enum.slice(begin, length) |> Enum.join()
    end
  end

  def filter_where(v), do: filter_where(v, :undefined, :undefined)
  def filter_where(v, property), do: filter_where(v, property, :undefined)

  def filter_where(_v, :undefined, _expected), do: []

  def filter_where(v, property, expected),
    do: v |> list() |> Enum.filter(&matches?(&1, property, expected))

  def filter_reject(v, property), do: filter_reject(v, property, :undefined)

  def filter_reject(v, property, expected),
    do: v |> list() |> Enum.reject(&matches?(&1, property, expected))

  def filter_has(v, property), do: filter_has(v, property, :undefined)

  def filter_has(v, property, expected),
    do: v |> list() |> Enum.any?(&matches?(&1, property, expected))

  def filter_find(v, property), do: filter_find(v, property, :undefined)

  def filter_find(v, property, expected),
    do: v |> list() |> Enum.find(:undefined, &matches?(&1, property, expected))

  def filter_find_index(v, property), do: filter_find_index(v, property, :undefined)

  def filter_find_index(v, property, expected),
    do: v |> list() |> Enum.find_index(&matches?(&1, property, expected)) || :undefined

  # A nil or missing target tests the property for truth, as LiquidJS's `== null` does.
  defp matches?(item, property, expected) do
    value = sort_key(item, property)

    cond do
      expected == :null -> value in [nil, :undefined]
      expected in [nil, :undefined] -> truthy?(value)
      true -> equals?(value, expected)
    end
  end

  def filter_group_by(v, property) do
    v
    |> items()
    |> Enum.reduce([], fn item, groups ->
      key = sort_key(item, property)

      case Enum.find_index(groups, fn {k, _} -> equals?(k, key) end) do
        nil -> groups ++ [{key, [item]}]
        i -> List.update_at(groups, i, fn {k, items} -> {k, items ++ [item]} end)
      end
    end)
    |> Enum.map(fn {name, items} -> %Group{name: name, items: items} end)
  end

  def filter_uniq(v), do: v |> list() |> Enum.uniq()

  # What Braces.Liquid.ToIR makes of find_exp, has_exp, find_index_exp and group_by_exp, of
  # the items their expression selects or gives.
  def filter_liquid_find(selected), do: selected |> list() |> List.first(:undefined)
  def filter_liquid_same(a, b), do: a === b
  def filter_liquid_js_truthy(v), do: v not in [false, nil, :undefined, "", 0] and v != 0.0
  def filter_liquid_has(selected), do: list(selected) != []

  def filter_liquid_find_index(v, selected) do
    case list(selected) do
      [] -> :undefined
      [first | _rest] -> v |> items() |> Enum.find_index(&(&1 === first)) || :undefined
    end
  end

  def filter_liquid_group_by_keys(v, keys) do
    v
    |> items()
    |> Enum.zip(list(keys))
    |> Enum.reduce([], fn {item, key}, groups ->
      case Enum.find_index(groups, fn {k, _} -> equals?(k, key) end) do
        nil -> groups ++ [{key, [item]}]
        i -> List.update_at(groups, i, fn {k, items} -> {k, items ++ [item]} end)
      end
    end)
    |> Enum.map(fn {name, items} -> %Group{name: name, items: items} end)
  end

  def filter_append(_v, :undefined), do: fail("append expect 2 arguments")
  def filter_append(v, other), do: str(v) <> str(other)
  def filter_prepend(_v, :undefined), do: fail("prepend expect 2 arguments")
  def filter_prepend(v, other), do: str(other) <> str(v)
  def filter_lstrip(v), do: String.trim_leading(str(v))

  def filter_lstrip(v, chars),
    do:
      if(chars in [nil, :undefined, ""],
        do: filter_lstrip(v),
        else: trim_chars(str(v), str(chars), :leading)
      )

  def filter_rstrip(v), do: String.trim_trailing(str(v))

  def filter_rstrip(v, chars),
    do:
      if(chars in [nil, :undefined, ""],
        do: filter_rstrip(v),
        else: trim_chars(str(v), str(chars), :trailing)
      )

  def filter_strip(v), do: String.trim(str(v))

  def filter_strip(v, chars),
    do:
      if(chars in [nil, :undefined, ""],
        do: filter_strip(v),
        else: str(v) |> trim_chars(str(chars), :leading) |> trim_chars(str(chars), :trailing)
      )

  defp trim_chars(string, chars, side) do
    set = String.codepoints(chars)
    codepoints = String.codepoints(string)

    case side do
      :leading ->
        codepoints |> Enum.drop_while(&(&1 in set)) |> Enum.join()

      :trailing ->
        codepoints
        |> Enum.reverse()
        |> Enum.drop_while(&(&1 in set))
        |> Enum.reverse()
        |> Enum.join()
    end
  end

  def filter_downcase(v), do: String.downcase(str(v))
  def filter_upcase(v), do: String.upcase(str(v))
  def filter_remove(v, part), do: String.replace(str(v), str(part), "")
  def filter_remove_first(v, part), do: String.replace(str(v), str(part), "", global: false)
  def filter_remove_last(v, part), do: replace_last(str(v), str(part), "")

  def filter_split(v, sep) do
    string = str(v)
    sep = str(sep)

    parts =
      cond do
        sep == " " ->
          string
          |> String.trim(" ")
          |> then(&String.replace(&1, ~r/\A[ \t\n\v\f\r]+|[ \t\n\v\f\r]+\z/, ""))
          |> then(&if(&1 == "", do: [], else: String.split(&1, ~r/[ \t\n\v\f\r]+/)))

        sep == "" ->
          String.codepoints(string)

        true ->
          String.split(string, sep)
      end

    parts |> Enum.reverse() |> Enum.drop_while(&(&1 == "")) |> Enum.reverse()
  end

  def filter_strip_newlines(v), do: String.replace(str(v), ~r/\r?\n/, "")
  def filter_squish(v), do: str(v) |> String.replace(~r/\s+/u, " ") |> String.trim()

  def filter_capitalize(v) do
    case str(v) do
      "" ->
        ""

      string ->
        {first, rest} = String.split_at(string, 1)
        String.upcase(first) <> String.downcase(rest)
    end
  end

  def filter_replace(v, pattern, replacement),
    do: String.replace(str(v), str(pattern), str(replacement))

  def filter_replace_first(v, pattern, replacement),
    do: String.replace(str(v), str(pattern), str(replacement), global: false)

  def filter_replace_last(v, pattern, replacement),
    do: replace_last(str(v), str(pattern), str(replacement))

  defp replace_last(string, pattern, replacement) do
    case :binary.matches(string, pattern) do
      [] ->
        string

      matches ->
        {at, size} = List.last(matches)

        binary_part(string, 0, at) <>
          replacement <> binary_part(string, at + size, byte_size(string) - at - size)
    end
  end

  def filter_truncate(v), do: filter_truncate(v, 50, "...")
  def filter_truncate(v, n), do: filter_truncate(v, n, "...")

  def filter_truncate(v, n, ellipsis) do
    string = str(v)
    n = if n == :undefined, do: 50, else: trunc(to_number(n))
    ellipsis = if ellipsis == :undefined, do: "...", else: str(ellipsis)
    chars = String.codepoints(string)

    if length(chars) <= n,
      do: v,
      else:
        Enum.join(Enum.take(chars, max(n - length(String.codepoints(ellipsis)), 0))) <> ellipsis
  end

  def filter_truncatewords(v), do: filter_truncatewords(v, 15, "...")
  def filter_truncatewords(v, n), do: filter_truncatewords(v, n, "...")

  # LiquidJS's truncatewords: the text's words, split on whitespace as JavaScript splits it, so a
  # trailing space makes an empty last word.
  def filter_truncatewords(v, n, ellipsis) do
    string = str(v)
    n = if n == :undefined, do: 15, else: to_number(n)
    n = if n <= 0, do: 1, else: floor(n)
    ellipsis = if ellipsis == :undefined, do: "...", else: str(ellipsis)
    words = String.split(String.trim_leading(string), ~r/\s+/)

    if length(words) <= n,
      do: string,
      else: Enum.join(Enum.take(words, n), " ") <> ellipsis
  end

  def filter_normalize_whitespace(v), do: String.replace(str(v), ~r/\s+/u, " ")

  @cjk ~r/[\p{Han}\p{Katakana}\p{Hiragana}\p{Hangul}]/u

  def filter_number_of_words(v), do: filter_number_of_words(v, :undefined)

  # Jekyll's number_of_words: words between whitespace, or with "cjk", each Chinese, Japanese
  # and Korean character a word too; "auto" counts as "cjk" when there are any.
  def filter_number_of_words(v, mode) do
    text = str(v)
    cjk = Regex.scan(@cjk, text) |> length()

    cond do
      mode == "cjk" or (mode == "auto" and cjk > 0) ->
        words = text |> String.replace(@cjk, " ") |> String.split(~r/\s+/u, trim: true)
        cjk + length(words)

      true ->
        text |> String.split(~r/\s+/u, trim: true) |> length()
    end
  end

  @slugify %{
    "raw" => ~r/\s+/u,
    "default" => ~r/[^\p{M}\p{L}\p{Nd}]+/u,
    "pretty" => ~r/[^\p{M}\p{L}\p{Nd}._~!$&'()+,;=@]+/u,
    "ascii" => ~r/[^A-Za-z0-9]+/,
    "latin" => ~r/[^\p{M}\p{L}\p{Nd}]+/u
  }

  def filter_slugify(v), do: filter_slugify(v, "default", false)
  def filter_slugify(v, mode), do: filter_slugify(v, mode, false)

  # Jekyll's slugify: the characters the mode doesn't keep replaced by hyphens, hyphens not
  # repeated or at the ends, and lowercase unless `cased`. "none" or a mode it doesn't know
  # only lowercases it, and "latin" takes accents off first.
  def filter_slugify(v, mode, cased) do
    text = str(v)
    mode = if mode in [nil, :undefined], do: "default", else: str(mode)

    slug =
      case Map.fetch(@slugify, mode) do
        {:ok, pattern} ->
          text = if mode == "latin", do: latin(text), else: text

          text
          |> String.replace(pattern, "-")
          |> String.replace(~r/-+/, "-")
          |> String.trim("-")

        :error ->
          text
      end

    if truthy?(cased) and cased != :undefined, do: slug, else: String.downcase(slug)
  end

  defp latin(text),
    do: text |> :unicode.characters_to_nfd_binary() |> String.replace(~r/\p{Mn}/u, "")

  # Jekyll's date filters.
  def filter_date_to_xmlschema(v), do: date_with(v, &xmlschema/1)

  def filter_date_to_rfc822(v),
    do: date_with(v, &Calendar.strftime(&1, "%a, %d %b %Y %H:%M:%S %z"))

  def filter_date_to_string(v), do: filter_date_to_string(v, :undefined, :undefined)
  def filter_date_to_string(v, type), do: filter_date_to_string(v, type, :undefined)
  def filter_date_to_string(v, type, style), do: date_with(v, &jekyll_date(&1, "%b", type, style))
  def filter_date_to_long_string(v), do: filter_date_to_long_string(v, :undefined, :undefined)
  def filter_date_to_long_string(v, type), do: filter_date_to_long_string(v, type, :undefined)

  def filter_date_to_long_string(v, type, style),
    do: date_with(v, &jekyll_date(&1, "%B", type, style))

  defp date_with(v, format) do
    case to_datetime(v) do
      nil -> v
      datetime -> format.(datetime)
    end
  end

  defp xmlschema(datetime) do
    offset = Calendar.strftime(datetime, "%z")
    {hours, minutes} = String.split_at(offset, 3)
    Calendar.strftime(datetime, "%Y-%m-%dT%H:%M:%S") <> hours <> ":" <> minutes
  end

  # 07 Nov 2008, 7th Nov 2008, or in the US style, Nov 7th, 2008.
  defp jekyll_date(datetime, month, "ordinal", style) do
    day = datetime.day
    ordinal = Integer.to_string(day) <> ordinal_suffix(day)
    month = Calendar.strftime(datetime, month)

    if style == "US",
      do: "#{month} #{ordinal}, #{datetime.year}",
      else: "#{ordinal} #{month} #{datetime.year}"
  end

  defp jekyll_date(datetime, month, _type, _style),
    do: Calendar.strftime(datetime, "%d #{month} %Y")

  defp ordinal_suffix(day) when rem(day, 100) in 11..13, do: "th"
  defp ordinal_suffix(day) when rem(day, 10) == 1, do: "st"
  defp ordinal_suffix(day) when rem(day, 10) == 2, do: "nd"
  defp ordinal_suffix(day) when rem(day, 10) == 3, do: "rd"
  defp ordinal_suffix(_day), do: "th"

  # A random item, or `count` of them; of a string, its characters.
  def filter_sample(v), do: filter_sample(v, :undefined)

  def filter_sample(v, count) when is_binary(v) do
    case filter_sample(String.graphemes(v), count) do
      list when is_list(list) -> Enum.join(list)
      one -> one
    end
  end

  def filter_sample(v, :undefined),
    do: v |> list() |> then(&if(&1 == [], do: :undefined, else: Enum.random(&1)))

  def filter_sample(v, count) do
    case Enum.take_random(list(v), max(trunc(to_number(count)), 0)) do
      [one] -> one
      many -> many
    end
  end

  def filter_array_to_sentence_string(v), do: filter_array_to_sentence_string(v, "and")

  def filter_array_to_sentence_string(v, connector) do
    connector = if connector == :undefined, do: "and", else: str(connector)

    case list(v) do
      [] ->
        ""

      [one] ->
        one

      [a, b] ->
        "#{text(a)} #{connector} #{text(b)}"

      items ->
        Enum.map_join(Enum.drop(items, -1), ", ", &js_join_text/1) <>
          ", #{connector} #{text(List.last(items))}"
    end
  end

  def filter_base64_encode(v), do: Base.encode64(str(v))

  def filter_base64_decode(v) do
    case Base.decode64(str(v), padding: false) do
      {:ok, decoded} -> decoded
      :error -> fail("invalid base64 provided to base64_decode")
    end
  end

  # Liquid's date: a time, a number of seconds since 1970, or a date string, written with
  # strftime's format. Times are UTC, or at the offset given in minutes; a value that isn't a
  # date is written as it is.
  def filter_date(v), do: filter_date(v, :undefined, :undefined)
  def filter_date(v, format), do: filter_date(v, format, :undefined)

  def filter_date(v, format, offset) do
    case to_datetime(v) do
      nil ->
        v

      datetime ->
        datetime = shift(datetime, offset)

        format =
          if format in [nil, :undefined], do: "%A, %B %-d, %Y at %-I:%M %P %z", else: str(format)

        format
        |> String.replace("%s", Integer.to_string(DateTime.to_unix(datetime)))
        |> then(&Calendar.strftime(datetime, &1))
    end
  end

  defp to_datetime(%DateTime{} = datetime), do: datetime
  defp to_datetime(%NaiveDateTime{} = naive), do: DateTime.from_naive!(naive, "Etc/UTC")
  defp to_datetime(%Date{} = date), do: DateTime.new!(date, ~T[00:00:00])
  defp to_datetime(seconds) when is_number(seconds), do: DateTime.from_unix!(trunc(seconds))
  defp to_datetime(now) when now in ["now", "today"], do: DateTime.utc_now()

  defp to_datetime(string) when is_binary(string) do
    cond do
      string =~ ~r/\A-?\d+\z/ ->
        DateTime.from_unix!(String.to_integer(string))

      match?({:ok, _, _}, DateTime.from_iso8601(string)) ->
        {:ok, datetime, _offset} = DateTime.from_iso8601(string)
        datetime

      match?({:ok, _}, NaiveDateTime.from_iso8601(string)) ->
        string |> NaiveDateTime.from_iso8601!() |> to_datetime()

      match?({:ok, _}, Date.from_iso8601(string)) ->
        string |> Date.from_iso8601!() |> to_datetime()

      true ->
        nil
    end
  end

  defp to_datetime(_value), do: nil

  defp shift(datetime, minutes) when is_number(minutes) do
    seconds = -trunc(minutes * 60)

    %{
      DateTime.add(datetime, seconds)
      | utc_offset: seconds,
        std_offset: 0,
        zone_abbr: offset_name(seconds),
        time_zone: offset_name(seconds)
    }
  end

  # A time zone's name, "America/New_York", by the time zone database Elixir is configured with.
  defp shift(datetime, zone) when is_binary(zone) do
    case DateTime.shift_zone(datetime, zone) do
      {:ok, shifted} -> shifted
      {:error, _reason} -> datetime
    end
  end

  defp shift(datetime, _offset), do: datetime

  defp offset_name(seconds) do
    sign = if seconds < 0, do: "-", else: "+"
    minutes = div(abs(seconds), 60)

    sign <>
      String.pad_leading("#{div(minutes, 60)}", 2, "0") <>
      String.pad_leading("#{rem(minutes, 60)}", 2, "0")
  end

  def filter_sha256(v), do: :crypto.hash(:sha256, str(v)) |> Base.encode16(case: :lower)

  def filter_hmac_sha256(v, key),
    do: :crypto.mac(:hmac, :sha256, str(key), str(v)) |> Base.encode16(case: :lower)

  def filter_default(v, fallback), do: filter_default(v, fallback, :undefined)

  def filter_default(v, fallback, _allow_false) when is_binary(v) or is_list(v),
    do: if(v in ["", []], do: fallback, else: v)

  def filter_default(false, fallback, allow_false),
    do: if(truthy?(allow_false), do: false, else: fallback)

  def filter_default(v, fallback, _allow_false), do: if(truthy?(v), do: v, else: fallback)

  def filter_raw(v), do: v

  def filter_json(v), do: json(v, 0)
  def filter_json(v, space), do: json(v, space)
  def filter_jsonify(v), do: json(v, 0)
  def filter_jsonify(v, space), do: json(v, space)
  def filter_inspect(v), do: json(v, 0)
  def filter_inspect(v, space), do: json(v, space)

  defp json(:undefined, _space), do: :undefined

  defp json(v, space) do
    space = if space == :undefined, do: 0, else: max(trunc(to_number(space)), 0)
    v |> encode(String.duplicate(" ", space), "") |> IO.iodata_to_binary()
  end

  # JSON.stringify(value, null, space): objects' keys in order, a group's name before its items.
  # A group without a name has none in JSON, as JSON.stringify leaves out what's undefined.
  defp encode(%Group{name: name, items: items}, indent, at) when name in [nil, :undefined],
    do: object([{"items", items}], indent, at)

  defp encode(%Group{name: name, items: items}, indent, at),
    do: object([{"name", name}, {"items", items}], indent, at)

  defp encode(%SafeString{} = safe, indent, at), do: encode(Kernel.to_string(safe), indent, at)
  defp encode(:undefined, _indent, _at), do: "null"
  defp encode(list, _indent, _at) when list == [], do: "[]"

  defp encode(list, indent, at) when is_list(list) do
    inner = at <> indent
    items = Enum.map(list, &encode(&1, indent, inner))
    wrap("[", "]", items, indent, at)
  end

  defp encode(map, indent, at) when is_map(map) and not is_struct(map),
    do: object(Enum.map(map, fn {k, v} -> {text(k), v} end), indent, at)

  defp encode(value, _indent, _at), do: JSON.encode!(value)

  defp object([], _indent, _at), do: "{}"

  defp object(pairs, indent, at) do
    inner = at <> indent
    colon = if indent == "", do: ":", else: ": "
    items = Enum.map(pairs, fn {k, v} -> [JSON.encode!(k), colon, encode(v, indent, inner)] end)
    wrap("{", "}", items, indent, at)
  end

  defp wrap(open, close, items, "", _at), do: [open, Enum.intersperse(items, ","), close]

  defp wrap(open, close, items, indent, at) do
    inner = "\n" <> at <> indent
    [open, inner, Enum.intersperse(items, ["," | inner]), "\n", at, close]
  end

  def filter_to_integer(v), do: js_number(v) |> then(&if(&1 == :nan, do: nil, else: &1))
end
