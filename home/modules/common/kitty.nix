{ pkgs, ... }:
{
  programs.kitty = {
    enable = true;
    font = {
      name = "JetBrains Mono";
      package = pkgs.jetbrains-mono;
    };
    # Shared with packages/kitty.nix; background_image is set per profile.
    settings = import ./kitty-settings.nix;
  };
}
