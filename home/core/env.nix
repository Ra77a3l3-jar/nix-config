{ config, ... }:

{
  home.sessionVariables = {
    EDITOR = "hx";
    VISUAL = "hx";
    TERMINAL = "wezterm";
    PAGER = "bat";
    MANPAGER = "sh -c 'col -bx | bat -l man -p'";
    STEEL_HOME = "${config.home.homeDirectory}/.steel";
    HELIX_DISABLE_TERMINAL_BACKGROUND_QUERY = "1";
    NVIM_NOTTYFAST = "1";

    VKD3D_DISABLE_EXTENSIONS = "VK_NV_raw_access_chains";
    VKD3D_CONFIG = "no_descriptor_heap,no_upload_hvv";
  };

  home.sessionPath = [
    "${config.home.homeDirectory}/.local/bin"
    "${config.home.homeDirectory}/.cargo/bin"
  ];
}
