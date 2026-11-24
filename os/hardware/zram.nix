{ ... }: {
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    # Half of this machine's 16 GiB. zstd holds roughly three times that in
    # compressed pages, so the other half stays free for page cache and hot
    # anonymous pages; a larger device mostly buys compression CPU time.
    memoryPercent = 50;
    swapDevices = 1;
  };

  # Swap on zram has no seek cost, so the zram-oriented tuning applies:
  # reclaim anonymous pages eagerly and read one page per swap-in fault.
  # https://wiki.archlinux.org/title/Zram#Optimizing_swap_on_zram
  boot.kernel.sysctl = {
    "vm.page-cluster" = 0;
    "vm.swappiness" = 180;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
  };
}
