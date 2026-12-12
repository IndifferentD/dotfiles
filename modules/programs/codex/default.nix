{ lib, llmAgentPackages, pkgs, ... }:

{
  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "rtk";

  programs.codex = {
    enable = true;
    package = llmAgentPackages.codex;
    mutableSettings = true;
    settings = {
      approvals_reviewer = "auto_review";
      tui = {
        screen_reader_detection_done = true;
        status_line = [ "model-with-reasoning" "current-dir" "thread-name" "weekly-limit" ];
        status_line_use_colors = true;
      };
    };
  };

  home.packages = [ pkgs.rtk pkgs.openspec ];
}
