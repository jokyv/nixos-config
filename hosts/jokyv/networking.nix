{ config, ... }:

{
  networking = {
    hostName = "nixos";
    networkmanager.enable = true;
    nameservers = [
      "1.1.1.1"
      "8.8.8.8"
    ]; # Reliable DNS
    enableIPv6 = true; # Keep IPv6 enabled

    # Keep the NixOS input chain independent of Tailscale's iptables ACCEPT rules.
    nftables.enable = true;
    firewall.interfaces.${config.services.tailscale.interfaceName}.allowedTCPPorts =
      config.services.openssh.ports;
  };

  # Private network access for Herdr remote connections.
  services.tailscale.enable = true;

  # Do not block boot waiting for network; desktop can connect after login.
  # Services that need network should depend on network-online.target explicitly.
  systemd.services.NetworkManager-wait-online.enable = false;
}
