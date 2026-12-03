import Config

if config_env() == :test do
  config :phoenix_template, :template_engines, hbs: Handlebars.Phoenix.Engine
end
