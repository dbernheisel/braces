defmodule Braces.JinjaCorpusTest do
  @moduledoc """
  The templates Jinja 3.1.6's own tests render from a string with a default Environment, from
  test/fixtures/jinja (see scripts/extract_jinja_corpus.sh), rendered by Braces and by Jinja.
  See `Braces.ReferenceCorpus`.
  """
  use Braces.ReferenceCorpus,
    fixtures: "test/fixtures/jinja",
    reference: Braces.JinjaPy,
    render: &Braces.ReferenceCorpus.render_jinja/3
end
