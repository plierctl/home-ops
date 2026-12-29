{ pkgs ? import <nixpkgs> {
    config = {
      allowUnfree = true;
    };
  }
}:

pkgs.mkShell {
  buildInputs = [
    pkgs.minijinja
    pkgs.fclones
    pkgs.recyclarr
    pkgs.qemu
    pkgs.ansible
    pkgs.helmfile
    pkgs.kubernetes-helm
    pkgs.awscli

  ];

  shellHook = ''
    export SHELL=${pkgs.zsh}/bin/zsh
    exec ${pkgs.zsh}/bin/zsh
  '';
}
