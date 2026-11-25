{ config, pkgs, ... }:

{
  programs.thunar = {
    enable = true;
    plugins = with pkgs; [
      thunar-archive-plugin
      thunar-volman
    ];
  };

  # Obsługa systemów plików Windowsa (NTFS / exFAT) w udisks2 i Thunarze
  boot.supportedFilesystems = [ "ntfs" ];

  environment.systemPackages = with pkgs; [
    unzip
    p7zip
    unrar
    file-roller
    ntfs3g
    exfatprogs
  ];

  # Usługi wymagane przez Thunara (Kosz, miniatury, montowanie)
  services.gvfs.enable = true;
  services.tumbler.enable = true;
  services.udisks2.enable = true;

  # Włączenie systemu uprawnień (Polkit)
  security.polkit.enable = true;

  # Pełne uprawnienia dla grupy wheel do montowania i wysuwania nośników bez hasła
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
        if ((action.id == "org.freedesktop.udisks2.filesystem-mount" ||
             action.id == "org.freedesktop.udisks2.filesystem-mount-system" ||
             action.id == "org.freedesktop.udisks2.filesystem-mount-other-seat" ||
             action.id == "org.freedesktop.udisks2.eject-media" ||
             action.id == "org.freedesktop.udisks2.power-off-drive") &&
            subject.isInGroup("wheel")) {
            return polkit.Result.YES;
        }
    });
  '';
}
