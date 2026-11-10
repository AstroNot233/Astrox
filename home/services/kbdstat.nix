{ assets, ... }: {
  services.kbdstat = {
    enable = true;
    vendorId = "0xfeed";
    productId = "0x6060";
    layout = assets."ortho.vil";
    plate = assets."plate.json";
  };
}
