defmodule Braces.CompiledTest do
  use ExUnit.Case, async: true
  use Braces.Handlebars

  embed_templates "../../fixtures/embed/*.hbs"

  @attribute ~HBS"{{#each items as |item|}}{{item.name}} {{/each}}"
  @resources @external_resource
  @preview Braces.Handlebars.render_to_string(@attribute, %{
             items: [%{name: "A"}, %{"name" => "B"}]
           })

  describe "~HBS" do
    test "renders with the function compiled from it, as the AST renders" do
      template = ~HBS"Hi {{user.name}}{{#if vip}}, welcome back{{/if}}!"
      assert is_function(template.template.render, 2)

      for data <- [%{user: %{name: "Ana"}, vip: true}, %{"user" => %{"name" => "<Bo>"}}] do
        assert Braces.Handlebars.render_to_string(template, data) ==
                 Braces.Handlebars.render_to_string(put_in(template.template.render, nil), data)
      end

      assert Braces.Handlebars.render_to_string(template, %{user: %{name: "Ana"}, vip: true}) ==
               {:ok, "Hi Ana, welcome back!"}
    end

    test "a template can be kept in a module attribute" do
      assert Braces.Handlebars.render_to_string(@attribute, %{
               items: [%{name: "A"}, %{"name" => "B"}]
             }) ==
               {:ok, "A B "}
    end

    test "outside a module, the render function is anonymous" do
      {template, _binding} =
        Code.eval_string(~S'import Braces.Handlebars, only: :sigils; ~HBS"{{a}}"', [], __ENV__)

      assert {:arity, 2} = Function.info(template.template.render, :arity)
      assert {:type, :local} = Function.info(template.template.render, :type)
      assert Braces.Handlebars.render_to_string(template, %{a: 1}) == {:ok, "1"}
    end

    test "renders while its module compiles, before its function exists, from the AST" do
      assert @preview == {:ok, "A B "}
    end

    test "a module recompiled in the VM renders its new template while it compiles" do
      module = Module.concat(__MODULE__, "Preview#{System.unique_integer([:positive])}")

      for {text, extra} <- [
            {"ONE", ""},
            {"TWO", ""},
            {"THREE", ~s(def other, do: ~HBS"x")}
          ] do
        code = """
        defmodule #{inspect(module)} do
          import Braces.Handlebars, only: :sigils
          #{extra}
          @template ~HBS"#{text} {{a}}"
          @preview Braces.Handlebars.render_to_string(@template, %{a: 1})
          def preview, do: @preview
          def template, do: @template
        end
        """

        ExUnit.CaptureIO.capture_io(:stderr, fn -> Code.compile_string(code) end)

        assert module.preview() == {:ok, "#{text} 1"}

        assert Braces.Handlebars.render_to_string(module.template(), %{a: 1}) ==
                 {:ok, "#{text} 1"}
      end
    end

    test "identical templates in a module share their function" do
      assert ~HBS"{{a}} {{b}}" == ~HBS"{{a}} {{b}}"
    end

    test "a segment too long to be an atom is looked up as a string, as at runtime" do
      long = String.duplicate("é", 300)

      template =
        ~HBS"{{[éééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééé]}}{{a.[éééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééééé]}}"

      assert template.source =~ long

      assert Braces.Handlebars.render_to_string(template, %{long => "x", "a" => %{long => "y"}}) ==
               {:ok, "xy"}

      assert Braces.Handlebars.render_to_string(template, %{}) == {:ok, ""}
    end

    test "path segments compile to atoms, so atom keys need no lookup at render time" do
      {:ok, {_args, body}} =
        Braces.Handlebars.Compiler.compile(Braces.Handlebars.parse!("{{user.first_name}}"))

      assert Macro.to_string(body) =~ ~s([{"user", :user}, {"first_name", :first_name}])
    end

    test "render errors give the template's line with a caret, as the AST's do" do
      template = ~HBS"""
      Hi
        {{#each items}}{{name.first}}{{/each}}
      """

      assert {:error, error} =
               Braces.Handlebars.render(template, %{"items" => [%{}]}, strict: true)

      assert {error.line, error.column} == {2, 19}

      assert error.message ==
               ~s("first" not defined in undefined - 2:19\n\n      {{#each items}}{{name.first}}{{/each}}\n                       ^)
    end

    test "a built-in used in a way that can't render fails compilation at its line" do
      for {template, description, line} <- [
            {"{{#if}}x{{/if}}", "#if requires exactly one argument - 1:0", 0},
            {"a\n{{#with a b}}x{{/with}}", "#with requires exactly one argument - 2:0", 1},
            {"{{#each}}x{{/each}}", "Must pass iterator to #each - 1:0", 0},
            {"{{#each l}}\n {{if a}}{{/each}}", "#if needs a block: {{#if …}}…{{/if}} - 2:1", 1},
            {"{{x (unless a)}}", "#unless needs a block", 0},
            {"{{lookup}}", "Cannot read properties of undefined (reading 'lookupProperty')", 0},
            {"{{* decorate}}", ~s(Missing decorator: "decorate" - 1:0), 0}
          ] do
        code = """
        defmodule Braces.CompiledTest.Broken#{System.unique_integer([:positive])} do
          import Braces.Handlebars, only: :sigils

          def template do
            ~HBS\"\"\"
            #{String.replace(template, "\n", "\n    ")}
            \"\"\"
          end
        end
        """

        error = assert_raise CompileError, fn -> Code.compile_string(code, "email.ex") end
        assert error.line == 6 + line, template
        assert Exception.message(error) =~ "Handlebars template error: " <> description
      end
    end

    test "a compile error shows the template's line with a caret" do
      code = ~S'''
      defmodule Braces.CompiledTest.BrokenCaret do
        import Braces.Handlebars, only: :sigils

        def template do
          ~HBS"""
          <p>{{name}}</p>
            {{#unless a b}}x{{/unless}}
          """
        end
      end
      '''

      error = assert_raise CompileError, fn -> Code.compile_string(code, "email.ex") end
      assert error.line == 7

      assert Exception.message(error) =~
               "#unless requires exactly one argument - 2:2\n\n      {{#unless a b}}x{{/unless}}\n      ^"
    end

    test "a helper or partial that isn't defined is a CompileError, even where it wouldn't render" do
      for {template, message} <- [
            {"{{#if a}}{{shout b}}{{/if}}", ~s(Missing helper: "shout" - 1:9)},
            {"{{#if a}}{{x (shout)}}{{/if}}", ~s(Missing helper: "shout" - 1:13)},
            {"{{y (lookup a 'b')}}", ~s(Missing helper: "y" - 1:0)},
            {"{{a b=(shout)}}", ~s(Missing helper: "shout" - 1:6)},
            {"{{a b=1}}", ~s(Missing helper: "a" - 1:0)},
            {"{{#if a}}\n{{> footer}}{{/if}}", "The partial footer could not be found - 2:0"}
          ] do
        code = "import Braces.Handlebars, only: :sigils\n~HBS\"\"\"\n#{template}\n\"\"\"\n"
        error = assert_raise CompileError, fn -> Code.compile_string(code, "t.ex") end
        assert Exception.message(error) =~ message
      end
    end
  end

  describe "embed_templates" do
    test "defines a function per file, named up to its first dot, that renders to iodata" do
      iodata = welcome(%{first_name: "Ana", items: [%{name: "Tea & cake"}]})
      assert IO.iodata_to_binary(iodata) == "Hi Ana!\n  <li>Tea &amp; cake</li>\n"

      receipt = receipt(%{"paid" => false, "due" => "<today>"}, no_escape: true)
      assert IO.iodata_to_binary(receipt) == "Due <today>\n"

      assert function_exported?(__MODULE__, :welcome, 1)
      assert function_exported?(__MODULE__, :welcome, 2)
      refute function_exported?(__MODULE__, :__handlebars_welcome__, 2)
    end

    test "renders in strict mode unless told otherwise, raising what can't be rendered" do
      error = assert_raise Braces.RenderError, fn -> welcome(%{"items" => []}) end
      assert {error.line, error.column} == {1, 5}

      assert error.message =~
               ~s("first_name" not defined in data - 1:5\n\n    Hi {{first_name}}!\n         ^)

      assert IO.iodata_to_binary(welcome(%{}, strict: false)) == "Hi !\n"
    end

    test "renders as the runtime renderer does" do
      template = Braces.Handlebars.compile!(File.read!("test/fixtures/embed/welcome.hbs"))
      data = %{"first_name" => "<b>", "items" => [%{"name" => "A"}, %{name: 1.0}]}

      assert {:ok, IO.iodata_to_binary(welcome(data))} ==
               Braces.Handlebars.render_to_string(template, data, strict: true)

      assert {:ok, IO.iodata_to_binary(welcome(%{}, strict: false))} ==
               Braces.Handlebars.render_to_string(template, %{})
    end

    test "each file is an external resource, and adding a file recompiles the module" do
      assert Enum.sort(@resources) ==
               Enum.sort([
                 Path.expand("test/fixtures/embed/welcome.hbs"),
                 Path.expand("test/fixtures/embed/receipt.text.hbs")
               ])

      refute __mix_recompile__?()
    end

    @tag :tmp_dir
    test "a new or removed file means recompiling", %{tmp_dir: dir} do
      File.write!(Path.join(dir, "a.hbs"), "a")
      module = compile_embed(dir)
      refute module.__mix_recompile__?()

      File.write!(Path.join(dir, "b.hbs"), "b")
      assert module.__mix_recompile__?()

      File.rm!(Path.join(dir, "b.hbs"))
      refute module.__mix_recompile__?()
      File.rm!(Path.join(dir, "a.hbs"))
      assert module.__mix_recompile__?()
    end

    @tag :tmp_dir
    test "a broken file fails compilation at its line, with a caret", %{tmp_dir: dir} do
      path = Path.join(dir, "broken.hbs")
      File.write!(path, "Hi {{name}}\n{{#each items}}\n  {{#if}}x{{/if}}\n{{/each}}\n")

      error = assert_raise CompileError, fn -> compile_embed(dir) end
      assert error.file == path
      assert error.line == 3

      assert Exception.message(error) =~
               "Handlebars template error: #if requires exactly one argument - 3:2\n\n      {{#if}}x{{/if}}\n      ^"

      File.write!(path, "Hi\n\n{{#if a}}{{/each}}")
      error = assert_raise CompileError, fn -> compile_embed(dir) end
      assert {error.file, error.line} == {path, 3}
      assert Exception.message(error) =~ "if doesn't match each - 3:3"
    end

    @tag :tmp_dir
    test "file names must make distinct function names", %{tmp_dir: dir} do
      File.write!(Path.join(dir, "welcome.html.hbs"), "a")
      File.write!(Path.join(dir, "welcome.text.hbs"), "b")

      assert_raise ArgumentError, ~r/more than one file is named welcome/, fn ->
        compile_embed(dir)
      end

      File.rm!(Path.join(dir, "welcome.text.hbs"))
      File.write!(Path.join(dir, "my-email.hbs"), "b")

      assert_raise ArgumentError, ~r/my-email.hbs doesn't name a function/, fn ->
        compile_embed(dir)
      end
    end
  end

  defp compile_embed(dir) do
    module = Module.concat(__MODULE__, "Embed#{System.unique_integer([:positive])}")

    Code.compile_quoted(
      quote do
        defmodule unquote(module) do
          use Braces.Handlebars
          embed_templates "*.hbs", root: unquote(dir)
        end
      end
    )

    module
  end
end
