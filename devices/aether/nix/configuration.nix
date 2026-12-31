{
  config,
  pkgs,
  lib,
  ...
}:

{
  imports = [
    ./dns.nix
    ./firewall.nix
    ./hardware.nix
    ./platform
    ./stacks
    ./tailscale.nix
  ];

  virtualisation.podman = {
    enable = true;
    defaultNetwork.settings.dns_enabled = true;
    dockerSocket.enable = true;
    autoPrune = {
      enable = true;
      dates = "weekly";
      flags = [ "--all" ];
    };
  };
  virtualisation.oci-containers.backend = "podman";

  systemd.services = lib.mapAttrs' (
    name: container:
    lib.nameValuePair "podman-${name}" {
      preStart = lib.concatMapStringsSep "\n" (
        volume:
        let
          host = lib.head (lib.splitString ":" volume);
        in
        lib.optionalString (lib.hasPrefix "/" host)
          "[ -e ${lib.escapeShellArg host} ] || mkdir -p ${lib.escapeShellArg host}"
      ) container.volumes;
    }
  ) config.virtualisation.oci-containers.containers
  // {
    tailscaled.serviceConfig.RuntimeDirectoryPreserve = "yes";

    "podman-tailscale".serviceConfig.RuntimeDirectory = lib.mkForce "podman-tailscale";


    openrgb-ram = {
      description = "switch off the Corsair DIMM RGB";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        ${pkgs.openrgb}/bin/openrgb --noautoconnect -d 0 -m Direct -c 000000 || true
        ${pkgs.openrgb}/bin/openrgb --noautoconnect -d 1 -m Direct -c 000000 || true
      '';
    };
  };

  networking.hostName = "aether";
  time.timeZone = "Asia/Kolkata";

  systemd.network.links."10-lan" = {
    matchConfig.MACAddress = "30:56:0f:85:2e:07";
    linkConfig.Name = "lan0";
  };

  networking.useDHCP = false;
  networking.interfaces.lan0.useDHCP = false;
  networking.interfaces.lan0.ipv4.addresses = [
    {
      address = "192.168.0.179";
      prefixLength = 24;
    }
  ];
  networking.defaultGateway = "192.168.0.1";
  networking.nameservers = [
    "1.1.1.1"
    "1.0.0.1"
  ];

  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNS = [ "127.0.0.1" ];
      DNSOverTLS = "no";
      DNSSEC = "no";
      Domains = [ "~." ];
    };
  };

  services.dnscrypt-proxy = {
    enable = true;
    upstreamDefaults = false;
    settings = {
      listen_addresses = [ "127.0.0.1:5300" ];
      ipv4_servers = true;
      ipv6_servers = true;
      dnscrypt_servers = true;
      doh_servers = false;
      odoh_servers = false;
      require_dnssec = true;
      cache = true;
      ignore_system_dns = true;
      timeout = 2000;
      bootstrap_resolvers = [
        "[2606:4700:4700::1111]:53"
        "1.1.1.1:53"
      ];
      server_names = [
        "dnscry.pt-mumbai02-ipv4"
        "dnscry.pt-mumbai02-ipv6"
        "quad9-dnscrypt-ip4-nofilter-pri"
        "quad9-dnscrypt-ip6-nofilter-pri"
      ];
      sources.public-resolvers = {
        urls = [
          "https://raw.githubusercontent.com/DNSCrypt/dnscrypt-resolvers/master/v3/public-resolvers.md"
          "https://download.dnscrypt.info/resolvers-list/v3/public-resolvers.md"
        ];
        cache_file = "/var/cache/dnscrypt-proxy/public-resolvers.md";
        minisign_key = "RWQf6LRCGA9i53mlYecO4IzT51TGPpvWucNSCh1CBM0QTaLn73Y7GFO3";
        refresh_delay = 72;
      };
    };
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  boot.kernelModules = [
    "tun"
    "i2c-dev"
    "i2c-piix4"
  ];
  boot.kernelParams = [
    "acpi_enforce_resources=lax"
    "slab_nomerge"
    "page_alloc.shuffle=1"
    "randomize_kstack_offset=on"
    "init_on_alloc=1"
    "vsyscall=none"
  ];

  boot.supportedFilesystems = [ "xfs" ];

  programs.fish.enable = true;

  environment.systemPackages = [
    pkgs.openrgb
    pkgs.fastfetch
    pkgs.smartmontools
  ];

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
    systemd-boot.memtest86.enable = true;
    systemd-boot.configurationLimit = 5;
  };

  users.users.karthihegde = {
    isNormalUser = true;
    shell = pkgs.fish;
    extraGroups = [
      "wheel"
      "podman"
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB4UMMZhJYCmiia27CNCbbu35L36rzqRWfadiH2kliMc"
    ];
  };

  services.openssh.enable = true;
  security.sudo.wheelNeedsPassword = false;
  security.sudo.extraConfig = "Defaults use_pty";

  services.openssh.settings = {
    AllowAgentForwarding = false;
    PermitTunnel = "no";
    ClientAliveInterval = 300;
    ClientAliveCountMax = 2;
    X11Forwarding = false;
    AllowTcpForwarding = "no";
    MaxStartups = "10:30:60";
  };

  boot.kernel.sysctl = {
    "kernel.kptr_restrict" = 2;
    "kernel.dmesg_restrict" = 1;
    "kernel.yama.ptrace_scope" = 1;
    "kernel.perf_event_paranoid" = 3;
    "kernel.kexec_load_disabled" = 1;
    "kernel.unprivileged_bpf_disabled" = 1;
    "net.ipv4.conf.all.accept_redirects" = 0;
    "net.ipv4.conf.all.send_redirects" = 0;
    "net.ipv4.conf.all.accept_source_route" = 0;
    "net.ipv4.conf.default.accept_source_route" = 0;
    "net.ipv4.icmp_echo_ignore_broadcasts" = 1;
    "net.ipv4.tcp_syncookies" = 1;
    "net.ipv4.tcp_rfc1337" = 1;
    "net.ipv4.conf.default.accept_redirects" = 0;
    "net.ipv4.conf.default.secure_redirects" = 0;
    "net.ipv4.conf.all.log_martians" = 1;
    "net.ipv6.conf.all.accept_redirects" = 0;
    "net.ipv6.conf.default.accept_redirects" = 0;
    "net.ipv6.conf.all.accept_source_route" = 0;
    "net.ipv6.conf.default.accept_source_route" = 0;
    "vm.overcommit_memory" = 1;
  };

  security.lockKernelModules = true;
  security.protectKernelImage = true;

  boot.blacklistedKernelModules = [
    "dccp"
    "sctp"
    "rds"
    "tipc"
    "firewire-core"
    "firewire-ohci"
    "firewire-sbp2"
  ];

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    trusted-users = [ "root" ];
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
  nix.optimise.automatic = true;

  networking.firewall.enable = true;

  fileSystems."/var/lib/stacks" = {
    device = "/dev/disk/by-uuid/fa207171-ce84-40fc-b066-19f2736aca45";
    fsType = "btrfs";
    options = [
      "subvol=@stacks"
      "compress=zstd"
      "noatime"
    ];
  };

  fileSystems."/var/lib/stacks/mediastack/data" = {
    device = "/dev/disk/by-uuid/c336e684-5761-4a8c-a7b4-c54d35099fb1";
    fsType = "xfs";
    options = [ "noatime" ];
  };

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 8192;
    }
  ];

  sops = {
    useSystemdActivation = true;
    age.keyFile = "/var/lib/sops-nix/key.txt";
    validateSopsFiles = false;
    secrets = lib.genAttrs [
      "caddy"
      "cartero"
      "grafana"
      "homepage"
      "media"
      "obsidian"
      "postgres"
      "searchxng"
      "shiori"
      "tangled"
      "tangled-knot"
    ] (name: {
      sopsFile = ./secrets/${name}.env;
      format = "dotenv";
      mode = "0400";
    });
  };

  environment.etc."stacks/README".text = ''
    /var/lib/stacks/<stack>/  persistent data, one dir per stack
    secrets come from sops: devices/aether/nix/secrets/<stack>.env -> /run/secrets/<stack>
  '';

  services.journald.extraConfig = "SystemMaxUse=1G";

  system.stateVersion = "26.05";
}
