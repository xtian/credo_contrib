defmodule CredoContrib do
  @moduledoc """
  Credo plugin that registers the default `CredoContrib` checks.
  """

  alias Credo.Plugin

  @config_path Path.join([__DIR__, "..", "priv", ".credo.exs"])
  @external_resource @config_path
  @config_file File.read!(@config_path)

  @doc false
  def init(exec) do
    Plugin.register_default_config(exec, @config_file)
  end
end
