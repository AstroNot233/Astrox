{ ... }: {
  services.xserver = {
    videoDrivers = [ "nvidia" ];
    xkb = {
      extraLayouts.colemak-dvp = {
        description = "English (Colemak, Dvorak programmer digits)";
        languages = [ "eng" ];
        symbolsFile = ./xkb-symbols/colemak-dvp;
      };
      layout = "colemak-dvp";
      variant = "";
      options = "";
    };
  };
}
