{ config, pkgs, ... }:

let
  d = "/var/lib/stacks/obsidian";
in
{
  services.caddy.virtualHosts."note.${config.homelab.domain}".extraConfig = "import proxy 5984";

  systemd.tmpfiles.rules = [
    "d ${d} 0755 root root -"
    "d ${d}/couchdb-data 0755 5984 5984 -"
    "d ${d}/couchdb-etc 0755 5984 5984 -"
  ];

  virtualisation.oci-containers.containers.couchdb-for-ols = {
    image = "couchdb@sha256:0ba6b4b8dd823232185fa2c7de04634b925be62f97c9b7cbece7dd9119470e17";
    user = "5984:5984";
    environment.COUCHDB_USER = "obsidian_admin";
    environmentFiles = [ config.sops.secrets."obsidian".path ];
    volumes = [
      "${d}/couchdb-data:/opt/couchdb/data"
      "${d}/couchdb-etc:/opt/couchdb/etc/local.d"
      "${./obsidian-couchdb.ini}:/opt/couchdb/etc/local.d/10-obsidian.ini:ro"
    ];
    ports = [ "127.0.0.1:5984:5984" ];
  };

  # CouchDB 3 never creates _users on its own; without it chttpd_auth_cache
  # retries every few seconds and floods the journal.
  systemd.services.couchdb-init = {
    wantedBy = [ "multi-user.target" ];
    wants = [
      "podman-couchdb-for-ols.service"
      "sops-install-secrets.service"
    ];
    after = [
      "podman-couchdb-for-ols.service"
      "sops-install-secrets.service"
    ];
    path = [
      pkgs.curl
      pkgs.coreutils
      pkgs.gnugrep
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      set -eu
      umask 077
      pw=$(grep '^COUCHDB_PASSWORD=' ${config.sops.secrets."obsidian".path} | cut -d= -f2-)
      dir=$(mktemp -d)
      trap 'rm -rf "$dir"' EXIT
      printf 'machine 127.0.0.1\nlogin obsidian_admin\npassword %s\n' "$pw" > "$dir/netrc"
      until curl -sf --netrc-file "$dir/netrc" http://127.0.0.1:5984/ > /dev/null; do
        sleep 2
      done
      code=$(curl -s --netrc-file "$dir/netrc" -o /dev/null -w '%{http_code}' -X PUT http://127.0.0.1:5984/_users)
      case "$code" in
        201|412) ;;
        *) echo "creating the _users database failed: HTTP $code" >&2; exit 1 ;;
      esac
    '';
  };
}
