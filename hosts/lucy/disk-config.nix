{
  disko.devices = {
    disk.main = {
      type = "disk";
      # External SSD; only used when partitioning, mounts use partition labels.
      device = "/dev/disk/by-id/ata-SanDisk_Extreme_Portable_SSD_1951C5806703";

      content = {
        type = "gpt";

        partitions = {
          boot = {
            # Leave room for many generations and the EFI shell.
            size = "1G";
            type = "EF00";

            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = ["fmask=0077" "dmask=0077"];
            };
          };

          root = {
            size = "100%";

            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/";
            };
          };
        };
      };
    };
  };
}
