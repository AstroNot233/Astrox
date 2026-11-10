{ assets, ... }: {
  services.xserver = {
    videoDrivers = [ "nvidia" ];
    xkb = {
      extraLayouts = {
        colemak-programmer = {
          description = "English (Colemak Programmer)";
          languages = [ "eng" ];
          symbolsFile = assets."colemak-programmer.xkb";
        };
      };
      layout = "colemak-programmer";
      variant = "";
      options = "";
    };
  };
}
