{ ... }:
{
  # AeroSpace — i3-like tiling window manager for macOS.
  # Installed from nixpkgs and run as a launchd agent by this module.
  # Config below is written to a nix-store aerospace.toml and passed via
  # --config-path, so it is fully declarative. Edit here, not ~/.aerospace.toml.
  #
  # NOTE: because the app lives in the nix store, macOS may ask you to
  # re-grant Accessibility permission after an AeroSpace version bump.
  services.aerospace = {
    enable = true;

    settings = {
      # launchd already starts it; keep AeroSpace's own autostart off.
      start-at-login = false;

      # Notify sketchybar whenever the focused workspace changes, so the
      # workspaces indicator can re-highlight. Full paths because this runs
      # under launchd with a minimal PATH.
      exec-on-workspace-change = [
        "/bin/bash"
        "-c"
        "/opt/homebrew/bin/sketchybar --trigger aerospace_workspace_change FOCUSED_WORKSPACE=$AEROSPACE_FOCUSED_WORKSPACE"
      ];

      default-root-container-layout = "tiles";
      # Force a single left-to-right strip: every window becomes a column
      # in one horizontal row (use alt-shift-f to flatten any nesting).
      default-root-container-orientation = "horizontal";

      gaps = {
        inner.horizontal = 8;
        inner.vertical = 8;
        outer.left = 8;
        outer.right = 8;
        outer.top = 8; # sketchybar floats above windows; no reserved space needed
        outer.bottom = 8;
      };

      mode.main.binding = {
        # focus
        alt-h = "focus left";
        alt-j = "focus down";
        alt-k = "focus up";
        alt-l = "focus right";

        # move windows
        alt-shift-h = "move left";
        alt-shift-j = "move down";
        alt-shift-k = "move up";
        alt-shift-l = "move right";

        # layout
        alt-minus = "layout tiles horizontal vertical";
        alt-comma = "layout accordion horizontal vertical";
        alt-f = "fullscreen";
        alt-shift-f = "flatten-workspace-tree"; # collapse nesting into one strip

        # workspaces
        alt-1 = "workspace 1";
        alt-2 = "workspace 2";
        alt-3 = "workspace 3";
        alt-4 = "workspace 4";
        alt-5 = "workspace 5";
        alt-6 = "workspace 6";
        alt-7 = "workspace 7";
        alt-8 = "workspace 8";
        alt-9 = "workspace 9";

        alt-shift-1 = "move-node-to-workspace 1";
        alt-shift-2 = "move-node-to-workspace 2";
        alt-shift-3 = "move-node-to-workspace 3";
        alt-shift-4 = "move-node-to-workspace 4";
        alt-shift-5 = "move-node-to-workspace 5";
        alt-shift-6 = "move-node-to-workspace 6";
        alt-shift-7 = "move-node-to-workspace 7";
        alt-shift-8 = "move-node-to-workspace 8";
        alt-shift-9 = "move-node-to-workspace 9";

        alt-tab = "workspace-back-and-forth";

        alt-shift-right = "workspace --wrap-around next";
        alt-shift-left = "workspace --wrap-around prev";

        # quit focused app — consistent with alt-shift-* action prefix
        alt-shift-q = "exec-and-forget /usr/bin/osascript -e 'tell application (path to frontmost application as text) to quit'";
      };
    };
  };
}
