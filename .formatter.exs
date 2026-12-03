# Used by "mix format"
locals_without_parens = [embed_templates: 1, embed_templates: 2]

[
  inputs: ["{mix,.formatter}.exs", "{config,lib,test}/**/*.{ex,exs}"],
  locals_without_parens:
    locals_without_parens ++ [attr: 2, attr: 3, slot: 1, slot: 2, slot: 3],
  export: [locals_without_parens: locals_without_parens]
]
