---
title: "Declare an extension"
description: "The siteman.extensions options and the directory layout the module renders."
weight: 10
---

## Example

```nix
{ pkgs, ... }:
{
  siteman.extensions.docs = {
    hooks.pre-build = ''
      my-stager --out .siteman/content/generated
    '';
    hooks.check = pkgs.my-privacy-check;      # a package: siteman runs its main program
    themes.docs-theme = ./.siteman/docs-theme;              # theme name = path
    hugoConfig.params.docs_mode = true;       # an attribute set, or TOML text
    gitignore = [ "/.siteman/content/generated/" ];
  };
}
```

## Options

| Option | Type | Meaning |
| --- | --- | --- |
| `<name>` | attribute name | Letters, digits, `.`, `_`, and `-` only. Extensions run in name order. |
| `hooks.<stage>` | string, package, or null | One hook per stage. A string is a Bash script. A package must have a main program. Stages: `init`, `pre-build`, `post-build`, `check`, `clean`. |
| `themes` | attribute set of paths | Theme name to a Hugo theme component (a directory with `layouts/`, `assets/`, and so on). |
| `hugoConfig` | TOML text, attribute set, or null | Extra Hugo config. |
| `gitignore` | list of strings | Extra `.gitignore` lines. |

## The rendered directory

The module renders all extensions into one store directory. It exports the path
as `SITEMAN_EXTENSIONS_DIR` to every `siteman-*` script:

```text
$SITEMAN_EXTENSIONS_DIR/
├── hooks.d/<name>/<stage>     # one executable per declared hook
├── hugo.d/<name>.toml
├── themes.d/<name>/<theme>/
└── gitignore.d/<name>
```

The scripts read this layout. The layout is the interface between the module
and the scripts.
