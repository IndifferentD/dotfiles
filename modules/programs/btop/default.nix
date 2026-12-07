{ ... }:

{
  programs.btop = {
    enable = true;
    # Keep the system package for access to GPU driver libraries.
    package = null;
    settings = {
      color_theme = "tokyo-night";
      theme_background = true;
      truecolor = true;
      shown_boxes = "net mem proc gpu0 cpu";
      proc_sorting = "memory";
      show_disks = false;
      net_auto = false;
      save_config_on_exit = false;
    };
  };
}
