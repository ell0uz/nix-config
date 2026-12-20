{
  lib,
  rustPlatform,
  makeWrapper,
  coreutils,
  git,
  just,
  nix,
  util-linux,
}:
let
  runtimePath = lib.makeBinPath [
    coreutils
    git
    just
    nix
    util-linux
  ];
in
rustPlatform.buildRustPackage {
  pname = "nick";
  version = "0.2.0";

  src = lib.cleanSource ./.;

  # Generate Cargo.lock on a host with cargo (`cargo generate-lockfile`),
  # then replace lib.fakeHash with the hash reported by `nix build .#nick`.
  cargoHash = lib.fakeHash;

  nativeBuildInputs = [ makeWrapper ];

  postInstall = ''
    wrapProgram $out/bin/nick \
      --prefix PATH : "${runtimePath}"

    mkdir -p $out/share/doc/nick
    cp ${./config.example.toml} $out/share/doc/nick/config.example.toml
  '';

  meta = {
    description = "Borderless Rust Ratatui operator console with TOML custom commands for nix-config";
    mainProgram = "nick";
    platforms = lib.platforms.unix;
  };
}
