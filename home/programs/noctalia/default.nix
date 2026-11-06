{ assets, ... }: {
  programs.noctalia = {
    enable = true;
    systemd.enable = true;
    settings = import ./settings.nix { inherit assets; };
    checkConfig = true;
  };

  # A plugin dropped into the data directory is picked up by Noctalia itself.
  home.file = {
    ".local/share/noctalia/plugins/kbdstat-heatmap/plugin.toml".source = ./plugins/kbdstat-heatmap/plugin.toml;
    ".local/share/noctalia/plugins/kbdstat-heatmap/heatmap.luau".source = ./plugins/kbdstat-heatmap/heatmap.luau;
    ".local/share/noctalia/plugins/kbdstat-heatmap/keys.luau".source = ./plugins/kbdstat-heatmap/keys.luau;
    ".local/share/noctalia/plugins/kbdstat-heatmap/chord.luau".source = ./plugins/kbdstat-heatmap/chord.luau;
    ".local/share/noctalia/plugins/kbdstat-heatmap/keyicons.luau".source = ./plugins/kbdstat-heatmap/keyicons.luau;
    ".local/share/noctalia/plugins/kbdstat-heatmap/shortcut.luau".source = ./plugins/kbdstat-heatmap/shortcut.luau;
  };
}
