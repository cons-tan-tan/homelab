{ ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      app = ../../kubernetes/apps/rustxng;
      settings = builtins.fromTOML (builtins.readFile (app + "/settings.toml"));
      allowed = settings.search.engine_allowlist;
    in
    {
      checks.rustxng =
        assert settings.outgoing.identified_ua;
        assert allowed != [ ] && builtins.all (engine: builtins.elem engine.name allowed) settings.engines;
        pkgs.runCommand "rustxng-check" { } ''
          ${pkgs.lib.getExe pkgs.kustomize} build ${app} > "$out"
        '';
    };
}
