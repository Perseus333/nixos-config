{ pkgs, ... }:

{
  programs.alacritty = {
    enable = true;

    settings = {
      # You can customize the font here
      font = {
        normal = {
          family = "Noto Sans Mono";
          style = "Regular";
        };
        size = 13.0;
      };

      # Window settings
      window = {
        # Padding is specified in logical pixels
        padding = { x = 10; y = 10; };
        # Start in a fixed size or maximize; "None" is also an option
        startup_mode = "Windowed";
      };

      # Optional: Use a colorscheme, for example, Everforest
      # You would need to define the colors here or in a separate file.
      # For simplicity, we'll rely on the default.
    };
  };
}
