{lib, ...}: let
  open = app: types: lib.genAttrs types (_: app);
in {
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
    // open "okularApplication_pdf.desktop" ["application/pdf"]
    // open "org.kde.gwenview.desktop" [
      "image/gif"
      "image/jpeg"
      "image/png"
      "image/webp"
    ];
}
