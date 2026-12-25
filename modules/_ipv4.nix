{ lib, ... }: rec {
  parseCidr =
    cidr:
    let
      pow = base: exp: if exp == 0 then 1 else base * pow base (exp - 1);

      toOctets =
        address:
        let
          inner =
            acc: rest:
            if lib.length acc < 4 then
              inner (
                [
                  (lib.mod rest 256)
                ]
                ++ acc
              ) (rest / 256)
            else
              acc;
        in
        inner [ ] address;

      fromInt =
        int:
        int
        |> toOctets
        |> map toString
        |> lib.concatStringsSep ".";

      parts = lib.splitString "/" cidr;
      address = builtins.elemAt parts 0;
      prefix = builtins.elemAt parts 1 |> lib.toInt;

      hostBits = 32 - prefix;
      size = pow 2 hostBits;
      octets = address |> lib.splitString "." |> lib.map lib.toInt;

      addressInt = lib.foldl' (acc: elem: elem + (acc * 256)) 0 octets;
      getNetworkInt = size: addressInt: addressInt - (lib.mod addressInt size);
    in
    rec {
      inherit
        address
        prefix
        hostBits
        size
        ;

      network = "${fromInt networkInt}/${toString prefix}";
      networkInt = getNetworkInt size addressInt;

      withPrefix = "${address}/${toString prefix}";

      nthHost =
        n:
        if n <= 0 || n >= (size - 1) then
          throw "given host is ${toString n} but prefix is /${toString prefix} (size ${toString size}); host must be greater than 0 and less than ${toString (size - 1)}"
        else
          parseCidr "${(fromInt (networkInt + n))}/${toString prefix}";

      subnet =
        newBits: subnetIndex:
        let
          newPrefix = prefix + newBits;
          newHostBits = 32 - newPrefix;
          newSize = pow 2 newHostBits;
          max = pow 2 newBits;
        in
        if newBits < 0 || newPrefix > 32 then
          throw "New bits must be between 0 and ${toString hostBits}. Received: ${toString newBits}."
        else if subnetIndex < 0 || subnetIndex >= max then
          throw "Subnet index must be between 0 and ${toString (max - 1)}. Received: ${toString subnetIndex}."
        else
          parseCidr "${fromInt (networkInt + (newSize * subnetIndex))}/${toString newPrefix}";
    };
}
