# Aseprite, built at home

A personal Homebrew recipe that compiles [Aseprite](https://www.aseprite.org/) from its official source.
It contains no Aseprite code. Aseprite is paid software: please buy it.

Aseprite's licence allows compiling it for your own use and forbids sharing compiled copies.
So: no bottles, no uploaded builds, no installing it for someone else.

## Install (Apple Silicon)

    brew tap scaramouche-boo/aseprite
    brew trust --formula scaramouche-boo/aseprite/aseprite
    brew install scaramouche-boo/aseprite/aseprite
    ln -s "$(brew --prefix)/opt/aseprite/Aseprite.app" /Applications/Aseprite.app

The last line needs any older `Aseprite.app` out of Applications first.

## Update

    brew update && brew upgrade aseprite

Every day a [GitHub job](.github/workflows/update.yml) runs `update.sh`, which looks for a new stable Aseprite release (no betas) and
rewrites the version, the matching Skia library and both checksums. Nobody checks that a new version builds: if one
does not, `brew upgrade` stops with an error and the version you had stays installed.

GitHub pauses scheduled jobs in public repositories after 60 days without activity, so after 50 quiet days the job
commits today's date to `.last-checked`. To run it by hand, use the Actions tab.

## Licence of this recipe

[MPL 2.0](LICENSE). It covers the recipe, not Aseprite.
