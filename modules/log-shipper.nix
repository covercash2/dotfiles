# Ships the systemd journal to Loki with Vector.
{ config, lib, ... }:

let
  cfg = config.services.log-shipper;
in
{
  options.services.log-shipper = {
    enable = lib.mkEnableOption "journal shipping to Loki";

    lokiUrl = lib.mkOption {
      type = lib.types.str;
      example = "http://green.faun-truck.ts.net:3100";
      description = "base URL of the Loki ingest endpoint";
    };

    bufferMaxBytes = lib.mkOption {
      type = lib.types.ints.positive;
      default = 1073741824; # 1 GiB
      description = "disk buffer limit; the journal source pauses when it is full";
    };

    memoryMax = lib.mkOption {
      type = lib.types.str;
      default = "256M";
      description = "systemd `MemoryMax` for the Vector unit";
    };
  };

  config = lib.mkIf cfg.enable {
    services.vector = {
      enable = true;
      journaldAccess = true;
      settings = {
        data_dir = "/var/lib/vector";

        sources.journal = {
          type = "journald";
          # without a checkpoint, don't replay the boot's history: Loki rejects entries over 7 days old
          since_now = true;
        };

        # labels are limited to host, unit, level; the rest stays in the body
        transforms.label = {
          type = "remap";
          inputs = [ "journal" ];
          source = ''
            .host = "${config.networking.hostName}"
            .unit = string(._SYSTEMD_UNIT) ?? string(.SYSLOG_IDENTIFIER) ?? "unknown"
            prio = to_int(.PRIORITY) ?? 6
            .level = if prio <= 3 { "error" } else if prio == 4 { "warn" } else if prio <= 6 { "info" } else { "debug" }
          '';
        };

        sinks.loki = {
          type = "loki";
          inputs = [ "label" ];
          endpoint = cfg.lokiUrl;
          encoding.codec = "json";
          labels = {
            host = "{{ host }}";
            unit = "{{ unit }}";
            level = "{{ level }}";
          };
          remove_label_fields = true;
          batch = {
            max_bytes = 262144;
            timeout_secs = 5;
          };
          buffer = {
            type = "disk";
            max_size = cfg.bufferMaxBytes;
            when_full = "block";
          };
        };
      };
    };

    systemd.services.vector.serviceConfig.MemoryMax = cfg.memoryMax;
  };
}
