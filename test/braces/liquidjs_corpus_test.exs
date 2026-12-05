defmodule Braces.LiquidJSCorpusTest do
  @moduledoc """
  The templates LiquidJS 10.31.0's own tests render with its default options, from
  test/fixtures/liquidjs (see scripts/extract_liquidjs_corpus.sh), rendered by Braces and by
  LiquidJS. See `Braces.ReferenceCorpus`.
  """
  use Braces.ReferenceCorpus,
    fixtures: "test/fixtures/liquidjs",
    reference: Braces.LiquidJS,
    render: &Braces.Liquid.render_to_string(&1, &2, escape: false)
end
