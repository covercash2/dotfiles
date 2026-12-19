# User packages previously declared under users.users.chrash.packages
# in configuration.nix. Managed here by home-manager.
{ pkgs, lib, withDesktop ? true, ... }:

{
  home.packages = with pkgs; [
    asdf-vm # toolchain management
    bacon # Rust code checker
    bat # better than cat
    bitwarden-cli
    carapace # command line completion
    claude-code
    dig # domain name server
    direnv # loads .envrc for dev environments
    delta # diff viewer for git
    dust # like du but Rust
    fastfetch # neofetch replacement
    gh # GitHub CLI
    git-filter-repo # remove secrets from repos

    google-cloud-sdk

    jj-starship
    jujutsu
    just
    k9s
    kubectl
    # lua-language-server: via programs.neovim.extraPackages
    # neovim, nil, lua-language-server, typos-lsp installed via programs.neovim in programs/neovim.nix
    nix-update # used to bump versions in nix files
    nodejs # for hermes-plugins/obsidian-dataview-mcp-extension's eslint/tsc/prettier
    opencode
    openspec

    pyright # Python type checker (hermes-plugins/, scripts/)

    nufmt # nushell formatter
    # nushellPlugins.net # list net interfaces: `$ net`
    nushellPlugins.skim # fuzzy finder for everything: `$ ps | sk`
    # this plugin is currently broken
    # nushellPlugins.highlight # highlight raw text: `$ open --raw data.json | highlight`

    ripgrep
    ruff # Python linter (hermes-plugins/, scripts/)
    starship
    tailscale
    typos # find typos in source code projects
    # typos-lsp: via programs.neovim.extraPackages
    tree
    uv
    xh # a Rust-based HTTP CLI client
    yt-dlp
    zellij # terminal multiplexer
    zoxide # cd replacement with a memory

  ] ++ lib.optionals pkgs.stdenv.isLinux [
    cyme # lsusb replacement in Rust
    ethtool # network tool
    net-tools # for netstat
    gcc
    libgcc
    lshw
    usbutils # lsusb etc

  ] ++ lib.optionals (pkgs.stdenv.isLinux && withDesktop) [
    bitwarden-desktop
    discord
    firefox
    ghostty # terminal emulator
    grim # Wayland image grabber
    obsidian # note taking software
    pavucontrol # volume control for pulse audio
    slurp # select a region of the screen in Wayland
    wl-clipboard
    wofi # runner a la rofi, Spotlight
    xdg-utils # e.g. xdg-open
  ] ++ lib.optionals (pkgs.stdenv.isDarwin) [
    bitwarden-desktop
    firefox
    ghostty-bin # terminal emulator (prebuilt .app; `ghostty` is Linux-only)
    obsidian # note taking software
  ];

  programs = {
    nh = {
      enable = true;
      clean.enable = true;
      clean.extraArgs = "--keep-since 4d --keep 3";
      flake = "/home/chrash/github/covercash2/dotfiles"; # sets NH_OS_FLAKE variable for you
    };
  };
}
