_: {
  hydraJobs = {
    devshell = self.devShells.x86_64-linux.default;
    formatter = self.formatter.x86_64-linux;
    winpooter = self.nixosConfigurations.winpooter.config.system.build.toplevel;
    umbreon = self.nixosConfigurations.umbreon.config.system.build.toplevel;
  };
}
