{ ... }:

{
  programs.wofi = {
    enable = true;

    settings = {
      mode = "drun";
      width = "350px";
      height = "200px";
      location = "center";
      orientation = "vertical";
      image_size = 30;
      no_actions = true;
    };

    style = ''
      * {
          --br: 18px;
          font-family: "Ubuntu";
          font-size: 16px;
      }

      #window {
          /* Disabled because of https://github.com/hyprwm/Hyprland/discussions/11100
           * border-radius: var(--br);
           */
          background-color: #232A2E;
          color: #D3C6AA;

      }

      #input {
          margin: 10px;
          background-color: #2D353B;
          color: #A7C080;
          border-radius: var(--br);
          border: 0px solid #83a598;
      }

      #scroll {
          margin-bottom: 15px;
      }

      #entry {
          margin: 0px 10px;
          max-width: 325px;
          overflow: hidden;
      }

      #entry:selected {
          /*background-color: /*rgb(245, 98, 36);*/
          background-color:  #343F44;
          color: #DBBC7F;
          border-radius: var(--br);
          border: none;
          outline: none;
      }

      #entry > box {
          margin-left: 16px;
          max-width: 100px;
      }


      #entry image {
          padding-right: 10px;
      }
    '';
  };
}
