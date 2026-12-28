{
  proxied = (import ./arrs.nix) // {
    # relay :443 → nginx → service
    filebrowser = {
      sub = "upload";
      port = 8772;
      public = false;
    };
    meshcentral = {
      sub = "mesh";
      port = 1025;
      public = false;
    };
  };
  direct = {
    # relay :port → service
    mps = {
      sub = true;
      port = 4433;
    };
    plex = {
      sub = true;
      port = 32400;
    };
    # https = {
    #   sub = false;
    #   port = 443;
    # };
  };
}
