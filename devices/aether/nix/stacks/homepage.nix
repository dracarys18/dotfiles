{ config, pkgs, ... }:

let
  d = "/var/lib/stacks/homepage";
  cfg = ./homepage;

  yaml = pkgs.formats.yaml { };

  settings = {
    theme = "dark";
    color = "zinc";
    headerStyle = "clean";
    cardStyle = "hairline";
    blockStyle = "refined";
    useEqualHeights = true;
    maxGroupColumns = 5;
    providers = {
      openweathermap = "openweathermapapikey";
      weatherapi = "weatherapiapikey";
    };
    layout = {
      Tools.style = "row";
      Tools.columns = 5;
    };
    statusStyle = "dot";
  };

  widgets = [
    {
      resources = {
        label = "cpu / memory";
        cpu = true;
        memory = true;
        uptime = true;
        expanded = true;
        refresh = 5000;
      };
    }
    {
      resources = {
        label = "root (nvme)";
        disk = "/disks/root";
        expanded = true;
        refresh = 5000;
      };
    }
    {
      resources = {
        label = "stacks (ssd)";
        disk = "/disks/ssd";
        expanded = true;
        refresh = 5000;
      };
    }
    {
      resources = {
        label = "media (hdd)";
        disk = "/disks/media";
        expanded = true;
        refresh = 5000;
      };
    }
  ];

  customCss = ''
    html.dark {
      --bg-color: 0 0 0;
    }

    html.dark .service-card {
      background-color: rgb(255 255 255 / 4%);
      border-radius: 10px;
    }

    html.dark .service-card:hover {
      background-color: rgb(255 255 255 / 8%);
    }

    html.dark input {
      background-color: rgb(255 255 255 / 4%);
      border: 1px solid rgb(255 255 255 / 8%);
      border-radius: 10px;
    }

    html.dark input:focus {
      border-color: rgb(255 255 255 / 20%);
    }

    html.dark .service-group-name {
      color: rgb(255 255 255 / 55%);
      letter-spacing: 0.04em;
    }

    /* Homepage draws uptime as a usage bar from seconds-of-minute; hide it, keep the text */
    div.flex:has(> .information-widget-resource:nth-child(3)) > .information-widget-resource:last-child .resource-usage {
      display: none;
    }
  '';
in
{
  services.caddy.virtualHosts."home.${config.homelab.domain}".extraConfig = "import proxy 3669";

  systemd.tmpfiles.rules = [
    "d ${d} 0755 root root -"
    "d ${d}/logs 0755 1000 1000 -"
  ];

  virtualisation.oci-containers.containers.homepage = {
    image = "ghcr.io/gethomepage/homepage@sha256:4a82cc6e2cd63d709039a9ea8827274751a1bb04575ef354b8f7295c1d5403b3";
    environment = {
      HOMEPAGE_ALLOWED_HOSTS = "home.${config.homelab.domain}";
      PUID = "1000";
      PGID = "1000";
    };
    environmentFiles = [ config.sops.secrets."homepage".path ];
    volumes = [
      "${cfg}/services.yaml:/app/config/services.yaml:ro"
      "${yaml.generate "settings.yaml" settings}:/app/config/settings.yaml:ro"
      "${yaml.generate "widgets.yaml" widgets}:/app/config/widgets.yaml:ro"
      "${yaml.generate "bookmarks.yaml" [ ]}:/app/config/bookmarks.yaml:ro"
      "${pkgs.writeText "custom.css" customCss}:/app/config/custom.css:ro"
      "${./homepage-cartero.png}:/app/public/images/cartero.png:ro"
      "${d}/logs:/app/config/logs"
      "/:/disks/root:ro"
      "/var/lib/stacks:/disks/ssd:ro"
      "/var/lib/stacks/mediastack/data:/disks/media:ro"
    ];
    ports = [ "127.0.0.1:3669:3000" ];
  };
}
