{
  config,
  inputs,
  modulesPath,
  ...
}:
{
  imports = [
    "${modulesPath}/profiles/minimal.nix"
    "${modulesPath}/virtualisation/digital-ocean-image.nix"
    inputs.self.modules.darwin.remote-access
  ];

  system.stateVersion = "26.05";
}
