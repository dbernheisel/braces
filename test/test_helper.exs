solid = Application.spec(:solid, :vsn)
exclude = if solid && Version.match?(to_string(solid), "< 1.5.0"), do: [solid: "1.5"], else: []
ExUnit.start(exclude: exclude, capture_log: true)
