{ config, pkgs, ... }:

{
  environment.systemPackages = [
    pkgs.mergerfs
  ];

  # Grupa "media" współdzielona przez wszystkie usługi i Twoje konto
  users.groups.media = {
    gid = 999;
  };

  # 1. Fizyczny dysk USB 1 TB
  fileSystems."/mnt/media-usb" = {
    device = "/dev/disk/by-uuid/9010ac19-a80f-48ae-80c2-fd88971030cb";
    fsType = "ext4";
    options = [
      "defaults"
      "nofail"
      "x-systemd.device-timeout=5s"
    ];
  };

  # 2. Tworzenie katalogów i uprawnień po zamontowaniu dysku USB
  systemd.services.setup-media-usb = {
    description = "Tworzenie struktury katalogow na dysku USB";
    wantedBy = [ "multi-user.target" ];
    before = [ "data-media.mount" ];
    path = [ pkgs.coreutils ];
    unitConfig = {
      RequiresMountsFor = [ "/mnt/media-usb" ];
      ConditionPathIsMountPoint = "/mnt/media-usb";
    };
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      mkdir -p /mnt/media-usb/{filmy,seriale}
      chown root:media /mnt/media-usb /mnt/media-usb/filmy /mnt/media-usb/seriale
      chmod 2775 /mnt/media-usb /mnt/media-usb/filmy /mnt/media-usb/seriale
    '';
  };

  # 3. Wirtualny katalog /data/media łączący SSD + USB w jedną przestrzeń
  fileSystems."/data/media" = {
    device = "/data/media-ssd:/mnt/media-usb";
    fsType = "fuse.mergerfs";
    options = [
      "defaults"
      "allow_other"
      "use_ino"
      "cache.files=partial"
      "dropcacheonclose=true"
      "category.create=mfs"
      "minfreespace=30G"
      "fsname=mergerfs"
      "nofail"
      "x-systemd.requires-mounts-for=/mnt/media-usb"
    ];
  };

  systemd.tmpfiles.rules = [
    # GŁÓWNE FOLDERY NA PLIKI
    "d /data                         0775 root       media -"
    "d /data/torrents                0775 root       media -"
    "d /data/torrents/filmy          0775 root       media -"
    "d /data/torrents/seriale        0775 root       media -"
    "d /data/syncthing               0775 damian2120 media -"
    "d /data/books                   0775 root       media -"
    "d /data/bookdock                2775 root       media -"
    "d /data/shelfmark               2775 root       media -"

    # GAŁĄŹ 1: Dysk wewnętrzny SSD
    "d /data/media-ssd               2775 root       media -"
    "d /data/media-ssd/filmy         2775 root       media -"
    "d /data/media-ssd/seriale       2775 root       media -"
    "d /data/media-ssd/ksiazki       2775 root       media -"
    "d /data/media-ssd/audiobooki    2775 root       media -"

    # PUNKT MONTOWANIA MERGERFS (łączy obie gałęzie w dotychczasowej ścieżce)
    "d /data/media                   2775 root       media -"

    # KATALOGI PLUGINÓW BOOKORBITA
    "d /var/lib/bookorbit                           -    -         -     -"
    "d /var/lib/bookorbit/plugins                   0775 bookorbit media -"
    "d /var/lib/bookorbit/plugins/indexers          0775 bookorbit media -"
    "d /var/lib/bookorbit/plugins/indexers/shelfmark 0775 bookorbit media -"

    # Pliki z hasłami (EnvironmentFile) - tylko dla roota, poza /nix/store
    "d /var/lib/secrets              0700 root       root  -"
  ];
}
