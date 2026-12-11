{
  description = "home-assistant config development environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/master";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        # `nix develop`, or automatically through direnv (`.envrc`)
        devShells.default = pkgs.mkShell {
          buildInputs = [
            # `ha` (tools/hatool.py) talks to HA's REST and websocket APIs; the
            # suite in tools/ runs against the live instance. Playwright renders
            # the dashboard headlessly through the system Chrome.
            (pkgs.python3.withPackages (ps: [
              ps.websockets
              ps.pytest
              ps.pyyaml
              ps.playwright
            ]))
            # The HA token is read from 1Password; the CLI itself comes from the
            # 1Password app's own install, which it must match to unlock.
            pkgs.rsync

            # Git hooks (.lefthook.toml), installed on shell entry, and what they run.
            pkgs.lefthook
            pkgs.yamlfmt
            pkgs.nixfmt
            pkgs.ruff
            pkgs.gitleaks
          ];

          shellHook = ''
            # Find the checkout the shell was entered from, and put its tools on
            # PATH so `ha deploy` works from anywhere inside it.
            _ha_root="$PWD"
            while [ "$_ha_root" != "/" ] && [ ! -f "$_ha_root/flake.nix" ]; do
              _ha_root="$(dirname "$_ha_root")"
            done
            if [ -f "$_ha_root/flake.nix" ]; then
              export PATH="$_ha_root/tools:$PATH"
              # Idempotent; keeps .git/hooks pointing at this shell's lefthook.
              ( cd "$_ha_root" && lefthook install >/dev/null )
            fi
            unset _ha_root
          '';
        };
      }
    );
}
