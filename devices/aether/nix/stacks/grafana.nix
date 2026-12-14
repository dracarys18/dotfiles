{
  config,
  lib,
  pkgs,
  ...
}:

let
  domain = config.homelab.domain;

  patchDashboard =
    {
      id,
      rev,
      hash,
      name,
    }:
    pkgs.runCommand "grafana-dashboard-${name}.json" {
      nativeBuildInputs = [ pkgs.jq ];
    } ''
      jq '
        del(.__inputs)
        | .id = null
        | walk(
            if type == "object" then
              if (.datasource? | type) == "string" and (.datasource | test("^\\$\\{DS_")) then
                .datasource = { type: "prometheus", uid: "prometheus" }
              elif (.datasource? | type) == "object"
                and (((.datasource.uid? // "") | test("^\\$\\{DS_"))) then
                .datasource.uid = "prometheus"
              else . end
            else . end
          )
      ' ${pkgs.fetchurl {
        url = "https://grafana.com/api/dashboards/${id}/revisions/${rev}/download";
        inherit hash;
      }} > $out
    '';

  dashboards = pkgs.linkFarm "grafana-dashboards" [
    {
      name = "node-exporter-full.json";
      path = patchDashboard {
        id = "1860";
        rev = "46";
        hash = "sha256-5Y3cXcU11MkB+U2pZIvD49Wue2946Y4YW86LKJlhzqM=";
        name = "node-exporter-full";
      };
    }
    {
      name = "cadvisor.json";
      path = patchDashboard {
        id = "14282";
        rev = "1";
        hash = "sha256-dqhaC4r4rXHCJpASt5y3EZXW00g5fhkQM+MgNcgX1c0=";
        name = "cadvisor";
      };
    }
    {
      name = "blackbox-exporter.json";
      path = patchDashboard {
        id = "7587";
        rev = "3";
        hash = "sha256-zkA7uHjiLdJQd1t6qFIZE+YgF0EXfKlU+npPsd2Jj6w=";
        name = "blackbox-exporter";
      };
    }
    {
      name = "prometheus-overview.json";
      path = patchDashboard {
        id = "3662";
        rev = "2";
        hash = "sha256-+nsi8/dYNvGVGV+ftfO1gSAQbO5GpZwW480T5mHMM4Q=";
        name = "prometheus-overview";
      };
    }
  ];

  probes = {
    http_2xx = [
      "https://fit.${domain}/"
      "https://auth.${domain}/api/health"
      "https://admin.${domain}/health"
      "https://media.${domain}/health"
      "https://keep.${domain}/api/health"
      "https://pdf.${domain}/"
      "https://search.${domain}/healthz"
      "https://news.${domain}/health"
      "https://tangled.${domain}/"
      "https://www.google.com/generate_204"
    ];
    adguard = [ "https://dns.${domain}/control/status" ];
    seerr = [ "https://requests.${domain}/api/v1/status" ];
    homeassistant = [ "https://has.${domain}/manifest.json" ];
    arr = [
      "https://radarr.${domain}/ping"
      "https://sonarr.${domain}/ping"
      "https://prowlarr.${domain}/ping"
    ];
    unauthorized = [ "https://note.${domain}/_up" ];
  };

  probe = module: targets: {
    job_name = "blackbox-${module}";
    metrics_path = "/probe";
    params.module = [ module ];
    static_configs = [ { inherit targets; } ];
    relabel_configs = [
      {
        source_labels = [ "__address__" ];
        target_label = "__param_target";
      }
      {
        source_labels = [ "__param_target" ];
        target_label = "instance";
      }
      {
        target_label = "__address__";
        replacement = "127.0.0.1:9115";
      }
    ];
  };
in
{
  sops.secrets."grafana-env" = {
    sopsFile = ../secrets/grafana.env;
    format = "dotenv";
    mode = "0400";
    restartUnits = [ "grafana.service" ];
  };

  sops.secrets."grafana-secret" = {
    sopsFile = ../secrets/grafana.yaml;
    key = "secret_key";
    owner = "grafana";
    mode = "0400";
    restartUnits = [ "grafana.service" ];
  };

  sops.secrets."grafana-admin" = {
    sopsFile = ../secrets/grafana.yaml;
    key = "admin_password";
    owner = "grafana";
    mode = "0400";
    restartUnits = [ "grafana.service" ];
  };

  sops.secrets."grafana-oidc" = {
    sopsFile = ../secrets/authelia.yaml;
    key = "oidc_grafana_secret";
    owner = "grafana";
    mode = "0400";
    restartUnits = [ "grafana.service" ];
  };

  services.prometheus = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 9090;
    retentionTime = "90d";
    globalConfig.scrape_interval = "30s";
    extraFlags = [ "--storage.tsdb.wal-compression" ];

    scrapeConfigs =
      [
        {
          job_name = "prometheus";
          static_configs = [ { targets = [ "127.0.0.1:9090" ]; } ];
        }
        {
          job_name = "node";
          static_configs = [ { targets = [ "127.0.0.1:9100" ]; } ];
        }
        {
          job_name = "cadvisor";
          static_configs = [ { targets = [ "127.0.0.1:8081" ]; } ];
        }
        (probe "http_2xx" probes.http_2xx)
        (probe "adguard" probes.adguard)
        (probe "seerr" probes.seerr)
        (probe "homeassistant" probes.homeassistant)
        (probe "arr" probes.arr)
        (probe "unauthorized" probes.unauthorized)
        (probe "tcp_connect" [ "127.0.0.1:5432" ])
        (probe "dns_udp" [ "100.113.199.45" ])
      ];
  };

  services.prometheus.exporters.node = {
    enable = true;
    listenAddress = "127.0.0.1";
    enabledCollectors = [
      "systemd"
      "processes"
      "logind"
    ];
  };

  services.prometheus.exporters.blackbox = {
    enable = true;
    listenAddress = "127.0.0.1";
    configFile = ./grafana/blackbox.yml;
  };

  services.cadvisor = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 8081;
    extraOptions = [
      "--docker=unix:///run/podman/podman.sock"
      "--housekeeping_interval=30s"
      "--disable_metrics=advtcp,cpu_topology,sched,percpu,tcp,udp,hugetlb,referenced_memory,resctrl,memory_numa"
    ];
  };

  services.grafana = {
    enable = true;

    settings = {
      server = {
        http_addr = "127.0.0.1";
        http_port = 3030;
        domain = "metrics.${domain}";
        root_url = "https://metrics.${domain}/";
      };
      analytics.reporting_enabled = false;
      dashboards.default_home_dashboard_path = "${dashboards}/node-exporter-full.json";
      security = {
        secret_key = "$__file{${config.sops.secrets."grafana-secret".path}}";
        admin_user = "admin";
        admin_password = "$__file{${config.sops.secrets."grafana-admin".path}}";
        allow_embedding = true;
      };
      auth.disable_login_form = true;
      auth.oauth_auto_login = true;
      "auth.anonymous" = {
        enabled = true;
        org_name = "Main Org.";
        org_role = "Viewer";
        hide_version = true;
      };
      "auth.generic_oauth" = {
        enabled = true;
        name = "Authelia";
        auto_login = true;
        allow_sign_up = true;
        client_id = "grafana";
        client_secret = "$__file{${config.sops.secrets."grafana-oidc".path}}";
        scopes = "openid profile email groups";
        auth_url = "https://auth.${domain}/api/oidc/authorization";
        token_url = "https://auth.${domain}/api/oidc/token";
        api_url = "https://auth.${domain}/api/oidc/userinfo";
        login_attribute_path = "preferred_username";
        name_attribute_path = "name";
        email_attribute_path = "email";
        groups_attribute_path = "groups";
        role_attribute_path = "contains(groups[*], 'admins') && 'GrafanaAdmin' || 'Admin'";
        allow_assign_grafana_admin = true;
        use_pkce = false;
      };
      users = {
        allow_sign_up = false;
        auto_assign_org_role = "Admin";
      };
    };

    provision = {
      enable = true;

      datasources.settings.datasources = [
        {
          name = "Prometheus";
          uid = "prometheus";
          type = "prometheus";
          access = "proxy";
          url = "http://127.0.0.1:9090";
          isDefault = true;
          jsonData.timeInterval = "30s";
        }
      ];

      dashboards.settings.providers = [
        {
          name = "aether";
          type = "file";
          folder = "aether";
          disableDeletion = false;
          allowUiUpdates = false;
          options.path = dashboards;
        }
      ];

      alerting = {
        contactPoints.path = ./grafana/alerting/contactPoints.yaml;
        policies.path = ./grafana/alerting/policies.yaml;
        rules.path = ./grafana/alerting/rules.yaml;
        templates.path = ./grafana/alerting/templates.yaml;
      };
    };
  };

  systemd.services.grafana.serviceConfig.EnvironmentFile = [
    config.sops.secrets."grafana-env".path
  ];

  services.caddy.virtualHosts."metrics.${domain}".extraConfig = ''
    handle_path /prometheus/* {
      import auth
      reverse_proxy 127.0.0.1:9090
    }

    handle {
      reverse_proxy 127.0.0.1:3030
    }
  '';

  systemd.services.grafana-admin-password = {
    description = "Seed the Grafana admin password from sops";
    wantedBy = [ "multi-user.target" ];
    requires = [ "sops-install-secrets.service" ];
    before = [ "grafana.service" ];
    after = [ "sops-install-secrets.service" ];
    serviceConfig = {
      Type = "oneshot";
      User = "grafana";
      Group = "grafana";
      StandardInput = "file:${config.sops.secrets."grafana-admin".path}";
      ExecStart = "${config.services.grafana.package}/bin/grafana cli --homepath /var/lib/grafana admin reset-admin-password --password-from-stdin";
    };
  };

  systemd.services.prometheus.serviceConfig.MemoryHigh = "1G";
  systemd.services.grafana.serviceConfig.MemoryHigh = "512M";
}
