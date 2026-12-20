{ pkgs, crit, llmAgentPackages, system, ... }:

let
  programEntries = builtins.readDir ./modules/programs;
  programNames = builtins.filter
    (name: programEntries.${name} == "directory")
    (builtins.attrNames programEntries);
in
{
  imports = [ ./modules/desktop/background ]
    ++ builtins.map (name: ./modules/programs + "/${name}") programNames;

  home.stateVersion = "26.05";
  home.sessionPath = [ "$HOME/.local/bin" ];

  home.packages = with pkgs; [
    # Terminal and development tools without separate configuration.
    fastfetch
    ripgrep
    fd
    eza
    jq
    uv
    crit.packages.${system}.default
    tree-sitter
    gnutar
    curl
    forgejo-cli
    wl-clipboard
    # Neovim uses inotifywait to notify language servers of external file changes.
    inotify-tools
    # Image processing tools used by image.nvim to display Pele diagrams.
    imagemagick

    # Agent interfaces.
    llmAgentPackages.bb-app
    llmAgentPackages.t3code
    llmAgentPackages.t3code-desktop

    # Reverse engineering tools.
    detect-it-easy

    # Languages.
    fnm
    bun

    # Infrastructure.
    kubectl
    k9s
    gcx
    postgresql

    nerd-fonts.jetbrains-mono
  ];

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
    persistent = true;
  };

  programs.home-manager.enable = true;
  fonts.fontconfig.enable = true;
}
