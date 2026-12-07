# Rewrites test/fixtures/{liquidjs,jinja}/pending.json: the corpus cases Braces doesn't yet
# render as the reference engine does. Run with MIX_ENV=test mix run scripts/update_pending.exs.
corpora = [
  {"test/fixtures/liquidjs", Braces.LiquidJS, &Braces.ReferenceCorpus.render_liquid/3},
  {"test/fixtures/jinja", Braces.JinjaPy, &Braces.ReferenceCorpus.render_jinja/3}
]

for {fixtures, reference, render} <- corpora do
  cases = Braces.ReferenceCorpus.cases(fixtures)
  expected = Braces.ReferenceCorpus.render_reference(reference, cases)

  pending =
    for {c, expected} <- Enum.zip(cases, expected),
        not Braces.ReferenceCorpus.same?(c, expected, Braces.ReferenceCorpus.render(render, c)),
        do: %{"key" => c["key"], "name" => c["name"]}

  File.write!(
    Path.join(fixtures, "pending.json"),
    if(pending == [],
      do: "[]\n",
      else: "[\n" <> Enum.map_join(pending, ",\n", &JSON.encode!/1) <> "\n]\n"
    )
  )

  IO.puts("#{fixtures}: #{length(cases) - length(pending)} of #{length(cases)} render the same")
end
