{ lib, pkgs, ... }:
let
  herdrApp = pkgs.llm-agents.herdr-app;

  # Herdr's shipped sidebar mod with our changes. Derived from the app's own source, so a
  # Herdr update carries the changes forward; the patch failing means upstream moved the
  # code it edits and the changes need another look.
  sidebar =
    pkgs.runCommand "herdr-app-sidebar"
      {
        nativeBuildInputs = [
          pkgs.jq
          pkgs.patch
        ];
      }
      ''
        cp -r ${herdrApp.src}/defaults/mods/sheet-side sheet-side
        chmod -R u+w sheet-side
        patch -p1 -F0 --no-backup-if-mismatch -i ${../../../patches/herdr-app-sidebar.patch}

        # Mark it as a clone, as mod.clone would, so Herdr never treats it as a shipped mod.
        jq --arg version ${lib.escapeShellArg herdrApp.version} \
          '.cloned_from = { name: "sheet-side", version: $version }' \
          sheet-side/mod.json > mod.json
        mv mod.json sheet-side/mod.json

        mkdir -p $out
        cp -r sheet-side/. $out/
      '';

  # A personal layout: Herdr's `main` pointed at the clone. The Helpers option goes with the
  # agent folds it used to control.
  layout =
    pkgs.runCommand "herdr-app-layout"
      {
        nativeBuildInputs = [ pkgs.jq ];
      }
      ''
        jq --arg version ${lib.escapeShellArg herdrApp.version} '
          walk(if type == "object" then (if .mod == "sheet-side" then .mod = "sheet-side-custom" else . end) else . end)
          | del(.options.helpers)
          | .cloned_from = { name: "main", version: $version }
        ' ${herdrApp.src}/defaults/layouts/main.json > $out
      '';
in
{
  home.packages = [ herdrApp ];

  programs.herdr = {
    enable = true;
    package = pkgs.llm-agents.herdr;
  };

  # Not a plain symlink: Herdr refuses a mod whose files resolve outside its folder, and it
  # writes jsconfig.json and gpui-kit.d.ts into it. Copied on every activation.
  home.activation.herdrSidebar = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run mkdir -p $HOME/.config/herdr-app/mods $HOME/.config/herdr-app/layouts
    run rm -rf $HOME/.config/herdr-app/mods/sheet-side-custom
    run cp -r ${sidebar} $HOME/.config/herdr-app/mods/sheet-side-custom
    run chmod -R u+w $HOME/.config/herdr-app/mods/sheet-side-custom

    # Seeded once: Herdr writes saved Show/Hide clicks back into a personal layout.
    if [ ! -e $HOME/.config/herdr-app/layouts/main-custom.json ]; then
      run install -Dm644 ${layout} $HOME/.config/herdr-app/layouts/main-custom.json
    fi
  '';
}
