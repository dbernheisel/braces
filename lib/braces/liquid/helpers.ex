defmodule Braces.Liquid.Helpers do
  @moduledoc ~S"""
  Built-in Liquid filters. Each function includes an example in Liquid syntax.

  ## Expression filters

  These forms are handled by the parser because the argument is a Liquid expression.

  ### `find_exp`

  Return the first record matching an expression.

      iex> template = "{% assign found = value | find_exp: \"item\", \"item.price > 2\" %}{{ found.name }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Cake"}

  ### `find_index_exp`

  Return the index of the first match. Supply the item name and expression as strings.

      iex> template = "{{ value | find_index_exp: \"item\", \"item.price > 2\" }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "1"}

  ### `group_by_exp`

  Group items by an expression. Supply the item name and expression as strings.

      iex> template = "{{ value | group_by_exp: \"item\", \"item.price\" | map: \"name\" | join: \", \" }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "2, 5"}

  ### `has_exp`

  Report whether a record matches. Supply the item name and expression as strings.

      iex> template = "{{ value | has_exp: \"item\", \"item.price > 2\" }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "true"}

  ### `reject_exp`

  Drop the records that match. Supply the item name and expression as strings.

      iex> template = "{{ value | reject_exp: \"item\", \"item.price > 2\" | map: \"name\" | join: \", \" }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### `where_exp`

  Keep the records that match. Supply the item name and expression as strings.

      iex> template = "{{ value | where_exp: \"item\", \"item.price > 2\" | map: \"name\" | join: \", \" }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Cake"}
  """

  # How Liquid's values behave, as LiquidJS has them, for Braces.IR.Renderer: which are true,
  # how they're written, compared and looked up, and Liquid's standard filters, by the names
  # Braces.Liquid.ToIR gives them. Numbers, comparisons and text follow JavaScript, as LiquidJS
  # does: `1.0` is written `1`, `10 | divided_by: 4` is `2.5`, and `"10" > 9` is true.

  import Kernel, except: [to_string: 1]

  alias Braces.SafeString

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
    "liquid_escape" => "escape",
    "liquid_escape_once" => "escape_once",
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
  def text({:safe, iodata}), do: IO.iodata_to_binary(iodata)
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

  @doc ~S"""
  HTML-escape the input.

  ### Liquid `escape`

      iex> template = "{{ value | escape }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Liquid.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}
  """
  def filter_escape(v), do: escape(str(v))

  @doc ~S"""
  Encode text for XML.

  ### Liquid `xml_escape`

      iex> template = "{{ value | xml_escape }}"
      iex> data = %{"value" => "<tea> & cake"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "&lt;tea&gt; &amp; cake"}
  """
  def filter_xml_escape(v), do: escape(str(v))

  @doc ~S"""
  Escape text while retaining existing entities.

  ### Liquid `escape_once`

      iex> template = "{{ value | escape_once }}"
      iex> data = %{"value" => "&amp; <b>"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "&amp; &lt;b&gt;"}
  """
  def filter_escape_once(v),
    do: Regex.replace(~r/&(?!(?:[a-zA-Z]+|#\d+);)|<|>|"|'/, str(v), &@escapes[&1])

  @doc ~S"""
  Insert an HTML break before each newline.

  ### Liquid `newline_to_br`

      iex> template = "{{ value | newline_to_br }}"
      iex> data = %{"value" => "one\ntwo"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "one<br />\ntwo"}
  """
  def filter_newline_to_br(v), do: String.replace(str(v), ~r/\r?\n/, "<br />\n")

  @doc ~S"""
  Remove HTML tags.

  ### Liquid `strip_html`

      iex> template = "{{ value | strip_html }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea"}
  """
  def filter_strip_html(v) do
    str(v)
    |> String.replace(~r/<script[\s\S]*?<\/script>/, "")
    |> String.replace(~r/<style[\s\S]*?<\/style>/, "")
    |> String.replace(~r/<!--[\s\S]*?-->/, "")
    |> String.replace(~r/<[\s\S]*?>/, "")
  end

  @doc ~S"""
  Return the absolute value.

  ### Liquid `abs`

      iex> template = "{{ value | abs }}"
      iex> data = %{"value" => -4}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "4"}
  """
  def filter_abs(v), do: v |> to_number() |> abs()

  @doc ~S"""
  Clamp a number to a minimum.

  ### Liquid `at_least`

      iex> template = "{{ value | at_least: 5 }}"
      iex> data = %{"value" => 2}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "5"}
  """
  def filter_at_least(v, n), do: max(to_number(v), to_number(n)) |> number()

  @doc ~S"""
  Clamp a number to a maximum.

  ### Liquid `at_most`

      iex> template = "{{ value | at_most: 5 }}"
      iex> data = %{"value" => 9}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "5"}
  """
  def filter_at_most(v, n), do: min(to_number(v), to_number(n)) |> number()

  @doc ~S"""
  Round up to an integer.

  ### Liquid `ceil`

      iex> template = "{{ value | ceil }}"
      iex> data = %{"value" => 2.1}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "3"}
  """
  def filter_ceil(v), do: v |> to_number() |> Kernel.*(1.0) |> Float.ceil() |> trunc()

  @doc ~S"""
  Round down to an integer.

  ### Liquid `floor`

      iex> template = "{{ value | floor }}"
      iex> data = %{"value" => 2.9}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "2"}
  """
  def filter_floor(v), do: v |> to_number() |> Kernel.*(1.0) |> Float.floor() |> trunc()

  @doc ~S"""
  Add to the input.

  ### Liquid `plus`

      iex> template = "{{ value | plus: 2 }}"
      iex> data = %{"value" => 9}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "11"}
  """
  def filter_plus(a, b), do: number(to_number(a) + to_number(b))

  @doc ~S"""
  Subtract from the input.

  ### Liquid `minus`

      iex> template = "{{ value | minus: 2 }}"
      iex> data = %{"value" => 9}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "7"}
  """
  def filter_minus(a, b), do: number(to_number(a) - to_number(b))

  @doc ~S"""
  Multiply by the supplied number.

  ### Liquid `times`

      iex> template = "{{ value | times: 2 }}"
      iex> data = %{"value" => 9}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "18"}
  """
  def filter_times(a, b), do: number(to_number(a) * to_number(b))

  @doc ~S"""
  Divide by the supplied number.

  ### Liquid `divided_by`

      iex> template = "{{ value | divided_by: 2 }}"
      iex> data = %{"value" => 9}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "4.5"}
  """
  def filter_divided_by(a, b), do: filter_divided_by(a, b, false)

  def filter_divided_by(a, b, integer) do
    {a, b} = {to_number(a), to_number(b)}

    cond do
      b == 0 -> if(a == 0, do: nil, else: nil)
      integer not in [false, nil, :undefined] -> floor(a / b)
      true -> number(a / b)
    end
  end

  @doc ~S"""
  Return the remainder.

  ### Liquid `modulo`

      iex> template = "{{ value | modulo: 2 }}"
      iex> data = %{"value" => 9}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "1"}
  """
  def filter_modulo(a, b) do
    {a, b} = {to_number(a), to_number(b)}

    cond do
      b == 0 -> nil
      is_integer(a) and is_integer(b) -> Integer.mod(a, b)
      true -> number(:math.fmod(:math.fmod(a, b) + b, b))
    end
  end

  @doc ~S"""
  Round a number to the supplied precision.

  ### Liquid `round`

      iex> template = "{{ value | round: 2 }}"
      iex> data = %{"value" => 2.456}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "2.46"}
  """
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

  @doc ~S"""
  Decode a URL-encoded value.

  ### Liquid `url_decode`

      iex> template = "{{ value | url_decode }}"
      iex> data = %{"value" => "a+b%26c"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "a b&c"}
  """
  def filter_url_decode(v) do
    decoded = str(v) |> String.replace("+", " ") |> URI.decode()
    if String.valid?(decoded), do: decoded, else: fail("URI malformed")
  rescue
    ArgumentError -> fail("URI malformed")
  end

  @doc ~S"""
  URL-encode text.

  ### Liquid `url_encode`

      iex> template = "{{ value | url_encode }}"
      iex> data = %{"value" => "a b&c"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "a+b%26c"}
  """
  def filter_url_encode(v),
    do:
      str(v)
      |> URI.encode(&(URI.char_unreserved?(&1) or &1 in ~c"!'()*"))
      |> String.replace("%20", "+")

  @doc ~S"""
  Encode text as a form query value.

  ### Liquid `cgi_escape`

      iex> template = "{{ value | cgi_escape }}"
      iex> data = %{"value" => "a b&c"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "a+b%26c"}
  """
  def filter_cgi_escape(v),
    do: str(v) |> URI.encode(&URI.char_unreserved?/1) |> String.replace("%20", "+")

  @doc ~S"""
  Percent-encode URI text.

  ### Liquid `uri_escape`

      iex> template = "{{ value | uri_escape }}"
      iex> data = %{"value" => "a b"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "a%20b"}
  """
  def filter_uri_escape(v),
    do:
      str(v) |> URI.encode(&(URI.char_reserved?(&1) or URI.char_unreserved?(&1) or &1 in ~c"[]"))

  def filter_join(v, sep) do
    sep = if sep in [nil, :undefined], do: " ", else: str(sep)
    v |> list() |> Enum.map_join(sep, &js_join_text/1)
  end

  @doc ~S"""
  Join items using a separator.

  ### Liquid `join`

      iex> template = "{{ value | join: \", \" }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}
  """
  def filter_join(v), do: filter_join(v, :undefined)

  @doc ~S"""
  Return the first item.

  ### Liquid `first`

      iex> template = "{{ value | first }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea"}
  """
  def filter_first(v) when is_list(v), do: List.first(v)
  def filter_first(v) when is_binary(v), do: String.first(v) || ""
  def filter_first(_v), do: ""

  @doc ~S"""
  Return the last item.

  ### Liquid `last`

      iex> template = "{{ value | last }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Cake"}
  """
  def filter_last(v) when is_list(v), do: List.last(v)
  def filter_last(v) when is_binary(v), do: String.last(v) || ""
  def filter_last(_v), do: ""

  @doc ~S"""
  Reverse the order of a list.

  ### Liquid `reverse`

      iex> template = "{{ value | reverse | join: \",\" }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "3,2,1"}
  """
  def filter_reverse(v), do: v |> list() |> Enum.reverse()

  @doc ~S"""
  Order the input values.

  ### Liquid `sort`

      iex> template = "{{ value | sort | join: \",\" }}"
      iex> data = %{"value" => [3, 1, 2]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "1,2,3"}
  """
  def filter_sort(v), do: filter_sort(v, :undefined)

  def filter_sort(v, property),
    do: v |> list() |> Enum.sort_by(&sort_key(&1, property), &ordered/2)

  @doc ~S"""
  Sort strings without regard to case.

  ### Liquid `sort_natural`

      iex> template = "{{ value | sort_natural | join: \",\" }}"
      iex> data = %{"value" => ["b", "A"]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "A,b"}
  """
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

  @doc ~S"""
  Count the elements in a collection.

  ### Liquid `size`

      iex> template = "{{ value | size }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "2"}
  """
  def filter_size(v) when is_list(v), do: length(v)
  def filter_size(v) when is_binary(v), do: v |> utf16() |> byte_size() |> div(2)
  def filter_size(v) when is_map(v) and not is_struct(v), do: map_size(v)
  def filter_size(_v), do: 0

  @doc ~S"""
  Extract a property from each record.

  ### Liquid `map`

      iex> template = "{{ value | map: \"name\" | join: \", \" }}"
      iex> data = %{"value" => [%{"name" => "Tea"}, %{"name" => "Cake"}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}
  """
  def filter_map(v, property), do: v |> list() |> Enum.map(&sort_key(&1, property))

  @doc ~S"""
  Add the values in a list.

  ### Liquid `sum`

      iex> template = "{{ value | sum }}"
      iex> data = %{"value" => [2, 4, 1]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "7"}
  """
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

  @doc ~S"""
  Remove null items.

  ### Liquid `compact`

      iex> template = "{{ value | compact | join: \",\" }}"
      iex> data = %{"value" => [1, nil, 2]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "1,2"}
  """
  def filter_compact(v), do: v |> list() |> Enum.reject(&(&1 in [nil, :undefined]))

  @doc ~S"""
  Append a second array.

  ### Liquid `concat`

      iex> template = "{{ value | concat: other | join: \",\" }}"
      iex> data = %{"value" => [1, 2], "other" => [3, 4]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "1,2,3,4"}
  """
  def filter_concat(v), do: list(v)
  def filter_concat(v, other), do: list(v) ++ list(other)

  @doc ~S"""
  Add an item at the end.

  ### Liquid `push`

      iex> template = "{{ value | push: 3 | join: \",\" }}"
      iex> data = %{"value" => [1, 2]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "1,2,3"}
  """
  def filter_push(v, item), do: list(v) ++ [item]

  @doc ~S"""
  Insert an item at the beginning.

  ### Liquid `unshift`

      iex> template = "{{ value | unshift: 1 | join: \",\" }}"
      iex> data = %{"value" => [2, 3]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "1,2,3"}
  """
  def filter_unshift(v, item), do: [item | list(v)]

  @doc ~S"""
  Remove the final item.

  ### Liquid `pop`

      iex> template = "{{ value | pop | join: \",\" }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "1,2"}
  """
  def filter_pop(v), do: v |> list() |> Enum.drop(-1)

  @doc ~S"""
  Remove the first item.

  ### Liquid `shift`

      iex> template = "{{ value | shift | join: \",\" }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "2,3"}
  """
  def filter_shift(v), do: v |> list() |> Enum.drop(1)

  @doc ~S"""
  Take items starting at an offset.

  ### Liquid `slice`

      iex> template = "{{ value | slice: 1, 2 | join: \",\" }}"
      iex> data = %{"value" => [1, 2, 3, 4]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "2,3"}
  """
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

  @doc ~S"""
  Keep the records that match.

  ### Liquid `where`

      iex> template = "{{ value | where: \"price\", 5 | map: \"name\" | join: \", \" }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Cake"}
  """
  def filter_where(v), do: filter_where(v, :undefined, :undefined)
  def filter_where(v, property), do: filter_where(v, property, :undefined)

  def filter_where(_v, :undefined, _expected), do: []

  def filter_where(v, property, expected),
    do: v |> list() |> Enum.filter(&matches?(&1, property, expected))

  @doc ~S"""
  Drop the records that match.

  ### Liquid `reject`

      iex> template = "{{ value | reject: \"price\", 5 | map: \"name\" | join: \", \" }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea"}
  """
  def filter_reject(v, property), do: filter_reject(v, property, :undefined)

  def filter_reject(v, property, expected),
    do: v |> list() |> Enum.reject(&matches?(&1, property, expected))

  @doc ~S"""
  Report whether a record matches.

  ### Liquid `has`

      iex> template = "{{ value | has: \"price\", 5 }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "true"}
  """
  def filter_has(v, property), do: filter_has(v, property, :undefined)

  def filter_has(v, property, expected),
    do: v |> list() |> Enum.any?(&matches?(&1, property, expected))

  @doc ~S"""
  Return the first matching record.

  ### Liquid `find`

      iex> template = "{% assign found = value | find: \"price\", 5 %}{{ found.name }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Cake"}
  """
  def filter_find(v, property), do: filter_find(v, property, :undefined)

  def filter_find(v, property, expected),
    do: v |> list() |> Enum.find(:undefined, &matches?(&1, property, expected))

  @doc ~S"""
  Return the index of the first match.

  ### Liquid `find_index`

      iex> template = "{{ value | find_index: \"price\", 5 }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "1"}
  """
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

  @doc ~S"""
  Group items by a property.

  ### Liquid `group_by`

      iex> template = "{{ value | group_by: \"price\" | map: \"name\" | join: \", \" }}"
      iex> data = %{"value" => [%{"name" => "Tea", "price" => 2}, %{"name" => "Cake", "price" => 5}]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "2, 5"}
  """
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

  @doc ~S"""
  Keep the first occurrence of each value.

  ### Liquid `uniq`

      iex> template = "{{ value | uniq | join: \",\" }}"
      iex> data = %{"value" => [2, 1, 2]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "2,1"}
  """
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

  @doc ~S"""
  Add text after a string.

  ### Liquid `append`

      iex> template = "{{ value | append: \" time\" }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea time"}
  """
  def filter_append(_v, :undefined), do: fail("append expect 2 arguments")
  def filter_append(v, other), do: str(v) <> str(other)

  @doc ~S"""
  Add text before a string.

  ### Liquid `prepend`

      iex> template = "{{ value | prepend: \"Iced \" }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Iced Tea"}
  """
  def filter_prepend(_v, :undefined), do: fail("prepend expect 2 arguments")
  def filter_prepend(v, other), do: str(other) <> str(v)

  @doc ~S"""
  Remove leading whitespace.

  ### Liquid `lstrip`

      iex> template = "{{ value | lstrip }}"
      iex> data = %{"value" => "  Tea  "}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea  "}
  """
  def filter_lstrip(v), do: String.trim_leading(str(v))

  def filter_lstrip(v, chars),
    do:
      if(chars in [nil, :undefined, ""],
        do: filter_lstrip(v),
        else: trim_chars(str(v), str(chars), :leading)
      )

  @doc ~S"""
  Remove trailing whitespace.

  ### Liquid `rstrip`

      iex> template = "{{ value | rstrip }}"
      iex> data = %{"value" => "  Tea  "}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "  Tea"}
  """
  def filter_rstrip(v), do: String.trim_trailing(str(v))

  def filter_rstrip(v, chars),
    do:
      if(chars in [nil, :undefined, ""],
        do: filter_rstrip(v),
        else: trim_chars(str(v), str(chars), :trailing)
      )

  @doc ~S"""
  Remove surrounding whitespace.

  ### Liquid `strip`

      iex> template = "{{ value | strip }}"
      iex> data = %{"value" => "  Tea  "}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea"}
  """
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

  @doc ~S"""
  Convert text to lowercase.

  ### Liquid `downcase`

      iex> template = "{{ value | downcase }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "tea"}
  """
  def filter_downcase(v), do: String.downcase(str(v))

  @doc ~S"""
  Convert text to uppercase.

  ### Liquid `upcase`

      iex> template = "{{ value | upcase }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "TEA"}
  """
  def filter_upcase(v), do: String.upcase(str(v))

  @doc ~S"""
  Delete all matches.

  ### Liquid `remove`

      iex> template = "{{ value | remove: \"na\" }}"
      iex> data = %{"value" => "banana"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "ba"}
  """
  def filter_remove(v, part), do: String.replace(str(v), str(part), "")

  @doc ~S"""
  Delete the first match.

  ### Liquid `remove_first`

      iex> template = "{{ value | remove_first: \"red \" }}"
      iex> data = %{"value" => "red tea and red cake"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "tea and red cake"}
  """
  def filter_remove_first(v, part), do: String.replace(str(v), str(part), "", global: false)

  @doc ~S"""
  Delete the last match.

  ### Liquid `remove_last`

      iex> template = "{{ value | remove_last: \"red \" }}"
      iex> data = %{"value" => "red tea and red cake"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "red tea and cake"}
  """
  def filter_remove_last(v, part), do: replace_last(str(v), str(part), "")

  @doc ~S"""
  Split text at a delimiter.

  ### Liquid `split`

      iex> template = "{{ value | split: \",\" | join: \"-\" }}"
      iex> data = %{"value" => "a,b"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "a-b"}
  """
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

  @doc ~S"""
  Remove newline characters.

  ### Liquid `strip_newlines`

      iex> template = "{{ value | strip_newlines }}"
      iex> data = %{"value" => "one\ntwo"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "onetwo"}
  """
  def filter_strip_newlines(v), do: String.replace(str(v), ~r/\r?\n/, "")

  @doc ~S"""
  Collapse and trim whitespace.

  ### Liquid `squish`

      iex> template = "{{ value | squish }}"
      iex> data = %{"value" => "  tea   cake  "}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "tea cake"}
  """
  def filter_squish(v), do: str(v) |> String.replace(~r/\s+/u, " ") |> String.trim()

  @doc ~S"""
  Capitalize the start of a string.

  ### Liquid `capitalize`

      iex> template = "{{ value | capitalize }}"
      iex> data = %{"value" => "aDA"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Ada"}
  """
  def filter_capitalize(v) do
    case str(v) do
      "" ->
        ""

      string ->
        {first, rest} = String.split_at(string, 1)
        String.upcase(first) <> String.downcase(rest)
    end
  end

  @doc ~S"""
  Replace occurrences of one string with another.

  ### Liquid `replace`

      iex> template = "{{ value | replace: \"red\", \"green\" }}"
      iex> data = %{"value" => "red tea"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "green tea"}
  """
  def filter_replace(v, pattern, replacement),
    do: String.replace(str(v), str(pattern), str(replacement))

  @doc ~S"""
  Replace the first match.

  ### Liquid `replace_first`

      iex> template = "{{ value | replace_first: \"na\", \"!\" }}"
      iex> data = %{"value" => "banana"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "ba!na"}
  """
  def filter_replace_first(v, pattern, replacement),
    do: String.replace(str(v), str(pattern), str(replacement), global: false)

  @doc ~S"""
  Replace the last match.

  ### Liquid `replace_last`

      iex> template = "{{ value | replace_last: \"na\", \"!\" }}"
      iex> data = %{"value" => "banana"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "bana!"}
  """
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

  @doc ~S"""
  Shorten text to a given length.

  ### Liquid `truncate`

      iex> template = "{{ value | truncate: 9 }}"
      iex> data = %{"value" => "tea cakes and biscuits"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "tea ca..."}
  """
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

  @doc ~S"""
  Shorten text to a word count.

  ### Liquid `truncatewords`

      iex> template = "{{ value | truncatewords: 2 }}"
      iex> data = %{"value" => "one two three"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "one two..."}
  """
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

  @doc ~S"""
  Collapse whitespace runs to a single space.

  ### Liquid `normalize_whitespace`

      iex> template = "{{ value | normalize_whitespace }}"
      iex> data = %{"value" => "tea   and\ncake"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "tea and cake"}
  """
  def filter_normalize_whitespace(v), do: String.replace(str(v), ~r/\s+/u, " ")

  @cjk ~r/[\p{Han}\p{Katakana}\p{Hiragana}\p{Hangul}]/u

  @doc ~S"""
  Count the words in text.

  ### Liquid `number_of_words`

      iex> template = "{{ value | number_of_words }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "2"}
  """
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

  @doc ~S"""
  Make a URL-friendly slug.

  ### Liquid `slugify`

      iex> template = "{{ value | slugify }}"
      iex> data = %{"value" => "Tea & Cake"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "tea-cake"}
  """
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
  @doc ~S"""
  Format a date as an XML Schema timestamp.

  ### Liquid `date_to_xmlschema`

      iex> template = "{{ value | date_to_xmlschema }}"
      iex> data = %{"value" => "2026-12-05T00:00:00Z"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "2026-12-05T00:00:00+00:00"}
  """
  def filter_date_to_xmlschema(v), do: date_with(v, &xmlschema/1)

  @doc ~S"""
  Format a date as RFC 822.

  ### Liquid `date_to_rfc822`

      iex> template = "{{ value | date_to_rfc822 }}"
      iex> data = %{"value" => "2026-12-05T00:00:00Z"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Sat, 05 Dec 2026 00:00:00 +0000"}
  """
  def filter_date_to_rfc822(v),
    do: date_with(v, &Calendar.strftime(&1, "%a, %d %b %Y %H:%M:%S %z"))

  @doc ~S"""
  Format a date with an abbreviated month.

  ### Liquid `date_to_string`

      iex> template = "{{ value | date_to_string }}"
      iex> data = %{"value" => "2026-12-05T00:00:00Z"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "05 Dec 2026"}
  """
  def filter_date_to_string(v), do: filter_date_to_string(v, :undefined, :undefined)
  def filter_date_to_string(v, type), do: filter_date_to_string(v, type, :undefined)
  def filter_date_to_string(v, type, style), do: date_with(v, &jekyll_date(&1, "%b", type, style))

  @doc ~S"""
  Format a date with its full month name.

  ### Liquid `date_to_long_string`

      iex> template = "{{ value | date_to_long_string }}"
      iex> data = %{"value" => "2026-12-05T00:00:00Z"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "05 December 2026"}
  """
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
  @doc ~S"""
  Choose an item at random. A one-item list has a fixed result.

  ### Liquid `sample`

      iex> template = "{{ value | sample }}"
      iex> data = %{"value" => ["Tea"]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea"}
  """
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

  @doc ~S"""
  Join a list as a sentence.

  ### Liquid `array_to_sentence_string`

      iex> template = "{{ value | array_to_sentence_string }}"
      iex> data = %{"value" => ["Tea", "Cake", "Pie"]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake, and Pie"}
  """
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

  @doc ~S"""
  Encode text as Base64.

  ### Liquid `base64_encode`

      iex> template = "{{ value | base64_encode }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "VGVh"}
  """
  def filter_base64_encode(v), do: Base.encode64(str(v))

  @doc ~S"""
  Decode Base64 text.

  ### Liquid `base64_decode`

      iex> template = "{{ value | base64_decode }}"
      iex> data = %{"value" => "VGVh"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "Tea"}
  """
  def filter_base64_decode(v) do
    case Base.decode64(str(v), padding: false) do
      {:ok, decoded} -> decoded
      :error -> fail("invalid base64 provided to base64_decode")
    end
  end

  # Liquid's date: a time, a number of seconds since 1970, or a date string, written with
  # strftime's format. Times are UTC, or at the offset given in minutes; a value that isn't a
  # date is written as it is.
  @doc ~S"""
  Format a date using strftime tokens.

  The optional third argument is an offset in minutes or a time-zone name.
  Named zones use the time-zone database configured in the calling Elixir app.

  ### Liquid `date`

      iex> template = "{{ value | date: \"%Y/%m/%d\" }}"
      iex> data = %{"value" => "2026-12-05"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "2026/12/05"}
  """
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

  @doc ~S"""
  Compute a SHA-256 digest.

  ### Liquid `sha256`

      iex> template = "{{ value | sha256 }}"
      iex> data = %{"value" => "tea"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "a9f74d1ec36ebdeb2da3f6e5868090cd2a2d20b3dcca7b62f60304b1d3d9ef42"}
  """
  def filter_sha256(v), do: :crypto.hash(:sha256, str(v)) |> Base.encode16(case: :lower)

  @doc ~S"""
  Compute a keyed SHA-256 HMAC.

  ### Liquid `hmac_sha256`

      iex> template = "{{ value | hmac_sha256: \"key\" }}"
      iex> data = %{"value" => "tea"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "300fb267ae149d11c584ef6523d9e4b45e587714d4af1b5ec882e82c4c8999df"}
  """
  def filter_hmac_sha256(v, key),
    do: :crypto.mac(:hmac, :sha256, str(key), str(v)) |> Base.encode16(case: :lower)

  @doc ~S"""
  Supply a fallback for a missing value.

  ### Liquid `default`

      iex> template = "{{ value | default: \"friend\" }}"
      iex> data = %{"value" => ""}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "friend"}
  """
  def filter_default(v, fallback), do: filter_default(v, fallback, :undefined)

  def filter_default(v, fallback, _allow_false) when is_binary(v) or is_list(v),
    do: if(v in ["", []], do: fallback, else: v)

  def filter_default(false, fallback, allow_false),
    do: if(truthy?(allow_false), do: false, else: fallback)

  def filter_default(v, fallback, _allow_false), do: if(truthy?(v), do: v, else: fallback)

  @doc ~S"""
  Return the input as supplied. This example renders as plain text.

  ### Liquid `raw`

      iex> template = "{{ value | raw }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "<b>Tea</b>"}
  """
  def filter_raw(v), do: v

  @doc ~S"""
  Serialize a value as JSON.

  ### Liquid `json`

      iex> template = "{{ value | json }}"
      iex> data = %{"value" => [1, "Tea"]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "[1,\"Tea\"]"}
  """
  def filter_json(v), do: json(v, 0)
  def filter_json(v, space), do: json(v, space)

  @doc ~S"""
  Serialize a value as JSON.

  ### Liquid `jsonify`

      iex> template = "{{ value | jsonify }}"
      iex> data = %{"value" => %{"name" => "Tea"}}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "{\"name\":\"Tea\"}"}
  """
  def filter_jsonify(v), do: json(v, 0)
  def filter_jsonify(v, space), do: json(v, space)

  @doc ~S"""
  Display a JSON representation of a value.

  ### Liquid `inspect`

      iex> template = "{{ value | inspect }}"
      iex> data = %{"value" => [1, "Tea"]}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "[1,\"Tea\"]"}
  """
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

  @doc ~S"""
  Convert a value to an integer.

  ### Liquid `to_integer`

      iex> template = "{{ value | to_integer }}"
      iex> data = %{"value" => "12"}
      iex> Braces.Liquid.render_to_string(template, data, escape: false)
      {:ok, "12"}
  """
  def filter_to_integer(v), do: js_number(v) |> then(&if(&1 == :nan, do: nil, else: &1))

  @doc false
  def __braces_helpers__,
    do: %{
      "liquid_escape" => :liquid_escape,
      "liquid_escape_once" => :liquid_escape_once,
      "liquid_range" => :liquid_range,
      "liquid_limit" => :liquid_limit,
      "liquid_offset" => :liquid_offset
    }

  @doc "Liquid's explicit `escape` filter for converted templates."
  def liquid_escape(value, _options), do: filter_escape(value)

  @doc "Liquid's explicit `escape_once` filter for converted templates."
  def liquid_escape_once(value, _options), do: filter_escape_once(value)

  @doc "Liquid's range, `(1..5)`: the integers from one to the other, both included."
  def liquid_range(from, to, _options),
    do: Enum.to_list(liquid_integer(from)..liquid_integer(to)//1)

  @doc "A Liquid loop's `offset:`: the list after its first `count` items."
  def liquid_offset(list, count, _options),
    do: list |> liquid_list() |> Enum.drop(Kernel.max(liquid_integer(count), 0))

  @doc "A Liquid loop's `limit:`: the list's first `count` items."
  def liquid_limit(list, count, _options),
    do: list |> liquid_list() |> Enum.take(Kernel.max(liquid_integer(count), 0))

  # A negative offset takes away from the limit, since the loop ends at offset + limit.
  def liquid_limit(list, count, offset, options),
    do: liquid_limit(list, liquid_integer(count) + Kernel.min(liquid_integer(offset), 0), options)

  defp liquid_list(list) when is_list(list), do: list
  defp liquid_list(map) when is_map(map) and not is_struct(map), do: Enum.to_list(map)
  defp liquid_list(nil), do: []
  defp liquid_list(value), do: [value]

  defp liquid_integer(value) when is_integer(value), do: value
  defp liquid_integer(value) when is_float(value), do: trunc(value)

  defp liquid_integer(value) when is_binary(value) do
    case Integer.parse(String.trim(value)) do
      {integer, _rest} -> integer
      :error -> 0
    end
  end

  defp liquid_integer(_value), do: 0
end
