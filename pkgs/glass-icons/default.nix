{whitesur-icon-theme}:
(whitesur-icon-theme.override {
  themeVariants = ["purple"];
  alternativeIcons = true;
}).overrideAttrs (old: {
  postFixup =
    (old.postFixup or "")
    + ''
      grep -rlZi e791f3 $out/share/icons | xargs -0 sed -i 's/#e791f3/#b794f6/Ig'
      for size in 16 22 24; do
        for dir in $out/share/icons/WhiteSur-purple*/actions/$size; do
          for icon in zoom-in zoom-out open-menu; do
            install -m444 ${./.}/$icon.svg $dir/$icon.svg
          done
          install -m444 ${./.}/open-menu.svg $dir/application-menu.svg
        done
      done
    '';
})
