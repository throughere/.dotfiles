{
  config,
  pkgs,
  ...
}: let
  lineId = "ophjlpahpchlmihnnnihgmmeilfjmjjc";
in {
  programs.chromium = {
    enable = true;
    package = pkgs.chromium;
    commandLineArgs = ["--password-store=kwallet6"];
    extensions = [{id = lineId;}];
  };

  xdg.desktopEntries.line = {
    name = "LINE";
    comment = "LINE messenger";
    exec = "${config.programs.chromium.finalPackage}/bin/chromium --app=chrome-extension://${lineId}/index.html";
    icon = "${./line.png}";
    categories = ["Network" "InstantMessaging"];
  };
}
