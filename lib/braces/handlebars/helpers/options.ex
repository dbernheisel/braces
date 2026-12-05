defmodule Braces.Handlebars.Helpers.Options do
  @moduledoc """
  The last argument of a custom helper (see `Braces.Handlebars.Helpers`), as Handlebars.js's
  `options`:

    * `name`: the helper's name as the template writes it;
    * `hash`: the `key=value` arguments, with string keys;
    * `data`: the `@` variables, with string keys, such as `"root"` and `"index"`;
    * `this`: the context the helper is called in;
    * `fn` and `inverse`: for a block helper, functions that render the block and its
      `{{else}}` block with a context, giving text; `nil` in `{{helper}}`. Without `{{else}}`,
      `inverse` gives `""`. `Braces.Handlebars.Helpers.render_block/3` adds `@` variables and block
      params;
    * `block_params`: how many block params the block declares (`as |a b|` is 2);
    * `loc`: the tag's position in the template.
  """
  @derive {Inspect, except: [:render]}
  @enforce_keys [:name, :hash, :data, :this, :loc, :render]
  defstruct [:name, :hash, :data, :this, :fn, :inverse, :loc, :render, block_params: 0]

  @type t :: %__MODULE__{
          name: String.t(),
          hash: %{String.t() => term()},
          data: map(),
          this: term(),
          fn: (term() -> String.t()) | nil,
          inverse: (term() -> String.t()) | nil,
          block_params: non_neg_integer(),
          loc: map() | nil,
          render: (atom(), term(), keyword() -> String.t())
        }
end
