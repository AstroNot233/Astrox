{ assets, ... }: {
  services.kbdstat = {
    enable = true;
    vendorId = "0xfeed";
    productId = "0x6060";
    layout = assets."colemak.vil";
    plate = assets."plate.json";
  };
}
