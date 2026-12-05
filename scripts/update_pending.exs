# Rewrites test/fixtures/{liquidjs,jinja}/pending.json: the corpus cases Braces doesn't yet
# render as the reference engine does. Run with MIX_ENV=test mix run scripts/update_pending.exs.
corpora = [
  {"test/fixtures/liquidjs", Braces.LiquidJS, &Braces.Liquid.render_to_string(&1, &2, escape: false)},
  {"test/fixtures/jinja", Braces.JinjaPy,
   fn template, data ->
     with {:ok, template} <- Braces.Jinja.compile(template, escape: false),
          do: Braces.Jinja.render_to_string(template, data)
   end}
]

for {fixtures, reference, render} <- corpora do
  cases = Braces.ReferenceCorpus.cases(fixtures)
  expected = reference.render_many(Enum.map(cases, &{&1["template"], &1["data"]}))

  pending =
    for {c, expected} <- Enum.zip(cases, expected),
        # A random item of sample has no one right answer, so it stays pending.
        c["name"] =~ "sample should return one item" or
          not Braces.ReferenceCorpus.same?(expected, Braces.ReferenceCorpus.render(render, c)),
        do: %{"key" => c["key"], "name" => c["name"]}

  File.write!(
    Path.join(fixtures, "pending.json"),
    "[\n" <> Enum.map_join(pending, ",\n", &JSON.encode!/1) <> "\n]\n"
  )

  IO.puts("#{fixtures}: #{length(cases) - length(pending)} of #{length(cases)} render the same")
end
