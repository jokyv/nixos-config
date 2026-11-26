{ ... }:

{
  programs.lig = {
    enable = true;
    enableBashIntegration = true;
    settings.keys = {
      history = [
        "ctrl-r"
        "up"
      ];
      prev = [
        "shift-tab"
        "ctrl-p"
      ];
    };
  };
}
