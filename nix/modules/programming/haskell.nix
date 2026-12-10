{
  config,
  flaky,
  lib,
  options,
  pkgs,
  ...
}: {
  config = flaky.lib.multiConfig options {
    ## GHCup doesn’t currently work under Nix (and there’s not much motivation,
    ## because it doesn’t work on NixOS). If it were in brewCasks, we could at
    ## least move this to the project config, but since we have to get it from
    ## Homebrew directly, this installs it globally.
    darwinConfig.homebrew.brews = ["ghcup"];
    homeConfig = {
      ## Cabal
      xdg.configFile."cabal/config".text = ''
        jobs: $ncpus
        -- Cabal’s default is in `config.xdg.cacheHome`, but logs are generally
        -- state, because they aren’t recoverable. We can remove this if they
        -- get large.
        logs-dir: ${config.xdg.stateHome}/cabal/logs
        remote-build-reporting: anonymous
        repository hackage.haskell.org
          url: http://hackage.haskell.org/
      '';

      ## GHCup
      home.sessionVariables.GHCUP_USE_XDG_DIRS = "1";

      ## Hackage
      ##
      ## NOTE: This requires credentials in ~/.netrc(.gpg)
      ##
      ## WAIT: hackage-cli 0.3.0.0 needs Cabal < 3.17, but Nixpkgs builds
      ##       against Cabal 3.18. The `override` works around that.
      home.packages = [
        (pkgs.haskellPackages.hackage-cli.override {
          cabal-add = lib.pipe pkgs.haskellPackages.cabal-add [
            (pkg: pkg.override {cabal-install = null;})
            pkgs.haskell.lib.compose.dontCheck
            (pkgs.haskell.lib.compose.appendConfigureFlag "lib:cabal-add")
          ];
        })
      ];

      ## Haskeline
      ##
      ## Format & preferences described in
      ## https://blog.rcook.org/blog/2018/ghci-custom-key-bindings/
      home.file.".haskeline".text = ''
        bellStyle: VisualBell
        editMode: Emacs
        historyDuplicates: IgnoreConsecutive
        maxHistorySize: Just 1000
        ## Paredit-style brackets
        bind: ( ( ) left
        bind: ) right
        bind: [ [ ] left
        bind: ] right
        bind: { { } left
        bind: } right
        ## :reload (see
        ## https://blog.rcook.org/blog/2018/ghci-custom-key-bindings/)
        bind: f7 : r e l o a d
        keyseq: "\ESC[18~" f7
      '';

      ## Stack
      home.sessionVariables.STACK_XDG = "1";
      xdg.configFile."stack/config.yaml".text = lib.generators.toYAML {} {
        install-ghc = false;
        nix.enable = true;
        templates.params = {
          author-name = config.lib.local.primaryEmailAccount.realName;
          author-email = config.lib.local.primaryEmailAccount.address;
          copyright = config.lib.local.primaryEmailAccount.realName;
          github-username = config.programs.git.settings.github.user;
        };
        ## I don’t use Stack in my own projects. If I did, I would also have
        ## this in my Flaky config for Haskell.
        ##
        ## Unfortunately, this won’t put _all_ the work directories at the
        ## top-level of the project. It will also create .cache/stack/ in each
        ## package directory as well.
        ##
        ## NOTE: Tools are likely to just look for ‘.stack-work’, but
        ##       commercialhaskell/stack#5600.
        work-dir = "${config.lib.local.xdg.cache.rel}/stack";
      };
    };
  };
}
