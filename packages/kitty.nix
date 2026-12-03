{
  pkgs,
  nix-wrapper-modules,
  assetsDir,
}:
nix-wrapper-modules.wrappers.kitty.wrap {
  inherit pkgs;

  font.name = "JetBrains Mono";

  # Shared settings (theme.nix palette) + the background baked into the .app.
  settings = import ../home/modules/common/kitty-settings.nix // {
    background_image = "${assetsDir}/cat-watching-the-star_pixelart_purple_animated.gif";
    background_image_layout = "scaled";
    background_tint = "0.85";
  };
}
