let
  region = "sfo3";
  imageName = "nixos-relay";
in
{
  variable.passphrase = {
    type = "string";
    sensitive = true;
  };

  terraform = {
    required_providers.digitalocean.source = "digitalocean/digitalocean";

    # In JSON, these encryption references must be bare strings, not "${...}".
    encryption = {
      key_provider.pbkdf2.main.passphrase = "\${var.passphrase}";
      method.aes_gcm.main.keys = "key_provider.pbkdf2.main";
      state = {
        method = "method.aes_gcm.main";
        enforced = true;
      };
      plan = {
        method = "method.aes_gcm.main";
        enforced = true;
      };
    };
  };

  data.digitalocean_image.relay.name = imageName;

  resource.digitalocean_ssh_key.andy = {
    name = "andy";
    public_key = builtins.readFile ../keys/andy-ed25519.pub;
  };

  resource.digitalocean_droplet.relay = {
    name = "relay";
    inherit region;
    size = "s-1vcpu-1gb";
    image = "\${data.digitalocean_image.relay.id}";
    ssh_keys = [ "\${digitalocean_ssh_key.andy.fingerprint}" ];
  };

  output.ipv4.value = "\${digitalocean_droplet.relay.ipv4_address}";
}
