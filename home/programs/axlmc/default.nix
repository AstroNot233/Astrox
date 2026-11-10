{ lib, pkgs, ... }:
let
  jres = with pkgs; [
    temurin-jre-bin-8
    temurin-jre-bin-11
    temurin-jre-bin-17
    temurin-jre-bin-21
    temurin-jre-bin-25
  ];
  gameLibraries = with pkgs; [
    libglvnd
    libxkbcommon
    wayland
  ];
  toJreEntry = jre: {
    path = "${jre}/bin/java";
    full_version = jre.version;
    major_version = lib.toInt (lib.versions.major jre.version);
    distribution = jre.pname or null;
    architecture = "amd64";
  };
  toJreEntries = builtins.map toJreEntry;
in
{
  programs.axolotl-launcher = {
    enable = true;
    settings = {
      bootstrap = {
        custom_dir = "/opt/AxlMc";
      };
      log_share = {
        ai_source = "custom";
        auto_upload = false;
      };
      java = {
        runtimes = toJreEntries jres;
        defaults = toJreEntries jres;
      };
      appearance = {
        locale = "zh-CN";
      };
    };
    launchEnv = {
      __EGL_EXTERNAL_PLATFORM_CONFIG_DIRS = "/run/opengl-driver/share/egl/egl_external_platform.d";
      LD_LIBRARY_PATH = "${lib.makeLibraryPath gameLibraries}:/run/opengl-driver/lib";
    };
  };
}
