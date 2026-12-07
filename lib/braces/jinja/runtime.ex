defmodule Braces.Jinja.Runtime do
  @moduledoc false
  # How the values of the Jinja family behave, for Braces.IR.Renderer: true and false by the
  # template's truth, written and escaped as each dialect's engine writes them, and looked up as
  # Braces renders Handlebars, as the filters of Braces.Handlebars.ConversionHelpers, given as helpers, take them.
  # `nil` is written as nothing, as a missing value is: Jinja's `None` is Elixir's `nil` too.
  #
  # Each dialect has its own module, Braces.Jinja.Runtime.Jinja and the others (see `for/1`),
  # which Braces.IR.Renderer calls.

  alias Braces.Handlebars.Renderer
  alias Braces.SafeString

  defmacro __using__(dialect: dialect) do
    quote do
      @moduledoc false
      def truthy?(value, truth), do: Braces.IR.truthy?(value, truth)
      def text(value), do: Braces.Jinja.Runtime.text(value, unquote(dialect))
      def escape(text), do: Braces.Jinja.Runtime.escape(text, unquote(dialect))
      defdelegate lookup(value, key), to: Braces.Jinja.Runtime
      def items(value, bind), do: Braces.Jinja.Runtime.items(value, bind, unquote(dialect))
      defdelegate call(name, args, kwargs), to: Braces.Jinja.Runtime

      def filter(name, args, kwargs),
        do: Braces.Jinja.Runtime.filter(name, args, kwargs, unquote(dialect))
    end
  end

  # An item's key, path, "a.b", or index, as Jinja's attribute= reads it.
  defp attribute(item, attribute) when is_integer(attribute), do: lookup(item, attribute)

  defp attribute(item, attribute),
    do: attribute |> to_string() |> String.split(".") |> Enum.reduce(item, &lookup(&2, &1))

  @doc "The runtime of a dialect."
  def for(dialect), do: Module.concat(__MODULE__, dialect |> Atom.to_string() |> Macro.camelize())

  ## Values

  @doc "A value as the dialect writes it: Python's str() for Jinja and Django, PHP's for Twig."
  def text(nil, _dialect), do: ""
  def text(:undefined, _dialect), do: ""
  def text(%SafeString{} = safe, _dialect), do: to_string(safe)
  def text({:safe, iodata}, _dialect), do: IO.iodata_to_binary(iodata)
  def text(text, _dialect) when is_binary(text), do: text
  def text(value, dialect) when dialect in [:jinja, :django], do: python(value)
  def text(tuple, dialect) when is_tuple(tuple), do: text(Tuple.to_list(tuple), dialect)
  def text(value, :twig), do: php(value)
  def text(value, _dialect), do: value |> Renderer.append() |> IO.iodata_to_binary()

  # Python's str(): a string as it is, and anything else as repr() writes it.
  defp python(nil), do: "None"
  defp python(true), do: "True"
  defp python(false), do: "False"
  defp python(:undefined), do: ""
  defp python(text) when is_binary(text), do: text
  defp python(integer) when is_integer(integer), do: Integer.to_string(integer)
  defp python(float) when is_float(float), do: python_float(float)
  defp python(list) when is_list(list), do: "[" <> Enum.map_join(list, ", ", &repr/1) <> "]"
  defp python({item}), do: "(" <> repr(item) <> ",)"

  defp python(tuple) when is_tuple(tuple),
    do: "(" <> Enum.map_join(Tuple.to_list(tuple), ", ", &repr/1) <> ")"

  defp python(%SafeString{} = safe), do: to_string(safe)
  defp python(%Date{} = date), do: Date.to_string(date)
  defp python(%NaiveDateTime{} = date), do: NaiveDateTime.to_string(date)
  defp python(%DateTime{} = date), do: date |> DateTime.to_iso8601() |> String.replace("T", " ")

  defp python(%_{} = struct) do
    if String.Chars.impl_for(struct),
      do: to_string(struct),
      else: struct |> Map.from_struct() |> python()
  end

  defp python(map) when is_map(map),
    do: "{" <> Enum.map_join(map, ", ", fn {k, v} -> repr(k) <> ": " <> repr(v) end) <> "}"

  defp python(atom) when is_atom(atom), do: Atom.to_string(atom)
  defp python(value), do: value |> Renderer.append() |> IO.iodata_to_binary()

  # Python's repr(): strings in quotes.
  defp repr(text) when is_binary(text) do
    quote =
      if String.contains?(text, "'") and not String.contains?(text, "\""), do: "\"", else: "'"

    escaped =
      text
      |> String.replace("\\", "\\\\")
      |> String.replace(quote, "\\" <> quote)
      |> String.replace("\n", "\\n")
      |> String.replace("\r", "\\r")
      |> String.replace("\t", "\\t")

    quote <> escaped <> quote
  end

  defp repr(%SafeString{} = safe), do: "Markup(" <> repr(to_string(safe)) <> ")"

  defp repr(atom) when is_atom(atom) and atom not in [nil, true, false, :undefined],
    do: repr(Atom.to_string(atom))

  defp repr(:undefined), do: "Undefined"
  defp repr(value), do: python(value)

  @doc false
  def pretty(value), do: pretty(value, 0, 0)

  defp pretty([_ | _] = list, indent, allowance) do
    compact = repr(list)

    if String.length(compact) + indent + allowance <= 80 do
      compact
    else
      inner = indent + 1
      separator = ",\n" <> String.duplicate(" ", inner)
      "[" <> Enum.map_join(list, separator, &pretty(&1, inner, 1)) <> "]"
    end
  end

  defp pretty(value, _indent, _allowance), do: repr(value)

  # Python's repr of a float: the shortest digits that read back as it, with an exponent when
  # its point is more than 16 places after the first digit or 4 before it.
  defp python_float(float) when float == 0,
    do: if(sign_bit?(float), do: "-0.0", else: "0.0")

  defp python_float(float) do
    {sign, digits, point} = digits(float)
    count = String.length(digits)

    body =
      cond do
        point > 16 or point < -3 ->
          mantissa =
            case digits do
              <<first::binary-size(1)>> -> first
              <<first::binary-size(1), rest::binary>> -> first <> "." <> rest
            end

          exponent = point - 1
          sign_e = if exponent < 0, do: "-", else: "+"

          mantissa <>
            "e" <> sign_e <> String.pad_leading(Integer.to_string(abs(exponent)), 2, "0")

        point <= 0 ->
          "0." <> String.duplicate("0", -point) <> digits

        point >= count ->
          digits <> String.duplicate("0", point - count) <> ".0"

        true ->
          String.slice(digits, 0, point) <> "." <> String.slice(digits, point..-1//1)
      end

    sign <> body
  end

  defp sign_bit?(float), do: Bitwise.band(:binary.first(<<float::float>>), 128) != 0

  # The shortest digits of a float, without leading or trailing zeros, and how many of them
  # come before its point: 0.0123 is {"", "123", -1}.
  defp digits(float) do
    sign = if float < 0, do: "-", else: ""

    [mantissa | exponent] =
      float |> abs() |> :erlang.float_to_binary([:short]) |> String.split("e")

    exponent = if exponent == [], do: 0, else: String.to_integer(hd(exponent))

    {whole, fraction} =
      case String.split(mantissa, ".") do
        [whole, fraction] -> {whole, fraction}
        [whole] -> {whole, ""}
      end

    all = whole <> fraction
    leading = String.length(all) - String.length(String.trim_leading(all, "0"))
    digits = all |> String.trim_leading("0") |> String.trim_trailing("0")
    {sign, digits, String.length(whole) - leading + exponent}
  end

  # PHP's string of a value, as Twig writes it.
  defp php(true), do: "1"
  defp php(false), do: ""

  defp php(float) when is_float(float) and float == trunc(float) and abs(float) < 1.0e15,
    do: Integer.to_string(trunc(float))

  defp php(list) when is_list(list), do: "Array"
  defp php(map) when is_map(map) and not is_struct(map), do: "Array"
  defp php(value), do: value |> Renderer.append() |> IO.iodata_to_binary()

  @doc "HTML-escaped text, as the dialect's engine escapes it."
  def escape(text, dialect) when is_binary(text) do
    escapes = escapes(dialect)
    String.replace(text, Map.keys(escapes), &escapes[&1])
  end

  def escape(value, dialect), do: escape(text(value, dialect), dialect)

  @markupsafe %{"&" => "&amp;", "<" => "&lt;", ">" => "&gt;", "\"" => "&#34;", "'" => "&#39;"}
  @django %{"&" => "&amp;", "<" => "&lt;", ">" => "&gt;", "\"" => "&quot;", "'" => "&#x27;"}
  @twig %{"&" => "&amp;", "<" => "&lt;", ">" => "&gt;", "\"" => "&quot;", "'" => "&#039;"}
  @nunjucks %{"&" => "&amp;", "<" => "&lt;", ">" => "&gt;", "\"" => "&quot;", "'" => "&#39;"}
  @tera %{
    "&" => "&amp;",
    "<" => "&lt;",
    ">" => "&gt;",
    "\"" => "&quot;",
    "'" => "&#x27;",
    "/" => "&#x2F;"
  }

  defp escapes(dialect) when dialect in [:jinja, :hubl], do: @markupsafe
  defp escapes(:django), do: @django
  defp escapes(:twig), do: @twig
  defp escapes(:nunjucks), do: @nunjucks
  defp escapes(:tera), do: @tera

  @doc "A key of a value, or nil: a pair of Jinja's groupby is `grouper` and `list`."
  def lookup({grouper, _list}, "grouper"), do: grouper
  def lookup({_grouper, list}, "list"), do: list

  def lookup(list, index) when is_list(list) and is_integer(index) and index < 0,
    do: Enum.at(list, index)

  def lookup(text, index) when is_binary(text) and is_integer(index) and index < 0,
    do: String.at(text, index)

  def lookup(tuple, key) when is_tuple(tuple),
    do: Renderer.__property__(Tuple.to_list(tuple), key)

  def lookup(value, key), do: Renderer.__property__(value, key)

  def fetch({grouper, _list}, "grouper"), do: {:ok, grouper}
  def fetch({_grouper, list}, "list"), do: {:ok, list}

  def fetch(%Braces.Jinja.MutableList{} = list, key),
    do: list |> Braces.Jinja.MutableList.items() |> fetch(key)

  def fetch(list, index) when is_list(list) and is_integer(index) and index < 0,
    do: Enum.fetch(list, index)

  def fetch(text, index) when is_binary(text) and is_integer(index) and index < 0 do
    case String.at(text, index) do
      nil -> :error
      char -> {:ok, char}
    end
  end

  def fetch(tuple, key) when is_tuple(tuple),
    do: Renderer.__fetch_property__(Tuple.to_list(tuple), key)

  def fetch(value, key), do: Renderer.__fetch_property__(value, key)

  @doc "The items of a loop: a map's values, or its keys and values for a loop that names both."
  def items(value, bind \\ nil, dialect \\ nil)

  # A string's characters, in Python.
  def items(text, _bind, dialect) when is_binary(text) and dialect in [:jinja, :django, :hubl],
    do: String.graphemes(text)

  def items(value, bind, _dialect), do: values(value, bind)

  defp values(list, _bind) when is_list(list), do: list
  defp values(%Braces.Jinja.MutableList{} = list, _bind), do: Braces.Jinja.MutableList.items(list)
  defp values(tuple, _bind) when is_tuple(tuple), do: Tuple.to_list(tuple)
  defp values(%SafeString{}, _bind), do: []
  defp values(%_{} = struct, bind), do: struct |> Map.from_struct() |> values(bind)
  defp values(map, {:pair, _key, _value}) when is_map(map), do: Renderer.__entries__(map)

  defp values(map, _bind) when is_map(map),
    do: map |> Renderer.__entries__() |> Enum.map(&elem(&1, 1))

  defp values(_value, _bind), do: []

  @doc """
  Dialect-specific behavior for shared filters and operators. For example, `join` and
  `~` use the dialect's text formatting. Return `:default` to use the helper implementation.
  """
  # Python's str.join, of the items or their `attribute`, with None written as None.
  def filter("join", [list | separator], kwargs, dialect) when is_list(list) do
    separator = Enum.map_join(separator, &text(&1, dialect))
    attribute = kwargs |> Map.new() |> Map.get("attribute")

    joined =
      Enum.map_join(list, separator, fn item ->
        item = if attribute == nil, do: item, else: attribute(item, attribute)

        if item == nil and dialect in [:jinja, :django, :hubl],
          do: "None",
          else: text(item, dialect)
      end)

    {:ok, joined}
  end

  # + joins strings and lists in Python, and strings in JavaScript.
  def filter(name, [a, b], _kwargs, :jinja)
      when name in ["add", "subtract", "multiply", "divide", "floordiv", "modulo", "power"] and
             (a == :undefined or b == :undefined),
      do: {:error, "Undefined value in arithmetic"}

  def filter("add", [a, b], _kwargs, dialect)
      when dialect in [:jinja, :django, :hubl] and is_binary(a) and is_binary(b),
      do: {:ok, a <> b}

  def filter("add", [a, b], _kwargs, dialect)
      when dialect in [:jinja, :django, :hubl] and is_list(a) and is_list(b),
      do: {:ok, a ++ b}

  def filter("add", [a, b], _kwargs, :nunjucks) when is_binary(a) or is_binary(b),
    do: {:ok, text(a, :nunjucks) <> text(b, :nunjucks)}

  def filter("concat", [a, b], _kwargs, dialect),
    do: {:ok, text(a, dialect) <> text(b, dialect)}

  def filter("divide", [a, b], _kwargs, _dialect) when is_number(a) and b == 0,
    do: {:error, "division by zero"}

  def filter("divide", [a, b], _kwargs, dialect) when is_number(a) and is_number(b) do
    quotient = a / b

    cond do
      dialect in [:jinja, :django, :hubl] -> {:ok, quotient}
      quotient == trunc(quotient) -> {:ok, trunc(quotient)}
      true -> {:ok, quotient}
    end
  end

  def filter("string", [value], _kwargs, dialect), do: {:ok, text(value, dialect)}

  # Jinja's truncate: the text when it's at most `length` and `leeway` long, otherwise cut to
  # `length` with `end`, at a word unless `killwords`.
  def filter("truncate", [value | args], kwargs, :jinja) do
    kwargs = Map.new(kwargs)

    [length, killwords, ending, leeway] =
      ["length", "killwords", "end", "leeway"]
      |> Enum.zip([255, false, "...", 5])
      |> Enum.with_index()
      |> Enum.map(fn {{key, default}, index} ->
        Enum.at(args, index, Map.get(kwargs, key, default))
      end)

    text = text(value, :jinja)

    cond do
      String.length(text) <= length + leeway ->
        {:ok, text}

      killwords not in [false, nil] ->
        {:ok, String.slice(text, 0, max(length - String.length(ending), 0)) <> ending}

      true ->
        cut = String.slice(text, 0, max(length - String.length(ending), 0))

        cut =
          case String.split(cut, " ") do
            [only] -> only
            words -> words |> Enum.drop(-1) |> Enum.join(" ")
          end

        {:ok, cut <> ending}
    end
  end

  # Jinja's round: Python's round, to `precision` digits, halves to even, for the "common"
  # method, and math.ceil or math.floor of the value scaled by 10 ** precision for the others.
  def filter("round", [value | args], kwargs, :jinja) when is_number(value) do
    kwargs = Map.new(kwargs)
    precision = Enum.at(args, 0, Map.get(kwargs, "precision", 0))
    method = Enum.at(args, 1, Map.get(kwargs, "method", "common"))

    cond do
      not is_integer(precision) ->
        {:error, "round's precision must be an integer"}

      method == "common" ->
        {:ok, python_round(value, precision)}

      method in ["ceil", "floor"] ->
        scale = :math.pow(10, precision)
        scaled = value * scale
        rounded = if method == "ceil", do: Float.ceil(scaled / 1), else: Float.floor(scaled / 1)
        {:ok, rounded / scale}

      true ->
        {:error, "method must be common, ceil or floor"}
    end
  end

  # MarkupSafe's striptags: without comments and tags, its spaces collapsed, unescaped.
  def filter("striptags", [value], _kwargs, :jinja) do
    text =
      value
      |> text(:jinja)
      |> String.replace(~r/<!--.*?-->/s, "")
      |> String.replace(~r/<.*?>/s, "")
      |> String.split()
      |> Enum.join(" ")
      |> String.replace(["&lt;", "&gt;", "&quot;", "&#34;", "&#39;", "&amp;"], fn
        "&lt;" -> "<"
        "&gt;" -> ">"
        "&amp;" -> "&"
        "&#39;" -> "'"
        _quote -> "\""
      end)

    {:ok, text}
  end

  def filter("safe", [value], _kwargs, dialect) do
    case SafeString.iodata(value) do
      {:ok, iodata} -> {:ok, Braces.HTML.safe(iodata)}
      :error -> {:ok, Braces.HTML.safe(text(value, dialect))}
    end
  end

  def filter(name, [value], _kwargs, dialect) when name in ["escape", "e", "escape_html"] do
    case SafeString.iodata(value) do
      {:ok, iodata} -> {:ok, Braces.HTML.safe(iodata)}
      :error -> filter("force_escape", [value], %{}, dialect)
    end
  end

  def filter("force_escape", [value], _kwargs, dialect),
    do: {:ok, Braces.HTML.safe(escape(value, dialect))}

  # Python's tuples, which Braces.Handlebars.ConversionHelpers takes as lists.
  def filter(name, args, kwargs, dialect) do
    if Enum.any?(args, &is_tuple/1) do
      args = Enum.map(args, &if(is_tuple(&1), do: Tuple.to_list(&1), else: &1))

      case filter(name, args, kwargs, dialect) do
        :default -> {:default, args}
        result -> result
      end
    else
      :default
    end
  end

  # Python's round(x, n): x * 10 ** n rounded to an integer, halves to even, computed exactly
  # from the float's binary value, then scaled back. An integer stays one.
  defp python_round(integer, precision) when is_integer(integer) and precision >= 0, do: integer

  defp python_round(integer, precision) when is_integer(integer) do
    unit = Integer.pow(10, -precision)
    round_half_even(integer, unit) * unit
  end

  defp python_round(float, precision) do
    {numerator, denominator} = exact(float)

    {numerator, denominator} =
      if precision >= 0,
        do: {numerator * Integer.pow(10, precision), denominator},
        else: {numerator, denominator * Integer.pow(10, -precision)}

    rounded = round_half_even(numerator, denominator)

    if precision >= 0,
      do: rounded / Integer.pow(10, precision),
      else: rounded * Integer.pow(10, -precision) / 1
  end

  # A float as an exact fraction.
  defp exact(float) do
    <<sign::1, exponent::11, fraction::52>> = <<float::float>>

    {mantissa, power} =
      if exponent == 0,
        do: {fraction, -1074},
        else: {fraction + Bitwise.bsl(1, 52), exponent - 1075}

    mantissa = if sign == 1, do: -mantissa, else: mantissa

    if power >= 0,
      do: {mantissa * Integer.pow(2, power), 1},
      else: {mantissa, Integer.pow(2, -power)}
  end

  # numerator / denominator rounded to an integer, halves to even.
  defp round_half_even(numerator, denominator) do
    quotient = Integer.floor_div(numerator, denominator)
    remainder = numerator - quotient * denominator

    cond do
      remainder * 2 < denominator -> quotient
      remainder * 2 > denominator -> quotient + 1
      rem(quotient, 2) == 0 -> quotient
      true -> quotient + 1
    end
  end

  @doc "Runtime functions, including Python's half-open range and inclusive ranges."
  def call(name, args, kwargs \\ %{})

  def call("tuple", items, _kwargs), do: {:ok, List.to_tuple(items)}
  def call("undefined_test", [name], _kwargs), do: {:error, "No test named #{inspect(name)}"}

  def call("range", args, _kwargs) do
    with {:ok, numbers} <- integers(args) do
      case numbers do
        [stop] -> range(0, stop, 1)
        [start, stop] -> range(start, stop, 1)
        [start, stop, step] -> range(start, stop, step)
      end
    end
  end

  def call("liquid_range", [from, to], _kwargs) do
    with {:ok, [from, to]} <- integers([from, to]),
         do: {:ok, if(from <= to, do: Enum.to_list(from..to), else: [])}
  end

  # Python's slice of a list or a string: start, stop and step, each nil when left out.
  def call("python_slice", [value, start, stop, step], _kwargs) do
    {items, join} =
      case value do
        text when is_binary(text) -> {String.graphemes(text), &Enum.join/1}
        tuple when is_tuple(tuple) -> {Tuple.to_list(tuple), & &1}
        list when is_list(list) -> {list, & &1}
        _other -> {[], & &1}
      end

    with {:ok, [start, stop, step]} <- slice_bounds([start, stop, step]) do
      step = step || 1
      count = length(items)

      if step == 0 do
        {:error, "slice step cannot be zero"}
      else
        indexes = slice_indexes(count, start, stop, step)
        {:ok, join.(Enum.map(indexes, &Enum.at(items, &1)))}
      end
    end
  end

  def call(name, _args, _kwargs), do: {:error, "#{name} isn't a filter or function"}

  defp slice_bounds(values) do
    if Enum.all?(values, &(is_nil(&1) or is_integer(&1))),
      do: {:ok, values},
      else: {:error, "slice indices must be integers or None"}
  end

  # The indexes Python's slice takes, as slice.indices does.
  defp slice_indexes(count, start, stop, step) when step > 0 do
    from = clamp(start, count, 0, 0, count)
    to = clamp(stop, count, count, 0, count)
    if from < to, do: Enum.to_list(from..(to - 1)//step), else: []
  end

  defp slice_indexes(count, start, stop, step) do
    from = clamp(start, count, count - 1, -1, count - 1)
    to = clamp(stop, count, -1, -1, count - 1)
    if from > to, do: Enum.to_list(from..(to + 1)//step), else: []
  end

  defp clamp(nil, _count, default, _low, _high), do: default

  defp clamp(index, count, _default, low, high) when index < 0,
    do: max(index + count, low) |> min(high)

  defp clamp(index, _count, _default, low, high), do: index |> max(low) |> min(high)

  defp range(_start, _stop, 0), do: {:error, "range's step can't be 0"}
  defp range(start, stop, step) when step > 0 and start >= stop, do: {:ok, []}
  defp range(start, stop, step) when step < 0 and start <= stop, do: {:ok, []}
  defp range(start, stop, step), do: {:ok, Enum.to_list(start..(stop - sign(step))//step)}

  defp sign(step) when step > 0, do: 1
  defp sign(_step), do: -1

  defp integers(values) do
    Enum.reduce_while(values, {:ok, []}, fn
      value, {:ok, acc} when is_integer(value) ->
        {:cont, {:ok, acc ++ [value]}}

      value, {:ok, acc} when is_float(value) and value == trunc(value) ->
        {:cont, {:ok, acc ++ [trunc(value)]}}

      value, _acc ->
        {:halt, {:error, "#{inspect(value)} isn't an integer"}}
    end)
  end
end

defmodule Braces.Jinja.Runtime.Jinja do
  use Braces.Jinja.Runtime, dialect: :jinja
end

defmodule Braces.Jinja.Runtime.Django do
  use Braces.Jinja.Runtime, dialect: :django
end

defmodule Braces.Jinja.Runtime.Nunjucks do
  use Braces.Jinja.Runtime, dialect: :nunjucks
end

defmodule Braces.Jinja.Runtime.Twig do
  use Braces.Jinja.Runtime, dialect: :twig
end

defmodule Braces.Jinja.Runtime.Tera do
  use Braces.Jinja.Runtime, dialect: :tera
end

defmodule Braces.Jinja.Runtime.Hubl do
  use Braces.Jinja.Runtime, dialect: :hubl
end
