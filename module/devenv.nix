{ pkgs, lib, config, ... }:

# The importable siteman module.
#
# A consuming repo wires this up in devenv.yaml:
#
#   inputs:
#     siteman:
#       url: github:bullish-design/siteman
#       flake: false
#   imports:
#     - siteman/module
#
# It contributes a pinned Hugo (extended), the supporting toolchain, and the
# siteman-* scripts. Everything else in a consuming repo is plain files.

let
  # Resolved to this directory's store path; scripts/templates ship alongside.
  sitemanRoot = ./.;

  cfg = config.siteman;

  # Rendered extensions: hooks, Hugo config, themes, and .gitignore lines.
  extensionsDir = import ./lib/extensions.nix {
    inherit pkgs lib;
    extensions = cfg.extensions;
  };

  # A site with no extension gets no SITEMAN_EXTENSIONS_DIR: it behaves as before.
  mkScript = name: ''
    export SITEMAN_ROOT="${sitemanRoot}"
    ${lib.optionalString (cfg.extensions != { }) ''export SITEMAN_EXTENSIONS_DIR="${extensionsDir}"''}
    exec ${pkgs.bash}/bin/bash "${sitemanRoot}/scripts/${name}.sh" "$@"
  '';

  hookType = lib.types.nullOr (lib.types.either lib.types.str lib.types.package);
  hookOption = description: lib.mkOption {
    type = hookType;
    default = null;
    inherit description;
  };

  extensionModule = { ... }: {
    options = {
      hooks = {
        init = hookOption "Runs at the end of siteman-init, with the site complete.";
        pre-build = hookOption "Runs before Hugo in siteman-build, siteman-serve, and siteman-check. Stage content here. A failure stops the build.";
        post-build = hookOption "Runs after Hugo in siteman-build and siteman-check. A failure fails the command.";
        check = hookOption "Runs at the end of siteman-check, after the link check. A failure makes siteman-check exit 1.";
        clean = hookOption "Runs at the start of siteman-clean, before anything is removed.";
      };
      themes = lib.mkOption {
        type = lib.types.attrsOf lib.types.path;
        default = { };
        example = lib.literalExpression "{ my-theme = ./theme; }";
        description = "Hugo theme components by theme name. siteman-init copies each one into .siteman/themes/ and lists it before siteman-default.";
      };
      hugoConfig = lib.mkOption {
        type = lib.types.nullOr (lib.types.either lib.types.str (pkgs.formats.toml { }).type);
        default = null;
        description = "Extra Hugo config: TOML text or an attribute set. Hugo merges it before .siteman/hugo.toml, so the site config wins.";
      };
      gitignore = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Extra .gitignore lines that siteman-init appends.";
      };
    };
  };
in
{
  options.siteman.extensions = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule extensionModule);
    default = { };
    description = "Site extensions by name. See the Extensions section of the siteman README.";
  };

  config = {
    # Pinned, reproducible toolchain for every consumer.
    packages = [
      pkgs.hugo # NOTE: must be the *extended* build (Sass/WebP). Verify with `hugo env`.
      pkgs.go # required by Hugo's module system (theme fetching)
      pkgs.git
      pkgs.gh # GitHub Pages setup during deployment init
      pkgs.htmltest # broken-link checking for siteman-check
      pkgs.markdownlint-cli2 # markdown linting for siteman-check
      pkgs.vale # prose linting for siteman-check
      pkgs.actionlint # GitHub Actions workflow validation
    ];

    scripts.siteman-init.exec = mkScript "siteman-init";
    scripts.siteman-new.exec = mkScript "siteman-new";
    scripts.siteman-serve.exec = mkScript "siteman-serve";
    scripts.siteman-build.exec = mkScript "siteman-build";
    scripts.siteman-sync.exec = mkScript "siteman-sync";
    scripts.siteman-clean.exec = mkScript "siteman-clean";
    scripts.siteman-check.exec = mkScript "siteman-check";
    scripts.siteman-hugo.exec = mkScript "siteman-hugo";
    scripts.siteman-root.exec = mkScript "siteman-root";
    scripts.siteman-publish-dir.exec = mkScript "siteman-publish-dir";

    enterShell = ''
      if [ ! -d ".siteman" ]; then
        echo "siteman: no .siteman/ found — run 'siteman-init' to scaffold a site."
      fi
    '';
  };
}
