# Uploads this library and every dependency in mix.lock to the Artifactory Hex repo.
#
# Run after `mix deps.get` and `mix hex.build`. Packages that are already in the
# repo are skipped. Set DRY_RUN=1 to list what would be uploaded without
# contacting Artifactory.
defmodule Upload do
  @repo "https://tylertech.jfrog.io/artifactory/datainsights-hex-local/tarballs"

  def run do
    packages = dependencies() ++ [library()]

    # Check every file up front so a missing one doesn't leave a partial upload.
    case Enum.reject(packages, &File.exists?/1) do
      [] -> Enum.each(packages, &upload/1)
      missing -> raise "Missing package tarballs: #{Enum.join(missing, ", ")}"
    end
  end

  # The original tarballs that `mix deps.get` downloaded into the Hex cache.
  defp dependencies do
    hex_home = System.get_env("HEX_HOME") || Path.expand("~/.hex")
    # mix.lock quotes its keys, which warns unless warnings are turned off.
    {lock, _} =
      "mix.lock"
      |> File.read!()
      |> Code.string_to_quoted!(emit_warnings: false)
      |> Code.eval_quoted()

    Enum.map(lock, fn
      {_app, {:hex, name, version, _, _, _, repo, _}} ->
        Path.join([hex_home, "packages", repo, "#{name}-#{version}.tar"])

      {app, _} ->
        raise "#{app} is not a Hex dependency, so it can't go in a Hex repo"
    end)
  end

  # The tarball that `mix hex.build` wrote for this library.
  defp library do
    version = "VERSION" |> File.read!() |> String.trim()
    "elixir_metrics-#{version}.tar"
  end

  defp upload(path) do
    url = "#{@repo}/#{Path.basename(path)}"

    cond do
      System.get_env("DRY_RUN") ->
        IO.puts("Would upload #{path} --> #{url}")

      exists?(url) ->
        IO.puts("#{Path.basename(path)} already exists, skipping")

      true ->
        IO.puts("Uploading #{path} --> #{url}")

        case curl(["--fail", "--upload-file", path, url]) do
          {_, 0} -> :ok
          {out, status} -> raise "Upload failed (curl exit #{status}): #{out}"
        end
    end
  end

  defp exists?(url) do
    case curl(["--head", "--output", "/dev/null", "--write-out", "%{http_code}", url]) do
      {"200", 0} -> true
      {"404", 0} -> false
      {out, status} -> raise "Could not check #{url} (curl exit #{status}): #{out}"
    end
  end

  defp curl(args) do
    user = System.fetch_env!("TYLER_ARTIFACTORY_USERNAME")
    token = System.fetch_env!("TYLER_ARTIFACTORY_TOKEN")
    auth = ["--silent", "--show-error", "--location", "--user", "#{user}:#{token}"]

    System.cmd("curl", auth ++ args, stderr_to_stdout: true)
  end
end

Upload.run()
