defmodule Braces.CompiledHelpersTest do
  use ExUnit.Case, async: true

  use Braces.Handlebars,
    helpers: [Braces.EmailHelpers, Braces.EchoHelpers],
    partials: "../../fixtures/compiled/partials/*.hbs"

  import Braces.RenderCase

  alias Braces.{EchoHelpers, EmailHelpers}

  embed_templates "../../fixtures/compiled/*.hbs"

  @fixtures Path.expand("../../fixtures/compiled", __DIR__)
  @preview_template ~HBS"{{shout name}} {{> header title=name}}"
  @preview Braces.Handlebars.render_to_string(@preview_template, %{name: "ada"})
  @resources @external_resource

  @data %{
    "subject" => "news",
    "site" => "Voxus",
    "url" => "/n?a=1&b=2",
    "tags" => ["a", "b"],
    "items" => [%{"name" => "Tea"}, %{"name" => "<Cake>"}]
  }

  defp partial_sources do
    for path <- Path.wildcard(Path.join(@fixtures, "partials/*.hbs")), into: %{} do
      {path |> Path.basename() |> String.split(".") |> hd(), File.read!(path)}
    end
  end

  defp runtime(source, data) do
    template = Braces.Handlebars.compile!(source)
    opts = [helpers: [EmailHelpers, EchoHelpers], partials: partial_sources()]
    Braces.Handlebars.render_to_string(template, data, opts)
  end

  describe "embed_templates with use Braces.Handlebars's helpers and partials" do
    test "renders as Braces.Handlebars.render/3 renders it with the same helpers and partials" do
      source = File.read!(Path.join(@fixtures, "newsletter.hbs"))
      rendered = @data |> newsletter() |> IO.iodata_to_binary()
      assert {:ok, rendered} == runtime(source, @data)

      assert rendered == """
             <main>
               <h1>NEWS</h1>
                 
                 <ul>
                     <li>0: Tea (first)</li>
                     <li>1: &lt;Cake&gt;</li>
                 </ul>
                 <a href="/n?a&#x3D;1&amp;b&#x3D;2">Read a, b</a>
               <aside>More from Voxus</aside>
             </main>
             """
    end

    test "renders as Handlebars.js does" do
      source = File.read!(Path.join(@fixtures, "newsletter.hbs"))

      helpers = %{
        "shout" => {"function(t) { return t.toUpperCase(); }", &EmailHelpers.shout/2},
        "link" =>
          {"function(u, o) { return new Handlebars.SafeString('<a href=\"' + Handlebars.escapeExpression(u) + '\">' + o.fn(this) + '</a>'); }",
           &EmailHelpers.link/2},
        "join" =>
          {"function(o) { return (o.hash.items || []).join(', '); }", &EmailHelpers.join/1}
      }

      assert_renders_like_js([
        {source, @data, helpers: helpers, partials: partial_sources()},
        {source, Map.delete(@data, "items"), helpers: helpers, partials: partial_sources()}
      ])
    end

    test "each partial file is an external resource, and the module recompiles when one is added or removed" do
      paths = Path.wildcard(Path.join(@fixtures, "**/*.hbs"))
      assert Enum.sort(paths) == Enum.sort(@resources)
      refute __mix_recompile__?()
    end

    test "strict mode reaches partials, with the partial's name and line" do
      data = %{@data | "items" => [%{"name" => "Tea"}, %{}]}
      error = assert_raise Braces.Handlebars.RenderError, fn -> newsletter(data) end

      assert {error.description, error.line, error.column, error.partial} ==
               {~s("name" not defined in data), 1, 18, "item"}

      assert error.message =~ "in partial item\n\n    <li>{{@index}}: {{name}}"

      error =
        assert_raise Braces.Handlebars.RenderError, fn ->
          newsletter(Map.delete(@data, "site"))
        end

      assert {error.description, error.line, error.partial} ==
               {~s("site" not defined in data), 2, nil}
    end
  end

  describe "~HBS in a module that uses Handlebars" do
    test "calls the module's helpers and partials, also by a name known only as it renders" do
      template = ~HBS"{{shout name}} {{echo 1 a=2}}|{{> (lookup . 'which')}}"

      assert Braces.Handlebars.render_to_string(template, %{
               name: "ada",
               which: "header",
               title: "t"
             }) ==
               {:ok,
                ~s(ADA [&quot;echo&quot;,[1],[[&quot;a&quot;,2]],&quot;undefined&quot;,true]|<h1>T</h1>\n)}

      assert {:error,
              %Braces.Handlebars.RenderError{description: "The partial nope could not be found"}} =
               Braces.Handlebars.render(template, %{name: "a", which: "nope"})
    end

    test "inline partials compile, scoped to their block" do
      template = ~HBS"""
      {{#*inline "row"}}<{{name}}>{{/inline}}
      {{#each items as |item|}}{{#*inline "row"}}[{{item.name}}]{{/inline}}{{> row}}{{/each}}{{> row}}
      """

      source = template.source
      data = %{"name" => "top", "items" => [%{"name" => "a"}, %{"name" => "b"}]}
      assert Braces.Handlebars.render_to_string(template, data) == runtime(source, data)
    end

    test "renders with them while its module compiles, before its function exists" do
      assert @preview == {:ok, "ADA <h1>ADA</h1>\n"}
      assert Braces.Handlebars.render_to_string(@preview_template, %{name: "ada"}) == @preview
    end

    test "render/3 doesn't take helpers or partials for it" do
      template = ~HBS"{{shout name}}"

      for opts <- [[helpers: %{}], [partials: %{"x" => "y"}]] do
        assert_raise ArgumentError,
                     ~r/takes its helpers and partials from `use Braces.Handlebars`/,
                     fn ->
                       Braces.Handlebars.render(template, %{name: "a"}, opts)
                     end
      end

      assert_raise ArgumentError, fn -> newsletter(@data, helpers: %{}) end
    end
  end

  describe "a helper module that isn't loaded yet, as in a fresh VM" do
    @tag :tmp_dir
    test "embed_templates and ~HBS still call its helpers and hooks", %{tmp_dir: dir} do
      id = System.unique_integer([:positive])
      helpers = Module.concat(__MODULE__, "Unloaded#{id}")

      [{^helpers, beam}] =
        Code.compile_string("""
        defmodule #{inspect(helpers)} do
          use Braces.Handlebars.Helpers

          def shout(text, _options), do: String.upcase(text)
          def wrap(options), do: "[\#{options.fn.(options.this)}]"
          def helperMissing(_value, options), do: "missing " <> options.name
          def blockHelperMissing(value, options), do: "(\#{options.fn.(value)})"
        end
        """)

      File.write!(Path.join(dir, "#{helpers}.beam"), beam)
      Code.prepend_path(dir)
      on_exit(fn -> Code.delete_path(dir) end)

      source = "{{shout name}} {{#wrap}}{{name}}{{/wrap}} {{#who}}{{.}}{{/who}}"
      File.write!(Path.join(dir, "page.hbs"), source)
      missing = source <> " {{nope 1}}"

      [{module, _binary}] =
        Code.compile_string(
          """
          defmodule #{inspect(__MODULE__)}.UsesUnloaded#{id} do
            use Braces.Handlebars, helpers: #{inspect(helpers)}
            embed_templates "page.hbs"
            def sigil, do: ~HBS"#{missing}"
          end
          """,
          Path.join(dir, "m.ex")
        )

      :code.delete(helpers)
      :code.purge(helpers)
      refute :code.is_loaded(helpers)

      data = %{"name" => "ada", "who" => "bo"}
      assert data |> module.page() |> IO.iodata_to_binary() == "ADA [ada] (bo)"

      assert Braces.Handlebars.render_to_string(module.sigil(), data) ==
               {:ok, "ADA [ada] (bo) missing nope"}
    end
  end

  describe "compile errors" do
    defp compile(body, opts \\ "helpers: Braces.EmailHelpers", file \\ "emails.ex") do
      code = """
      defmodule Braces.CompiledHelpersTest.M#{System.unique_integer([:positive])} do
        use Braces.Handlebars, #{opts}

        def template do
          ~HBS\"\"\"
          #{body}
          \"\"\"
        end
      end
      """

      Code.compile_string(code, file)
    end

    test "a helper that isn't defined, or can't take its arguments, fails at its line" do
      for {body, message} <- [
            {"{{nope a}}", ~s(Missing helper: "nope" - 1:0\n\n    {{nope a}}\n    ^)},
            {"x {{shout a b}}", ~s(Helper "shout" can't take 2 arguments - 1:2)},
            {"{{#if a}}{{shout}}{{/if}}", ~s(Helper "shout" can't take 0 arguments - 1:9)},
            {"{{join (shout)}}", ~s(Helper "shout" can't take 0 arguments - 1:7)},
            {"{{> footer}}", "The partial footer could not be found - 1:0"}
          ] do
        error = assert_raise CompileError, fn -> compile(body) end
        assert error.file =~ "emails.ex"
        assert error.line == 6
        assert Exception.message(error) =~ message
      end
    end

    test "what Handlebars.js decides as it renders isn't an error" do
      for body <- [
            "a block param is a value: {{#each a as |shout|}}{{shout}}{{/each}}",
            "{{#> footer}}the block, when there's no footer{{/footer}}",
            ~s({{#*inline "footer"}}x{{/inline}}{{> footer}}),
            "{{> (lookup . 'name')}} {{> @partial-block}}"
          ] do
        assert [{_module, _binary}] = compile(body)
      end

      assert [{_module, _binary}] =
               compile("{{nope a}} {{#nope}}{{/nope}}", "helpers: Braces.MissingHelpers")
    end

    test "a module that isn't helpers" do
      assert_raise ArgumentError,
                   ~r/Braces.Handlebars.Template doesn't use Braces.Handlebars.Helpers/,
                   fn ->
                     compile("x", "helpers: Braces.Handlebars.Template")
                   end
    end

    @tag :tmp_dir
    test "a partial file may call an inline partial that a template of the module defines",
         %{tmp_dir: dir} do
      File.mkdir_p!(Path.join(dir, "partials"))
      File.write!(Path.join(dir, "partials/layout.hbs"), "<main>\n{{> body}}{{> missing}}</main>")

      File.write!(
        Path.join(dir, "page.hbs"),
        ~s({{#> layout}}{{#*inline "body"}}b{{/inline}}{{/layout}})
      )

      module = "Braces.CompiledHelpersTest.P#{System.unique_integer([:positive])}"

      code = """
      defmodule #{module} do
        use Braces.Handlebars, partials: "partials/*.hbs"
        embed_templates "page.hbs"
      end
      """

      error =
        assert_raise CompileError, fn -> Code.compile_string(code, Path.join(dir, "m.ex")) end

      assert error.file == Path.join(dir, "partials/layout.hbs")
      assert error.line == 2
      assert Exception.message(error) =~ "The partial missing could not be found - 2:10"

      File.write!(Path.join(dir, "partials/layout.hbs"), "<main>\n{{> body}}</main>")
      assert [{module, _binary}] = Code.compile_string(code, Path.join(dir, "m.ex"))
      assert IO.iodata_to_binary(module.page(%{})) == "<main>\nb</main>"
    end

    @tag :tmp_dir
    test "two partial files with one name", %{tmp_dir: dir} do
      File.write!(Path.join(dir, "a.hbs"), "1")
      File.write!(Path.join(dir, "a.text.hbs"), "2")

      code = """
      defmodule Braces.CompiledHelpersTest.D#{System.unique_integer([:positive])} do
        use Braces.Handlebars, partials: "*.hbs"
      end
      """

      assert_raise ArgumentError, "partials: more than one file is named a", fn ->
        Code.compile_string(code, Path.join(dir, "m.ex"))
      end
    end

    @tag :tmp_dir
    test "a partial file that doesn't compile fails at its line", %{tmp_dir: dir} do
      File.write!(Path.join(dir, "bad.hbs"), "ok\n{{shout a b}}")

      code = """
      defmodule Braces.CompiledHelpersTest.B#{System.unique_integer([:positive])} do
        use Braces.Handlebars, helpers: Braces.EmailHelpers, partials: "*.hbs"
      end
      """

      error =
        assert_raise CompileError, fn -> Code.compile_string(code, Path.join(dir, "m.ex")) end

      assert {error.file, error.line} == {Path.join(dir, "bad.hbs"), 2}
      assert Exception.message(error) =~ ~s(Helper "shout" can't take 2 arguments - 2:0)
    end
  end
end
