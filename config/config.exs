import Config

if config_env() == :test do
  config :elixir, :time_zone_database, Tz.TimeZoneDatabase

  config :phoenix_template, :template_engines,
    hbs: Braces.Handlebars.Phoenix.Engine,
    mustache: Braces.Mustache.Phoenix.Engine,
    jinja: Braces.Jinja.Phoenix.Engine,
    django: Braces.Django.Phoenix.Engine,
    djhtml: Braces.Django.Phoenix.Engine,
    njk: Braces.Nunjucks.Phoenix.Engine,
    twig: Braces.Twig.Phoenix.Engine,
    tera: Braces.Tera.Phoenix.Engine,
    liquid: Braces.Liquid.Phoenix.Engine,
    hubl: Braces.HubL.Phoenix.Engine,
    mailchimp: Braces.Mailchimp.Phoenix.Engine,
    mustachio: Braces.Mustachio.Phoenix.Engine
end
