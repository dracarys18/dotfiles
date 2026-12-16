{ config, lib, ... }:

let
  d = "/var/lib/stacks/redis";

  # One ACL user per app, like the postgres roles. Add an entry here, create the
  # matching <name>_password key in secrets/redis-apps.yaml and point the app at
  # redis:6379 with that user. An app whose client can only send a password
  # (cartero) logs in as the default user via aclUser.
  apps = [
    {
      name = "cartero";
      aclUser = "default";
      keys = "cartero:*";
    }
    {
      name = "authelia";
      keys = "authelia-session*";
    }
  ];

  placeholder = a: config.sops.placeholder."redis-apps/${a.name}_password";

  acl =
    lib.concatMapStrings (
      a: "user ${a.aclUser or a.name} reset on >${placeholder a} ~${a.keys} &* +@all\n"
    ) apps
    + lib.optionalString (
      !(lib.any (a: (a.aclUser or a.name) == "default") apps)
    ) "user default off\n";
in
{
  systemd.tmpfiles.rules = [
    "d ${d} 0755 root root -"
    "d ${d}/data 0755 root root -"
  ];

  sops.secrets = lib.listToAttrs (
    map (a: lib.nameValuePair "redis-apps/${a.name}_password" {
      sopsFile = ../secrets/redis-apps.yaml;
      key = "${a.name}_password";
      mode = "0400";
    }) apps
  );

  sops.templates."redis-acl" = {
    restartUnits = [ "podman-redis.service" ];
    mode = "0400";
    content = acl;
  };

  virtualisation.oci-containers.containers.redis = {
    image = "redis/redis-stack@sha256:5d5154123426693540ea6c1d9e638eae2bf2024879c839db6fcfdd7717e817c7";
    # Bypass the image entrypoint: it also loads RedisGears (which fails to
    # initialise without RedisAI) and starts RedisInsight. Load only the Stack
    # modules the existing AOF was written with.
    entrypoint = "/opt/redis-stack/bin/redis-server";
    cmd = [
      "--dir"
      "/data"
      "--protected-mode"
      "no"
      "--daemonize"
      "no"
      "--appendonly"
      "yes"
      "--aclfile"
      "/etc/redis/users.acl"
      "--loadmodule"
      "/opt/redis-stack/lib/rediscompat.so"
      "--loadmodule"
      "/opt/redis-stack/lib/redisearch.so"
      "MAXSEARCHRESULTS"
      "10000"
      "MAXAGGREGATERESULTS"
      "10000"
      "--loadmodule"
      "/opt/redis-stack/lib/redistimeseries.so"
      "--loadmodule"
      "/opt/redis-stack/lib/rejson.so"
      "--loadmodule"
      "/opt/redis-stack/lib/redisbloom.so"
    ];
    volumes = [
      "${d}/data:/data"
      "${config.sops.templates."redis-acl".path}:/etc/redis/users.acl:ro"
    ];
    ports = [ "127.0.0.1:6379:6379" ];
  };
}
