{ pkgs, ... }: {
  programs.linuxqq-wayland-fix = {
    enable = true;
    qq = pkgs.qq;
  };
}
