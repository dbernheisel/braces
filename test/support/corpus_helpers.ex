defmodule Braces.CorpusHelpers do
  @moduledoc """
  Elixir equivalents of the JavaScript helpers Handlebars.js's specs render with, the
  `helper_renders` of test/fixtures/handlebars_js_corpus.json, by their source with each run of
  whitespace as one space. `skipped/1` gives why a helper has none.
  """

  alias Braces.Handlebars.{Helpers, Renderer}

  @doc """
  `{:ok, helper}` for a JavaScript helper's source, where a helper is a function or
  `{:module, module}` for a module that uses `Braces.Handlebars.Helpers`; `:error` when it has none.
  """
  def equivalent(source), do: equivalents() |> Map.new(&normalize/1) |> Map.fetch(key(source))

  @doc """
  Why a JavaScript helper has no Elixir equivalent, or `nil`.
  """
  def skipped(source), do: skips() |> Map.new(&normalize/1) |> Map.get(key(source))

  @doc """
  The Elixir equivalents of a render's JavaScript helpers, `%{name => source}`, as
  `Braces.Handlebars.render/3` takes `helpers:`.
  """
  def elixir_helpers(sources) do
    Enum.map(sources, fn {name, source} ->
      case equivalent(source) do
        {:ok, {:module, module}} -> module
        {:ok, helper} -> %{name => helper}
      end
    end)
  end

  defp normalize({source, value}), do: {key(source), value}
  defp key(source), do: source |> String.split() |> Enum.join(" ")
  defp js(value), do: Renderer.js_string(value)

  defp equivalents do
    %{
      ~S"""
      function(value) { return 'bar ' + value; }
      """ => fn value, _options -> "bar " <> js(value) end,
      ~S"""
      function(options) { return options.fn(); }
      """ => fn options -> options.fn.(nil) end,
      ~S"""
      function() { return 'world'; }
      """ => fn _options -> "world" end,
      ~S"""
      function() { return 'helpers'; }
      """ => fn _options -> "helpers" end,
      ~S"""
      function() { return 'helper'; }
      """ => fn _options -> "helper" end,
      ~S"""
      function() { return 'world!'; }
      """ => fn _options -> "world!" end,
      ~S"""
      function(param, times, bool1, bool2) { if (typeof times !== 'number') { times = 'NaN'; } if (typeof bool1 !== 'boolean') { bool1 = 'NaB'; } if (typeof bool2 !== 'boolean') { bool2 = 'NaB'; } return ( 'Hello ' + param + ' ' + times + ' times: ' + bool1 + ' ' + bool2 ); }
      """ => fn param, times, bool1, bool2, _options ->
        times = if is_number(times), do: times, else: "NaN"
        bool1 = if is_boolean(bool1), do: bool1, else: "NaB"
        bool2 = if is_boolean(bool2), do: bool2, else: "NaB"
        "Hello #{js(param)} #{js(times)} times: #{js(bool1)} #{js(bool2)}"
      end,
      ~S"""
      function(param) { return 'Hello ' + param; }
      """ => fn param, _options -> "Hello " <> js(param) end,
      ~S"""
      function(cruel, world) { return 'Goodbye ' + cruel + ' ' + world; }
      """ => fn cruel, world, _options -> "Goodbye #{js(cruel)} #{js(world)}" end,
      ~S"""
      function(cruel, world, options) { return options.fn({ greeting: 'Goodbye', adj: cruel, noun: world }); }
      """ => fn cruel, world, options ->
        options.fn.(%{"greeting" => "Goodbye", "adj" => cruel, "noun" => world})
      end,
      ~S"""
      function(options) { return ( 'GOODBYE ' + options.hash.cruel + ' ' + options.hash.world + ' ' + options.hash.times + ' TIMES' ); }
      """ => fn options ->
        "GOODBYE #{js(options.hash["cruel"])} #{js(options.hash["world"])} #{js(options.hash["times"])} TIMES"
      end,
      ~S"""
      function goodbye(options) { if (options.hash.print === true) { return 'GOODBYE ' + options.hash.cruel + ' ' + options.hash.world; } else if (options.hash.print === false) { return 'NOT PRINTING'; } else { return 'THIS SHOULD NOT HAPPEN'; } }
      """ => fn options ->
        case options.hash["print"] do
          true -> "GOODBYE #{js(options.hash["cruel"])} #{js(options.hash["world"])}"
          false -> "NOT PRINTING"
          _other -> "THIS SHOULD NOT HAPPEN"
        end
      end,
      ~S"""
      function(options) { return ( 'GOODBYE ' + options.hash.cruel + ' ' + options.fn(this) + ' ' + options.hash.times + ' TIMES' ); }
      """ => fn options ->
        "GOODBYE #{js(options.hash["cruel"])} #{options.fn.(options.this)} #{js(options.hash["times"])} TIMES"
      end,
      ~S"""
      function goodbye(options) { if (options.hash.print === true) { return 'GOODBYE ' + options.hash.cruel + ' ' + options.fn(this); } else if (options.hash.print === false) { return 'NOT PRINTING'; } else { return 'THIS SHOULD NOT HAPPEN'; } }
      """ => fn options ->
        case options.hash["print"] do
          true -> "GOODBYE #{js(options.hash["cruel"])} #{options.fn.(options.this)}"
          false -> "NOT PRINTING"
          _other -> "THIS SHOULD NOT HAPPEN"
        end
      end,
      ~S"""
      function(mesg, options) { if (options.name === 'link_to') { return new Handlebars.SafeString('<a>' + mesg + '</a>'); } }
      """ => fn mesg, options ->
        if options.name == "link_to", do: Braces.Handlebars.safe("<a>#{js(mesg)}</a>")
      end,
      ~S"""
      function(options) { if (options.name === 'link_to') { return new Handlebars.SafeString('<a>winning</a>'); } }
      """ => fn options ->
        if options.name == "link_to", do: Braces.Handlebars.safe("<a>winning</a>")
      end,
      ~S"""
      function() { return 'missing: ' + arguments[arguments.length - 1].name; }
      """ => {:module, Braces.CorpusHelpers.ByName},
      ~S"""
      function() { return 'helper missing: ' + arguments[arguments.length - 1].name; }
      """ => {:module, Braces.CorpusHelpers.ByName},
      ~S"""
      function() { return 'ran: ' + arguments[arguments.length - 1].name; }
      """ => {:module, Braces.CorpusHelpers.ByName},
      ~S"""
      function() { return this.goodbye.toUpperCase(); }
      """ => fn options -> String.upcase(options.this["goodbye"]) end,
      ~S"""
      function(world) { return 'cruel ' + world.toUpperCase(); }
      """ => fn world, _options -> "cruel " <> String.upcase(world) end,
      ~S"""
      function(options) { return this.goodbye.toUpperCase() + options.fn(this); }
      """ => fn options -> String.upcase(options.this["goodbye"]) <> options.fn.(options.this) end,
      ~S"""
      function(options) { equals(options.fn.blockParams, 1); return options.fn({ value: 'bar' }, { blockParams: [1, 2] }); }
      """ => fn options ->
        Helpers.render_block(options, %{"value" => "bar"}, block_params: [1, 2])
      end,
      ~S"""
      function() { return 'foo'; }
      """ => fn _options -> "foo" end,
      ~S"""
      function(options) { equals(options.fn.blockParams, 1); return options.fn({}, { blockParams: [1, 2] }); }
      """ => fn options -> Helpers.render_block(options, %{}, block_params: [1, 2]) end,
      ~S"""
      function(options) { equals(options.fn.blockParams, 1); return options.fn(this, { blockParams: [1, 2] }); }
      """ => fn options -> Helpers.render_block(options, options.this, block_params: [1, 2]) end,
      ~S"""
      function testHelper(options) { return options.lookupProperty(this, 'testProperty'); }
      """ => fn options -> options.this["testProperty"] end,
      ~S"""
      function(prefix) { return ( '<a href="' + prefix + '/' + this.url + '">' + this.text + '</a>' ); }
      """ => fn prefix, options ->
        ~s(<a href="#{js(prefix)}/#{js(options.this["url"])}">#{js(options.this["text"])}</a>)
      end,
      ~S"""
      function(a, b, c, options) { return options.fn() + a + b + c; }
      """ => fn a, b, c, options -> options.fn.(nil) <> js(a) <> js(b) <> js(c) end,
      ~S"""
      function(options) { var out = ''; var byes = ['Goodbye', 'goodbye', 'GOODBYE']; for (var i = 0, j = byes.length; i < j; i++) { out += byes[i] + ' ' + options.fn(this) + '! '; } return out; }
      """ => fn options ->
        Enum.map_join(~w(Goodbye goodbye GOODBYE), &"#{&1} #{options.fn.(options.this)}! ")
      end,
      ~S"""
      function(options) { var out = ''; var byes = ['Goodbye', 'goodbye', 'GOODBYE']; for (var i = 0, j = byes.length; i < j; i++) { out += byes[i] + ' ' + options.fn({}) + '! '; } return out; }
      """ => fn options ->
        Enum.map_join(~w(Goodbye goodbye GOODBYE), &"#{&1} #{options.fn.(%{})}! ")
      end,
      ~S"""
      function(prefix, options) { return ( '<a href="' + prefix + '/' + this.url + '">' + options.fn(this) + '</a>' ); }
      """ => fn prefix, options ->
        ~s(<a href="#{js(prefix)}/#{js(options.this["url"])}">#{options.fn.(options.this)}</a>)
      end,
      ~S"""
      function() {}
      """ => fn _options -> nil end,
      ~S"""
      function(options) { return options.fn({ text: 'GOODBYE' }); }
      """ => fn options -> options.fn.(%{"text" => "GOODBYE"}) end,
      ~S"""
      function(options) { return '<form>' + options.fn(this) + '</form>'; }
      """ => fn options -> "<form>#{options.fn.(options.this)}</form>" end,
      ~S"""
      function link(options) { return '<a href="/people/' + this.id + '">' + options.fn(this) + '</a>'; }
      """ => fn options ->
        ~s(<a href="/people/#{js(options.this["id"])}">#{options.fn.(options.this)}</a>)
      end,
      ~S"""
      function(context, options) { return '<form>' + options.fn(context) + '</form>'; }
      """ => fn context, options -> "<form>#{options.fn.(context)}</form>" end,
      ~S"""
      function(options) { return '<a href="' + this.name + '">' + options.fn(this) + '</a>'; }
      """ => fn options ->
        ~s(<a href="#{js(options.this["name"])}">#{options.fn.(options.this)}</a>)
      end,
      ~S"""
      function list(context, options) { if (context.length > 0) { var out = '<ul>'; for (var i = 0, j = context.length; i < j; i++) { out += '<li>'; out += options.fn(context[i]); out += '</li>'; } out += '</ul>'; return out; } else { return '<p>' + options.inverse(this) + '</p>'; } }
      """ => fn
        [_ | _] = context, options ->
          "<ul>#{Enum.map_join(context, &"<li>#{options.fn.(&1)}</li>")}</ul>"

        _context, options ->
          "<p>#{options.inverse.(options.this)}</p>"
      end,
      ~S"""
      function(times, times2) { if (typeof times !== 'number') { times = 'NaN'; } if (typeof times2 !== 'number') { times2 = 'NaN'; } return 'Hello ' + times + ' ' + times2 + ' times'; }
      """ => fn times, times2, _options ->
        times = if is_number(times), do: times, else: "NaN"
        times2 = if is_number(times2), do: times2, else: "NaN"
        "Hello #{js(times)} #{js(times2)} times"
      end,
      ~S"""
      function(times) { if (typeof times !== 'number') { times = 'NaN'; } return 'Hello ' + times + ' times'; }
      """ => fn times, _options ->
        times = if is_number(times), do: times, else: "NaN"
        "Hello #{js(times)} times"
      end,
      ~S"""
      function() { return 'dude'; }
      """ => fn _options -> "dude" end,
      ~S"""
      function(block) { return block.fn(''); }
      """ => fn block -> block.fn.("") end,
      ~S"""
      function(block) { return block.inverse(''); }
      """ => fn block -> block.inverse.("") end,
      ~S"""
      function(options) { return new Handlebars.SafeString(options.fn()); }
      """ => fn options -> Braces.Handlebars.safe(options.fn.(nil)) end,
      ~S"""
      function(conditional, options) { if (conditional) { return options.fn(this); } else { return options.inverse(this); } }
      """ => fn conditional, options ->
        if conditional, do: options.fn.(options.this), else: options.inverse.(options.this)
      end,
      ~S"""
      function(options) { return options.hash.length; }
      """ => fn options -> options.hash["length"] end,
      ~S"""
      function(element) { return [element]; }
      """ => fn element, _options -> [element] end,
      ~S"""
      function(value, options) { return value + options.hash.key; }
      """ => fn value, options -> js(value) <> js(options.hash["key"]) end,
      ~S"""
      function(options) { return options.fn(this); }
      """ => fn options -> options.fn.(options.this) end,
      ~S"""
      function(val) { return val + val; }
      """ => fn val, _options -> js(val) <> js(val) end,
      ~S"""
      function() { return 'LOL'; }
      """ => fn _options -> "LOL" end,
      ~S"""
      function(val) { return 'val is ' + val; }
      """ => fn val, _options -> "val is " <> js(val) end,
      ~S"""
      function(x, y) { return x === y; }
      """ => fn x, y, _options -> x === y end,
      ~S"""
      function(val, that, theOther) { return 'val is ' + val + ', ' + that + ' and ' + theOther; }
      """ => fn val, that, the_other, _options ->
        "val is #{js(val)}, #{js(that)} and #{js(the_other)}"
      end,
      ~S"""
      function(a, b) { return a + '-' + b; }
      """ => fn a, b, _options -> js(a) <> "-" <> js(b) end,
      ~S"""
      function(a, b) { return a + b; }
      """ => fn a, b, _options -> js(a) <> js(b) end,
      ~S"""
      function(x, y, options) { if (!options || options === lastOptions) { throw new Error('options hash was reused'); } lastOptions = options; return x === y; }
      """ => fn x, y, _options -> x === y end,
      ~S"""
      function(options) { return 'val is ' + options.hash.fun; }
      """ => fn options -> "val is " <> js(options.hash["fun"]) end,
      ~S"""
      function(options) { var hash = options.hash; var ariaLabel = Handlebars.Utils.escapeExpression(hash['aria-label']); var placeholder = Handlebars.Utils.escapeExpression(hash.placeholder); return new Handlebars.SafeString( '<input aria-label="' + ariaLabel + '" placeholder="' + placeholder + '" />' ); }
      """ => fn options ->
        aria_label = Braces.Handlebars.escape(options.hash["aria-label"])
        placeholder = Braces.Handlebars.escape(options.hash["placeholder"])

        Braces.Handlebars.safe(
          ~s(<input aria-label="#{aria_label}" placeholder="#{placeholder}" />)
        )
      end,
      ~S"""
      function(defaultString) { return new Handlebars.SafeString(defaultString); }
      """ => fn default_string, _options -> Braces.Handlebars.safe(default_string) end,
      ~S"""
      function(passiveVoice, noun, options) { equal(options.ids, undefined); equal(options.hashIds, undefined); return 'success'; }
      """ => fn _passive_voice, _noun, _options -> "success" end
    }
  end

  defp skips do
    %{
      ~S"""
      function() { return pulled; }
      """ => "returns a variable of the JavaScript test",
      ~S"""
      function(options) { return options.fn( { value: 'bar' }, { blockParams: options.fn.blockParams === 1 ? [value++, value++] : undefined } ); }
      """ => "increments a variable of the JavaScript test",
      ~S"""
      function(value) { return value + ''; }
      """ => "writes `undefined`, where Elixir has only `nil`, written `null`"
    }
  end
end
