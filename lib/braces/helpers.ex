defmodule Braces.Helpers do
  @moduledoc """
  Filter operations shared by Braces template languages and converted Handlebars templates.
  """

  use Braces.Handlebars.Helpers

  import Kernel, except: [length: 1]

  # Comparisons

  def eq(a, b, _options), do: __compare__(a, b) == :eq

  @doc "An empty list, for a template with no literal for one."
  def empty_list(_options), do: []

  @doc "An empty map, for a template with no literal for one."
  def empty_map(_options), do: %{}
  def ne(a, b, _options), do: __compare__(a, b) != :eq
  def gt(a, b, _options), do: __compare__(a, b) == :gt
  def gte(a, b, _options), do: __compare__(a, b) in [:gt, :eq]
  def lt(a, b, _options), do: __compare__(a, b) == :lt
  def lte(a, b, _options), do: __compare__(a, b) in [:lt, :eq]

  def unquote(:and)(a, b, _options), do: if(__truthy__(a), do: b, else: a)
  def unquote(:and)(a, b, c, _options), do: Enum.find([a, b], c, &(not __truthy__(&1)))
  def unquote(:or)(a, b, _options), do: if(__truthy__(a), do: a, else: b)
  def unquote(:or)(a, b, c, _options), do: Enum.find([a, b], c, &__truthy__/1)
  def unquote(:not)(value, _options), do: not __truthy__(value)

  def unquote(:in)(item, container, _options) when is_list(container),
    do: Enum.any?(container, &(__compare__(item, &1) == :eq))

  def unquote(:in)(item, container, _options) when is_map(container) and not is_struct(container),
    do: Map.has_key?(container, to_string(item))

  def unquote(:in)(item, container, _options) when is_binary(container),
    do: String.contains?(container, __text__(item))

  def unquote(:in)(_item, _container, _options), do: false

  # Defaults

  @doc ~S"""
  Supply a fallback for a missing value.

  ### Django `default`

      iex> template = "{{ value | default: \"friend\" }}"
      iex> data = %{"value" => ""}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "friend"}

  ### Django `default_if_none`

      iex> template = "{{ value | default_if_none: \"friend\" }}"
      iex> data = %{"value" => nil}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "friend"}

  ### HubL `d`

      iex> template = "{{ value | d(\"friend\") }}"
      iex> data = %{}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "friend"}

  ### HubL `default`

      iex> template = "{{ value | default(\"friend\") }}"
      iex> data = %{}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "friend"}

  ### Jinja `d`

      iex> template = "{{ value | d(\"friend\") }}"
      iex> data = %{}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "friend"}

  ### Jinja `default`

      iex> template = "{{ value | default(\"friend\") }}"
      iex> data = %{}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "friend"}

  ### Nunjucks `d`

      iex> template = "{{ value | d(\"friend\") }}"
      iex> data = %{}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "friend"}

  ### Nunjucks `default`

      iex> template = "{{ value | default(\"friend\") }}"
      iex> data = %{}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "friend"}

  ### Tera `default`

      iex> template = "{{ value | default(value=\"friend\") }}"
      iex> data = %{}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "friend"}

  ### Twig `default`

      iex> template = "{{ value | default(\"friend\") }}"
      iex> data = %{"value" => ""}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "friend"}
  """
  def default(value, fallback, options) do
    missing? =
      cond do
        options.hash["undefined"] -> value in [nil, :undefined]
        options.hash["empty"] -> value in [nil, :undefined, false, "", [], %{}]
        truth = options.hash["truth"] -> not truthy(value, truth, options)
        true -> not __truthy__(value)
      end

    if missing?, do: fallback, else: value
  end

  # Text

  @doc ~S"""
  Convert text to uppercase.

  ### Django `upper`

      iex> template = "{{ value | upper }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "TEA"}

  ### HubL `upper`

      iex> template = "{{ value | upper }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "TEA"}

  ### Jinja `upper`

      iex> template = "{{ value | upper }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "TEA"}

  ### Nunjucks `upper`

      iex> template = "{{ value | upper }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "TEA"}

  ### Tera `upper`

      iex> template = "{{ value | upper }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "TEA"}

  ### Twig `upper`

      iex> template = "{{ value | upper }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "TEA"}
  """
  def upper(value, _options), do: value |> __text__() |> String.upcase()
  def upcase(value, options), do: upper(value, options)

  @doc ~S"""
  Convert text to lowercase.

  ### Django `lower`

      iex> template = "{{ value | lower }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "tea"}

  ### HubL `lower`

      iex> template = "{{ value | lower }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "tea"}

  ### Jinja `lower`

      iex> template = "{{ value | lower }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "tea"}

  ### Nunjucks `lower`

      iex> template = "{{ value | lower }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "tea"}

  ### Tera `lower`

      iex> template = "{{ value | lower }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "tea"}

  ### Twig `lower`

      iex> template = "{{ value | lower }}"
      iex> data = %{"value" => "Tea"}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "tea"}
  """
  def lower(value, _options), do: value |> __text__() |> String.downcase()
  def downcase(value, options), do: lower(value, options)

  @doc ~S"""
  Capitalize each word.

  ### Django `title`

      iex> template = "{{ value | title }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "Two Cups"}

  ### HubL `title`

      iex> template = "{{ value | title }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "Two Cups"}

  ### Jinja `title`

      iex> template = "{{ value | title }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "Two Cups"}

  ### Nunjucks `title`

      iex> template = "{{ value | title }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "Two Cups"}

  ### Tera `title`

      iex> template = "{{ value | title }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "Two Cups"}

  ### Twig `title`

      iex> template = "{{ value | title }}"
      iex> data = %{"value" => "two cups"}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "Two Cups"}
  """
  def title(value, _options) do
    # Jinja's: a word begins after spaces, `-` and opening brackets, so "it's" is "It's".
    ~r/([-\s\(\{\[\<]+)/u
    |> Regex.split(__text__(value), include_captures: true)
    |> Enum.map_join(fn part ->
      {first, rest} = String.split_at(part, 1)
      String.upcase(first) <> String.downcase(rest)
    end)
  end

  @doc ~S"""
  Capitalize the start of a string.

  ### HubL `capitalize`

      iex> template = "{{ value | capitalize }}"
      iex> data = %{"value" => "aDA"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "ADA"}

  ### Jinja `capitalize`

      iex> template = "{{ value | capitalize }}"
      iex> data = %{"value" => "aDA"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "ADA"}

  ### Nunjucks `capitalize`

      iex> template = "{{ value | capitalize }}"
      iex> data = %{"value" => "aDA"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "ADA"}

  ### Tera `capitalize`

      iex> template = "{{ value | capitalize }}"
      iex> data = %{"value" => "aDA"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "ADA"}

  ### Twig `capitalize`

      iex> template = "{{ value | capitalize }}"
      iex> data = %{"value" => "aDA"}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "ADA"}
  """
  def capitalize(value, _options) do
    {first, rest} = value |> __text__() |> String.split_at(1)
    String.upcase(first) <> rest
  end

  @doc ~S"""
  Capitalize the start of a string.

  ### Django `capfirst`

      iex> template = "{{ value | capfirst }}"
      iex> data = %{"value" => "aDA"}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "ADA"}
  """
  def capfirst(value, options), do: capitalize(value, options)

  @doc ~S"""
  Remove surrounding whitespace.

  ### HubL `trim`

      iex> template = "{{ value | trim }}"
      iex> data = %{"value" => "  Tea  "}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Jinja `trim`

      iex> template = "{{ value | trim }}"
      iex> data = %{"value" => "  Tea  "}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Nunjucks `trim`

      iex> template = "{{ value | trim }}"
      iex> data = %{"value" => "  Tea  "}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Tera `trim`

      iex> template = "{{ value | trim }}"
      iex> data = %{"value" => "  Tea  "}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Twig `trim`

      iex> template = "{{ value | trim }}"
      iex> data = %{"value" => "  Tea  "}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "Tea"}
  """
  def trim(value, _options), do: value |> __text__() |> String.trim()

  @doc "The text without spaces, or the characters of `chars`, at its ends."
  def trim(value, chars, _options) when chars in [nil, :undefined],
    do: value |> __text__() |> String.trim()

  def trim(value, chars, _options) do
    set = chars |> __text__() |> String.graphemes() |> Enum.map_join(&Regex.escape/1)

    if set == "",
      do: __text__(value),
      else: Regex.replace(~r/\A[#{set}]+|[#{set}]+\z/u, __text__(value), "")
  end

  @doc ~S"""
  The first `length` characters, then `ending` when there were more, as Tera's `truncate`.

  ### Tera `truncate`

      iex> template = "{{ value | truncate(length=9) }}"
      iex> data = %{"value" => "tea cakes and biscuits"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "tea cakes…"}
  """
  def truncate_after(value, length, options), do: truncate_after(value, length, "…", options)

  def truncate_after(value, length, ending, _options) do
    text = __text__(value)
    length = __number__(length)

    if is_integer(length) and String.length(text) > length,
      do: String.slice(text, 0, length) <> __text__(ending),
      else: text
  end

  @doc ~S"""
  Shorten text to a given length.

  ### Django `truncate`

      iex> template = "{{ value | truncate: 9 }}"
      iex> data = %{"value" => "tea cakes and biscuits"}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "tea ca..."}

  ### HubL `truncate`

      iex> template = "{{ value | truncate(9) }}"
      iex> data = %{"value" => "tea cakes and biscuits"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "tea ca..."}

  ### Jinja `truncate`

      iex> template = "{{ value | truncate(9) }}"
      iex> data = %{"value" => "tea cakes and biscuits"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "tea..."}

  ### Nunjucks `truncate`

      iex> template = "{{ value | truncate(9) }}"
      iex> data = %{"value" => "tea cakes and biscuits"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "tea ca..."}
  """
  def truncate(value, options), do: truncate(value, 50, options)

  def truncate(value, length, _options) do
    text = __text__(value)

    if String.length(text) > length,
      do: String.slice(text, 0, Kernel.max(length - 3, 0)) <> "...",
      else: text
  end

  @doc ~S"""
  Replace occurrences of one string with another.

  ### HubL `replace`

      iex> template = "{{ value | replace(\"red\", \"green\") }}"
      iex> data = %{"value" => "red tea"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "green tea"}

  ### Jinja `replace`

      iex> template = "{{ value | replace(\"red\", \"green\") }}"
      iex> data = %{"value" => "red tea"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "green tea"}

  ### Nunjucks `replace`

      iex> template = "{{ value | replace(\"red\", \"green\") }}"
      iex> data = %{"value" => "red tea"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "green tea"}

  ### Tera `replace`

      iex> template = "{{ value | replace(from=\"red\", to=\"green\") }}"
      iex> data = %{"value" => "red tea"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "green tea"}

  ### Twig `replace`

      iex> template = "{{ value | replace(\"red\", \"green\") }}"
      iex> data = %{"value" => "red tea"}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "green tea"}
  """
  def replace(value, both, _options) do
    case String.split(__text__(both), "|", parts: 2) do
      [from, to] -> String.replace(__text__(value), from, to)
      [_from] -> __text__(value)
    end
  end

  def replace(value, from, to, _options),
    do: String.replace(__text__(value), __text__(from), __text__(to))

  def find_replace(value, both, options), do: replace(value, both, options)

  @doc ~S"""
  Remove HTML tags.

  ### Django `striptags`

      iex> template = "{{ value | striptags }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### HubL `striptags`

      iex> template = "{{ value | striptags }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Jinja `striptags`

      iex> template = "{{ value | striptags }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Nunjucks `striptags`

      iex> template = "{{ value | striptags }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Tera `striptags`

      iex> template = "{{ value | striptags }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Twig `striptags`

      iex> template = "{{ value | striptags }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "Tea"}
  """
  def striptags(value, _options), do: Regex.replace(~r/<[^>]*>/, __text__(value), "")
  def strip_html(value, options), do: striptags(value, options)

  @doc ~S"""
  URL-encode text.

  ### Django `urlencode`

      iex> template = "{{ value | urlencode }}"
      iex> data = %{"value" => "a b&c"}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "a+b%26c"}

  ### HubL `urlencode`

      iex> template = "{{ value | urlencode }}"
      iex> data = %{"value" => "a b&c"}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "a+b%26c"}

  ### Jinja `urlencode`

      iex> template = "{{ value | urlencode }}"
      iex> data = %{"value" => "a b&c"}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "a+b%26c"}

  ### Nunjucks `urlencode`

      iex> template = "{{ value | urlencode }}"
      iex> data = %{"value" => "a b&c"}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "a+b%26c"}

  ### Tera `urlencode`

      iex> template = "{{ value | urlencode }}"
      iex> data = %{"value" => "a b&c"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "a+b%26c"}

  ### Twig `url_encode`

      iex> template = "{{ value | url_encode }}"
      iex> data = %{"value" => "a b&c"}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "a+b%26c"}
  """
  def urlencode(value, _options), do: URI.encode_www_form(__text__(value))

  @doc ~S"""
  HTML-escape the input.

  ### Django `escape`

      iex> template = "{{ value | escape }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Django.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}

  ### HubL `escape`

      iex> template = "{{ value | escape }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.HubL.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}

  ### Jinja `escape`

      iex> template = "{{ value | escape }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Jinja.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}

  ### Nunjucks `escape`

      iex> template = "{{ value | escape }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Nunjucks.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}

  ### Tera `escape`

      iex> template = "{{ value | escape }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Tera.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;&#x2F;b&gt;"}

  ### Twig `escape`

      iex> template = "{{ value | escape }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Twig.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}
  """
  def escape(value, options) do
    case Braces.SafeString.iodata(value) do
      {:ok, iodata} -> Braces.HTML.safe(iodata)
      :error -> force_escape(value, options)
    end
  end

  @doc ~S"""
  HTML-escape the input, including text that was previously marked safe.

  ### Django `force_escape`

      iex> template = "{{ value | force_escape }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Django.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}

  ### HubL `forceescape`

      iex> template = "{{ value | forceescape }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.HubL.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}

  ### Jinja `forceescape`

      iex> template = "{{ value | forceescape }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Jinja.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}

  ### Nunjucks `forceescape`

      iex> template = "{{ value | forceescape }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Nunjucks.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}
  """
  def force_escape(value, _options),
    do: Braces.HTML.safe(Braces.Handlebars.escape(__text__(value)))

  @doc ~S"""
  HTML-escape the input.

  ### HubL `e`

      iex> template = "{{ value | e }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.HubL.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}

  ### Jinja `e`

      iex> template = "{{ value | e }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Jinja.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}

  ### Nunjucks `e`

      iex> template = "{{ value | e }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Nunjucks.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}

  ### Twig `e`

      iex> template = "{{ value | e }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Twig.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}
  """
  def e(value, options), do: escape(value, options)

  @doc ~S"""
  HTML-escape the input.

  ### HubL `escape_html`

      iex> template = "{{ value | escape_html }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.HubL.render_to_string(template, data)
      {:ok, "&lt;b&gt;Tea&lt;/b&gt;"}
  """
  def escape_html(value, options), do: escape(value, options)

  @doc ~S"""
  Write trusted HTML without escaping.

  ### Django `safe`

      iex> template = "{{ value | safe }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Django.render_to_string(template, data)
      {:ok, "<b>Tea</b>"}

  ### HubL `safe`

      iex> template = "{{ value | safe }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.HubL.render_to_string(template, data)
      {:ok, "<b>Tea</b>"}

  ### Jinja `safe`

      iex> template = "{{ value | safe }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Jinja.render_to_string(template, data)
      {:ok, "<b>Tea</b>"}

  ### Nunjucks `safe`

      iex> template = "{{ value | safe }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Nunjucks.render_to_string(template, data)
      {:ok, "<b>Tea</b>"}

  ### Tera `safe`

      iex> template = "{{ value | safe }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Tera.render_to_string(template, data)
      {:ok, "<b>Tea</b>"}

  ### Twig `raw`

      iex> template = "{{ value | raw }}"
      iex> data = %{"value" => "<b>Tea</b>"}
      iex> Braces.Twig.render_to_string(template, data)
      {:ok, "<b>Tea</b>"}
  """
  def safe(value, _options), do: Braces.HTML.safe(__text__(value))
  def append(value, suffix, _options), do: __text__(value) <> __text__(suffix)
  def prepend(value, prefix, _options), do: __text__(prefix) <> __text__(value)
  def concat(a, b, _options), do: __text__(a) <> __text__(b)

  @doc ~S"""
  Split text at a delimiter.

  ### Tera `split`

      iex> template = "{{ value | split(pat=\",\") | join(sep=\" / \") }}"
      iex> data = %{"value" => "Tea,Cake"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "Tea / Cake"}

  ### Twig `split`

      iex> template = "{{ value | split(\",\") | join(\" / \") }}"
      iex> data = %{"value" => "Tea,Cake"}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "Tea / Cake"}
  """
  def split(value, separator, _options), do: String.split(__text__(value), __text__(separator))

  # Lists

  @doc ~S"""
  Count the elements in a collection.

  ### Django `length`

      iex> template = "{{ value | length }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "2"}

  ### HubL `length`

      iex> template = "{{ value | length }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "2"}

  ### Jinja `length`

      iex> template = "{{ value | length }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "2"}

  ### Nunjucks `length`

      iex> template = "{{ value | length }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "2"}

  ### Tera `length`

      iex> template = "{{ value | length }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "2"}

  ### Twig `length`

      iex> template = "{{ value | length }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "2"}
  """
  def length(value, _options) when is_list(value), do: Kernel.length(value)
  def length(value, _options) when is_map(value) and not is_struct(value), do: map_size(value)
  def length(value, _options) when is_binary(value), do: String.length(value)
  def length(value, _options) when is_tuple(value), do: tuple_size(value)
  def length(_value, _options), do: 0
  def size(value, options), do: length(value, options)
  def count(value, options), do: length(value, options)

  @doc ~S"""
  Join items using a separator.

  ### Django `join`

      iex> template = "{{ value | join: \", \" }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}

  ### HubL `join`

      iex> template = "{{ value | join(\", \") }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}

  ### Jinja `join`

      iex> template = "{{ value | join(\", \") }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}

  ### Nunjucks `join`

      iex> template = "{{ value | join(\", \") }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}

  ### Tera `join`

      iex> template = "{{ value | join(sep=\", \") }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}

  ### Twig `join`

      iex> template = "{{ value | join(\", \") }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "Tea, Cake"}
  """
  def join(value, options), do: join(value, "", options)

  def join(value, separator, _options) when is_list(value),
    do: Enum.map_join(value, __text__(separator), &__text__/1)

  def join(value, _separator, _options), do: __text__(value)

  @doc ~S"""
  Return the first item.

  ### Django `first`

      iex> template = "{{ value | first }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### HubL `first`

      iex> template = "{{ value | first }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Jinja `first`

      iex> template = "{{ value | first }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Nunjucks `first`

      iex> template = "{{ value | first }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Tera `first`

      iex> template = "{{ value | first }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "Tea"}

  ### Twig `first`

      iex> template = "{{ value | first }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "Tea"}
  """
  def first(value, _options) when is_list(value), do: List.first(value)
  def first(value, _options) when is_binary(value), do: String.first(value)
  def first(_value, _options), do: nil

  @doc ~S"""
  Return the last item.

  ### Django `last`

      iex> template = "{{ value | last }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "Cake"}

  ### HubL `last`

      iex> template = "{{ value | last }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "Cake"}

  ### Jinja `last`

      iex> template = "{{ value | last }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "Cake"}

  ### Nunjucks `last`

      iex> template = "{{ value | last }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "Cake"}

  ### Tera `last`

      iex> template = "{{ value | last }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "Cake"}

  ### Twig `last`

      iex> template = "{{ value | last }}"
      iex> data = %{"value" => ["Tea", "Cake"]}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "Cake"}
  """
  def last(value, _options) when is_list(value), do: List.last(value)
  def last(value, _options) when is_binary(value), do: String.last(value)
  def last(_value, _options), do: nil

  @doc ~S"""
  Reverse the order of a list.

  ### HubL `reverse`

      iex> template = "{{ value | reverse | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "3,2,1"}

  ### Jinja `reverse`

      iex> template = "{{ value | reverse | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "3,2,1"}

  ### Nunjucks `reverse`

      iex> template = "{{ value | reverse | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "3,2,1"}

  ### Tera `reverse`

      iex> template = "{{ value | reverse | join(sep=\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "3,2,1"}

  ### Twig `reverse`

      iex> template = "{{ value | reverse | join(\",\") }}"
      iex> data = %{"value" => [1, 2, 3]}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "3,2,1"}
  """
  def reverse(value, _options) when is_list(value), do: Enum.reverse(value)
  def reverse(value, _options), do: value |> __text__() |> String.reverse()

  # Numbers

  @doc ~S"""
  Add a number to the input.

  ### Django `add`

      iex> template = "{{ value | add: 2 }}"
      iex> data = %{"value" => 7}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "9"}
  """
  def add(a, b, _options), do: arithmetic(a, b, &+/2)
  def plus(a, b, options), do: add(a, b, options)
  def subtract(a, b, _options), do: arithmetic(a, b, &-/2)
  def minus(a, b, options), do: subtract(a, b, options)
  def multiply(a, b, _options), do: arithmetic(a, b, &*/2)

  def divide(a, b, _options) do
    with {x, y} when y != 0 <- {__number__(a), __number__(b)},
         true <- is_number(x) and is_number(y) do
      if is_integer(x) and is_integer(y), do: Integer.floor_div(x, y), else: x / y
    else
      _not_numbers -> nil
    end
  end

  @doc "`a // b`: the quotient rounded down, as Python's."
  def floordiv(a, b, _options) do
    case {__number__(a), __number__(b)} do
      {_x, y} when y == 0 -> nil
      {x, y} when is_integer(x) and is_integer(y) -> Integer.floor_div(x, y)
      {x, y} when is_number(x) and is_number(y) -> Float.floor(x / y)
      _not_numbers -> nil
    end
  end

  @doc "`a ** b`: `a` to the power `b`."
  def power(a, b, _options) do
    case {__number__(a), __number__(b)} do
      {x, y} when is_integer(x) and is_integer(y) and y >= 0 -> Integer.pow(x, y)
      {x, y} when is_number(x) and is_number(y) -> :math.pow(x, y)
      _not_numbers -> nil
    end
  end

  def modulo(a, b, _options) do
    case {__number__(a), __number__(b)} do
      {x, y} when is_integer(x) and is_integer(y) and y != 0 -> Integer.mod(x, y)
      _not_integers -> nil
    end
  end

  @doc ~S"""
  Round a number to the supplied precision.

  ### HubL `round`

      iex> template = "{{ value | round(2) }}"
      iex> data = %{"value" => 2.456}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "2.46"}

  ### Jinja `round`

      iex> template = "{{ value | round(2) }}"
      iex> data = %{"value" => 2.456}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "2.46"}

  ### Nunjucks `round`

      iex> template = "{{ value | round(2) }}"
      iex> data = %{"value" => 2.456}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "2.46"}

  ### Tera `round`

      iex> template = "{{ value | round(precision=2) }}"
      iex> data = %{"value" => 2.456}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "2.46"}

  ### Twig `round`

      iex> template = "{{ value | round(2) }}"
      iex> data = %{"value" => 2.456}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "2.46"}
  """
  def round(value, options), do: round(value, 0, options)

  def round(value, precision, _options) do
    case __number__(value) do
      x when is_integer(x) -> x
      x when is_float(x) and precision == 0 -> Kernel.round(x)
      x when is_float(x) -> Float.round(x, precision)
      _not_number -> nil
    end
  end

  @doc ~S"""
  Return the absolute value.

  ### HubL `abs`

      iex> template = "{{ value | abs }}"
      iex> data = %{"value" => -4}
      iex> Braces.HubL.render_to_string(template, data, escape: false)
      {:ok, "4"}

  ### Jinja `abs`

      iex> template = "{{ value | abs }}"
      iex> data = %{"value" => -4}
      iex> Braces.Jinja.render_to_string(template, data, escape: false)
      {:ok, "4"}

  ### Nunjucks `abs`

      iex> template = "{{ value | abs }}"
      iex> data = %{"value" => -4}
      iex> Braces.Nunjucks.render_to_string(template, data, escape: false)
      {:ok, "4"}

  ### Tera `abs`

      iex> template = "{{ value | abs }}"
      iex> data = %{"value" => -4}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "4"}

  ### Twig `abs`

      iex> template = "{{ value | abs }}"
      iex> data = %{"value" => -4}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "4"}
  """
  def abs(value, _options),
    do: if(is_number(__number__(value)), do: Kernel.abs(__number__(value)))

  # Dates

  def now(_options), do: DateTime.utc_now()

  @doc ~S"""
  Format a date with a format string.

  ### Django `date`

      iex> template = "{{ value | date: \"Y-m-d\" }}"
      iex> data = %{"value" => "2026-12-05"}
      iex> Braces.Django.render_to_string(template, data, escape: false)
      {:ok, "2026-12-05"}

  ### Twig `date`

      iex> template = "{{ value | date(\"Y-m-d\") }}"
      iex> data = %{"value" => "2026-12-05"}
      iex> Braces.Twig.render_to_string(template, data, escape: false)
      {:ok, "2026-12-05"}
  """
  def date(value, format, _options) do
    case __datetime__(value) do
      nil -> ""
      datetime -> format_date(datetime, __text__(format))
    end
  end

  @doc ~S"""
  Formats a date with `strftime`'s format, `%Y-%m-%d`, as Tera's, Liquid's and Python's dates do.

  ### Tera `date`

      iex> template = "{{ value | date(format=\"%Y-%m-%d\") }}"
      iex> data = %{"value" => "2026-12-05"}
      iex> Braces.Tera.render_to_string(template, data, escape: false)
      {:ok, "2026-12-05"}
  """
  def strftime(value, format, _options) do
    case __datetime__(value) do
      nil -> ""
      datetime -> Calendar.strftime(datetime, __text__(format))
    end
  end

  def __datetime__(%DateTime{} = datetime), do: datetime
  def __datetime__(%NaiveDateTime{} = naive), do: DateTime.from_naive!(naive, "Etc/UTC")
  def __datetime__(%Date{} = date), do: DateTime.new!(date, ~T[00:00:00])
  def __datetime__(seconds) when is_integer(seconds), do: DateTime.from_unix!(seconds)

  def __datetime__(text) when is_binary(text) do
    with {:error, _reason} <- DateTime.from_iso8601(text) |> datetime_result(),
         {:error, _reason} <- NaiveDateTime.from_iso8601(text),
         {:error, _reason} <- Date.from_iso8601(text) do
      nil
    else
      {:ok, value} -> __datetime__(value)
    end
  end

  def __datetime__(_value), do: nil

  defp datetime_result({:ok, datetime, _offset}), do: {:ok, datetime}
  defp datetime_result(error), do: error

  @days ~w(Monday Tuesday Wednesday Thursday Friday Saturday Sunday)
  @months ~w(January February March April May June July August September October November December)

  defp format_date(datetime, format) do
    format
    |> String.graphemes()
    |> format_date(datetime, [])
  end

  defp format_date([], _datetime, acc), do: acc |> Enum.reverse() |> IO.iodata_to_binary()
  defp format_date(["\\", char | rest], dt, acc), do: format_date(rest, dt, [char | acc])
  defp format_date([char | rest], dt, acc), do: format_date(rest, dt, [date_part(char, dt) | acc])

  defp date_part("d", dt), do: pad(dt.day)
  defp date_part("j", dt), do: Integer.to_string(dt.day)
  defp date_part("D", dt), do: dt |> Date.day_of_week() |> day() |> String.slice(0, 3)
  defp date_part("l", dt), do: dt |> Date.day_of_week() |> day()
  defp date_part("N", dt), do: dt |> Date.day_of_week() |> Integer.to_string()
  defp date_part("w", dt), do: dt |> Date.day_of_week() |> rem(7) |> Integer.to_string()
  defp date_part("S", dt), do: __ordinal__(dt.day)
  defp date_part("z", dt), do: Integer.to_string(Date.day_of_year(dt) - 1)
  defp date_part("F", dt), do: month(dt.month)
  defp date_part("M", dt), do: dt.month |> month() |> String.slice(0, 3)
  defp date_part("m", dt), do: pad(dt.month)
  defp date_part("n", dt), do: Integer.to_string(dt.month)
  defp date_part("t", dt), do: dt |> Date.days_in_month() |> Integer.to_string()
  defp date_part("L", dt), do: if(Date.leap_year?(dt), do: "1", else: "0")
  defp date_part("Y", dt), do: Integer.to_string(dt.year)
  defp date_part("y", dt), do: dt.year |> rem(100) |> pad()
  defp date_part("a", dt), do: if(dt.hour < 12, do: "am", else: "pm")
  defp date_part("A", dt), do: if(dt.hour < 12, do: "AM", else: "PM")
  defp date_part("g", dt), do: dt |> hour12() |> Integer.to_string()
  defp date_part("G", dt), do: Integer.to_string(dt.hour)
  defp date_part("h", dt), do: dt |> hour12() |> pad()
  defp date_part("H", dt), do: pad(dt.hour)
  defp date_part("i", dt), do: pad(dt.minute)
  defp date_part("s", dt), do: pad(dt.second)
  defp date_part("e", dt), do: dt.time_zone
  defp date_part("T", dt), do: dt.zone_abbr
  defp date_part("O", dt), do: offset(dt, "")
  defp date_part("P", dt), do: offset(dt, ":")
  defp date_part("U", dt), do: dt |> DateTime.to_unix() |> Integer.to_string()
  defp date_part("c", dt), do: DateTime.to_iso8601(%{dt | microsecond: {0, 0}})
  defp date_part(char, _dt), do: char

  defp day(number), do: Enum.at(@days, number - 1)
  defp month(number), do: Enum.at(@months, number - 1)
  defp hour12(dt), do: if(rem(dt.hour, 12) == 0, do: 12, else: rem(dt.hour, 12))
  defp pad(number), do: number |> Integer.to_string() |> String.pad_leading(2, "0")

  def __ordinal__(day) when day in [11, 12, 13], do: "th"
  def __ordinal__(0), do: "th"
  def __ordinal__(day) when rem(day, 10) == 1, do: "st"
  def __ordinal__(day) when rem(day, 10) == 2, do: "nd"
  def __ordinal__(day) when rem(day, 10) == 3, do: "rd"
  def __ordinal__(_day), do: "th"

  defp offset(dt, separator) do
    total = dt.utc_offset + dt.std_offset
    sign = if total < 0, do: "-", else: "+"
    total = Kernel.abs(total)
    sign <> pad(div(total, 3600)) <> separator <> pad(div(rem(total, 3600), 60))
  end

  # Values

  @doc false
  def __truthy__(value), do: value not in [nil, :undefined, false, "", 0, +0.0, -0.0, [], %{}]

  @truths ~w(handlebars python javascript php liquid mustache)

  @doc """
  Whether a value is true by a language's rules, `"python"` when not given: see
  `t:Braces.IR.truth/0`.
  """
  def truthy(value, _options), do: __truthy__(value)

  def truthy(value, truth, _options) when truth in @truths,
    do: Braces.IR.truthy?(value, String.to_existing_atom(truth))

  def __compare__(a, b) when a in [nil, :undefined] or b in [nil, :undefined],
    do: if(a in [nil, :undefined] and b in [nil, :undefined], do: :eq, else: :none)

  def __compare__(a, b) do
    case {__number__(a), __number__(b)} do
      {x, y} when is_number(x) and is_number(y) ->
        cond do
          x == y -> :eq
          x > y -> :gt
          true -> :lt
        end

      _not_numbers ->
        case {__text__(a), __text__(b)} do
          {same, same} -> :eq
          {x, y} when x > y -> :gt
          _less -> :lt
        end
    end
  end

  def __number__(value) when is_number(value), do: value
  def __number__(true), do: 1
  def __number__(false), do: 0

  def __number__(value) when is_binary(value) do
    trimmed = String.trim(value)

    case Integer.parse(trimmed) do
      {integer, ""} ->
        integer

      _not_integer ->
        case Float.parse(trimmed) do
          {float, ""} -> float
          _not_float -> nil
        end
    end
  end

  def __number__(_value), do: nil

  defp arithmetic(a, b, operation) do
    case {__number__(a), __number__(b)} do
      {x, y} when is_number(x) and is_number(y) -> operation.(x, y)
      _not_numbers -> nil
    end
  end

  def __text__(nil), do: ""
  def __text__(:undefined), do: ""
  def __text__(value) when is_binary(value), do: value
  def __text__(%Braces.SafeString{} = safe), do: to_string(safe)
  def __text__({:safe, iodata}), do: IO.iodata_to_binary(iodata)
  def __text__(value) when is_float(value), do: Braces.Handlebars.Renderer.js_string(value)
  def __text__(value) when is_integer(value) or is_atom(value), do: to_string(value)
  def __text__(value) when is_list(value), do: Enum.map_join(value, ",", &__text__/1)
  def __text__(value), do: inspect(value)

  @doc false
  def __modules__(language) when language in [:jinja, :nunjucks, :tera],
    do: [__MODULE__, Braces.Jinja.Helpers]

  def __modules__(:hubl), do: [__MODULE__, Braces.Jinja.Helpers, Braces.HubL.Helpers]
  def __modules__(:django), do: [__MODULE__, Braces.Jinja.Helpers, Braces.Django.Helpers]
  def __modules__(:twig), do: [__MODULE__, Braces.Jinja.Helpers, Braces.Twig.Helpers]
  def __modules__(:mailchimp), do: [__MODULE__, Braces.Mailchimp.Helpers]
  def __modules__(_language), do: []
end
