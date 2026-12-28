{
  lib,
  pkgs,
  ...
}: let
  open = app: types: lib.genAttrs types (_: app);
in {
  environment.etc."xdg/menus/applications.menu".source = "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";

  environment.sessionVariables.TERMINAL = "alacritty";

  xdg.terminal-exec = {
    enable = true;
    settings.default = ["Alacritty.desktop"];
  };

  xdg.mime.defaultApplications =
    open "firefox.desktop" [
      "x-scheme-handler/http"
      "x-scheme-handler/https"
      "text/html"
      "text/xml"
      "application/xml"
      "application/xhtml+xml"
      "application/xhtml_xml"
      "application/rdf+xml"
      "application/rss+xml"
    ]
    // open "org.kde.dolphin.desktop" ["inode/directory"]
    // open "okularApplication_pdf.desktop" ["application/pdf"]
    // open "org.kde.gwenview.desktop" [
      "image/avif"
      "image/bmp"
      "image/gif"
      "image/heif"
      "image/jpeg"
      "image/jxl"
      "image/png"
      "image/svg+xml"
      "image/tiff"
      "image/webp"
      "image/x-ico"
    ]
    // open "org.kde.dragonplayer.desktop" [
      "video/mp4"
      "video/mpeg"
      "video/ogg"
      "video/quicktime"
      "video/vnd.avi"
      "video/webm"
      "video/x-flv"
      "video/x-matroska"
      "video/x-ms-wmv"
      "video/x-msvideo"
    ]
    // open "org.kde.elisa.desktop" [
      "audio/aac"
      "audio/flac"
      "audio/mp4"
      "audio/mpeg"
      "audio/ogg"
      "audio/vnd.wave"
      "audio/x-flac"
      "audio/x-opus+ogg"
      "audio/x-vorbis+ogg"
      "audio/x-wav"
    ]
    // open "org.kde.ark.desktop" [
      "application/gzip"
      "application/vnd.rar"
      "application/x-7z-compressed"
      "application/x-bzip2-compressed-tar"
      "application/x-compressed-tar"
      "application/x-tar"
      "application/x-xz-compressed-tar"
      "application/x-zstd-compressed-tar"
      "application/zip"
    ]
    // open "org.kde.kate.desktop" [
      "application/json"
      "application/toml"
      "application/x-shellscript"
      "application/yaml"
      "text/javascript"
      "text/markdown"
      "text/plain"
      "text/rust"
      "text/x-log"
      "text/x-python"
      "text/x-python3"
    ];
}
