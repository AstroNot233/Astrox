{ hostPlatform, ... }: {
  nixpkgs = {
    hostPlatform = hostPlatform;
    config = {
      allowUnfree = true;
    };
    overlays = [
      # Vial's AppImage bundles PyQt5; its xcb platform plugin needs libgpg-error,
      # which the FHS environment nixpkgs builds for the AppImage does not carry.
      (final: prev: {
        vial = prev.symlinkJoin {
          name = "Vial-wrapped";
          paths = [ prev.vial ];
          nativeBuildInputs = [ prev.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/Vial \
              --suffix LD_LIBRARY_PATH : ${prev.lib.makeLibraryPath [ prev.libgpg-error ]}
          '';
        };
      })
    ];
  };
}
