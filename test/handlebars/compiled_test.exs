defmodule Handlebars.CompiledTest do
  use ExUnit.Case, async: true
  use Handlebars

  embed_templates "../fixtures/embed/*.hbs"

  @attribute ~HANDLEBARS"{{#each items as |item|}}{{item.name}} {{/each}}"
  @resources @external_resource

  describe "~HANDLEBARS" do
    test "renders with the function compiled from it, as the AST renders" do
      template = ~HANDLEBARS"Hi {{user.name}}{{#if vip}}, welcome back{{/if}}!"
      assert is_function(template.render, 2)

      for data <- [%{user: %{name: "Ana"}, vip: true}, %{"user" => %{"name" => "<Bo>"}}] do
        assert Handlebars.render_to_string(template, data) ==
                 Handlebars.render_to_string(%{template | render: nil}, data)
      end

      assert Handlebars.render_to_string(template, %{user: %{name: "Ana"}, vip: true}) ==
               {:ok, "Hi Ana, welcome back!"}
    end

    test "a template can be kept in a module attribute" do
      assert Handlebars.render_to_string(@attribute, %{items: [%{name: "A"}, %{"name" => "B"}]}) ==
               {:ok, "A B "}
    end

    test "outside a module, the render function is anonymous" do
      {template, _binding} =
        Code.eval_string(~S'import Handlebars.Sigil; ~HANDLEBARS"{{a}}"', [], __ENV__)

      assert {:arity, 2} = Function.info(template.render, :arity)
      assert {:type, :local} = Function.info(template.render, :type)
      assert Handlebars.render_to_string(template, %{a: 1}) == {:ok, "1"}
    end

    test "path segments compile to atoms, so atom keys need no lookup at render time" do
      {:ok, {_args, body}} = Handlebars.Compiler.compile(Handlebars.parse!("{{user.first_name}}"))
      assert Macro.to_string(body) =~ ~s([{"user", :user}, {"first_name", :first_name}])
    end

    test "render errors give the template's line with a caret, as the AST's do" do
      template = ~HANDLEBARS"""
      Hi
        {{#each items}}{{name.first}}{{/each}}
      """

      assert {:error, error} = Handlebars.render(template, %{"items" => [%{}]}, strict: true)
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
            {"{{* decorate}}", ~s(Missing decorator: "decorate" - 1:0), 0},
            {~s({{#*inline "p"}}x{{/inline}}), "Inline partials aren't supported", 0}
          ] do
        code = """
        defmodule Handlebars.CompiledTest.Broken#{System.unique_integer([:positive])} do
          import Handlebars.Sigil

          def template do
            ~HANDLEBARS\"\"\"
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
      defmodule Handlebars.CompiledTest.BrokenCaret do
        import Handlebars.Sigil

        def template do
          ~HANDLEBARS"""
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

    test "a helper that isn't built in, or a partial, still fails only when it renders" do
      template = ~HANDLEBARS"{{#if a}}{{shout b}}{{> footer}}{{/if}}"
      assert Handlebars.render_to_string(template, %{}) == {:ok, ""}

      assert {:error, %Handlebars.RenderError{description: ~s(Missing helper: "shout")}} =
               Handlebars.render(template, %{a: true})
    end
  end

  describe "embed_templates" do
    test "defines a function per file, named up to its first dot" do
      assert {:ok, iodata} = welcome(%{first_name: "Ana", items: [%{name: "Tea & cake"}]})

      assert IO.iodata_to_binary(iodata) == "Hi Ana!\n  <li>Tea &amp; cake</li>\n"
      assert {:ok, receipt} = receipt(%{"paid" => false, "due" => "<today>"}, no_escape: true)
      assert IO.iodata_to_binary(receipt) == "Due <today>\n"

      assert {:error, %Handlebars.RenderError{line: 1, column: 5}} =
               welcome(%{}, strict: true)

      assert function_exported?(__MODULE__, :welcome, 1)
      assert function_exported?(__MODULE__, :welcome, 2)
      refute function_exported?(__MODULE__, :__handlebars_welcome__, 2)
    end

    test "renders as the runtime renderer does" do
      source = File.read!("test/fixtures/embed/welcome.hbs")
      data = %{"first_name" => "<b>", "items" => [%{"name" => "A"}, %{name: 1.0}]}
      assert {:ok, iodata} = welcome(data)

      assert {:ok, IO.iodata_to_binary(iodata)} ==
               Handlebars.render_to_string(Handlebars.compile!(source), data)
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
          use Handlebars
          embed_templates "*.hbs", root: unquote(dir)
        end
      end
    )

    module
  end
end
