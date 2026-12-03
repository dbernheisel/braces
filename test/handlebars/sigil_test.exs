defmodule Handlebars.SigilTest do
  use ExUnit.Case, async: true

  import Handlebars.Sigil

  doctest Handlebars.Sigil

  test "gives the template's source and AST" do
    template = ~HANDLEBARS"""
    Hi {{first_name}}
    """

    assert to_string(template) == "Hi {{first_name}}\n"
    assert template.ast == Handlebars.parse!("Hi {{first_name}}\n")
  end

  test "a template that doesn't parse fails compilation at its line in the file" do
    code = ~S'''
    defmodule Handlebars.SigilTest.Broken do
      import Handlebars.Sigil

      def template do
        ~HANDLEBARS"""
        {{#if member}}
          Welcome back
        {{/unless}}
        """
      end
    end
    '''

    error = assert_raise CompileError, fn -> Code.compile_string(code, "email.ex") end
    assert error.file =~ "email.ex"
    assert error.line == 6

    assert Exception.message(error) =~
             "Handlebars template error: if doesn't match unless - 1:3\n\n    {{#if member}}\n       ^"
  end

  test "a syntax error inside a block fails compilation at the error's line" do
    code = ~S'''
    defmodule Handlebars.SigilTest.BrokenInBlock do
      import Handlebars.Sigil

      def template do
        ~HANDLEBARS"""
        {{#each items}}
          <p>{{name}}</p>
          {{foo bar=}}
        {{/each}}
        """
      end
    end
    '''

    error = assert_raise CompileError, fn -> Code.compile_string(code, "email.ex") end
    assert error.line == 8
    assert Exception.message(error) =~ "line 3, column 2"
    assert Exception.message(error) =~ "\n\n      {{foo bar=}}\n      ^"
  end
end
