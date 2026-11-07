# Render the declared siteman extensions into one store directory.
#
# Layout of the result (the scripts read it through SITEMAN_EXTENSIONS_DIR):
#   hooks.d/<name>/<stage>      the hook of one stage (init, pre-build, post-build, check, clean)
#   hugo.d/<name>.toml          extra Hugo config
#   themes.d/<name>/<theme>/    Hugo theme components
#   gitignore.d/<name>          extra .gitignore lines
{ pkgs, lib, extensions }:

let
  toml = pkgs.formats.toml { };
  valid = name: builtins.match "[A-Za-z0-9._-]+" name != null;

  hookPath = name: stage: hook:
    if lib.isString hook
    then pkgs.writeShellScript "siteman-${name}-${stage}" hook
    else lib.getExe hook;

  render = name: ext:
    assert lib.assertMsg (valid name)
      "siteman.extensions: the name '${name}' may hold only letters, digits, '.', '_' and '-'";
    let
      hooks = lib.filterAttrs (_: hook: hook != null) ext.hooks;
      hugoToml =
        if lib.isString ext.hugoConfig
        then pkgs.writeText "siteman-${name}.toml" ext.hugoConfig
        else toml.generate "siteman-${name}.toml" ext.hugoConfig;
    in
    ''
      ${lib.concatStrings (lib.mapAttrsToList (stage: hook: ''
        mkdir -p "$out/hooks.d/${name}"
        ln -s ${hookPath name stage hook} "$out/hooks.d/${name}/${stage}"
      '') hooks)}
      ${lib.optionalString (ext.hugoConfig != null) ''
        mkdir -p "$out/hugo.d"
        ln -s ${hugoToml} "$out/hugo.d/${name}.toml"
      ''}
      ${lib.concatStrings (lib.mapAttrsToList (theme: path: ''
        mkdir -p "$out/themes.d/${name}"
        cp -rL ${path} "$out/themes.d/${name}/${theme}"
        chmod -R u+w "$out/themes.d/${name}/${theme}"
      '') ext.themes)}
      ${lib.optionalString (ext.gitignore != [ ]) ''
        mkdir -p "$out/gitignore.d"
        ln -s ${pkgs.writeText "siteman-${name}-gitignore" (lib.concatStringsSep "\n" ext.gitignore)} "$out/gitignore.d/${name}"
      ''}
    '';
in
pkgs.runCommand "siteman-extensions" { } ''
  mkdir -p "$out"
  ${lib.concatStrings (lib.mapAttrsToList render extensions)}
''
