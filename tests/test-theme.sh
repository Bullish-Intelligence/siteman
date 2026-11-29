#!/usr/bin/env bash
# The siteman-default theme: colour tokens, colour params, the docs layout,
# heading anchors, the home hero, and the card shortcodes. A site that sets no
# param must render as before.
set -euo pipefail

# shellcheck source=helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

log="$scratch/theme.log"

# build_site <dir>: build the site in <dir> and fail with the log on an error.
build_site() {
  run_logged "$log" "$1" build
  expect_rc 0 "$log" "build of $1"
}

# expect_in <file> <regex> <what>: fail unless the file matches the extended regex.
expect_in() {
  grep -Eq -- "$2" "$1" || fail "$3: '$2' not found in ${1#"$scratch"/}"
}

# expect_not_in <file> <regex> <what>: fail when the file matches the extended regex.
expect_not_in() {
  if grep -Eq -- "$2" "$1"; then fail "$3: '$2' found in ${1#"$scratch"/}"; fi
}

# add_page <site> <path> <title> <weight> <body>: write a content page.
add_page() {
  mkdir -p "$(dirname "$1/.siteman/content/$2")"
  printf -- '---\ntitle: %s\nweight: %s\n---\n\n%s\n' "$3" "$4" "$5" >"$1/.siteman/content/$2"
}

# --- (a) a plain site renders as before --------------------------------------
plain="$scratch/plain"
new_site "$plain"
write_post "$plain" probe '## Heading

Text.'
build_site "$plain"
pub="$plain/.siteman/public"
for page in index.html posts/probe/index.html posts/index.html; do
  expect_not_in "$pub/$page" 'docs-layout|layout-docs|heading-anchor|<style' "plain $page"
  expect_in "$pub/$page" 'href=/css/siteman-tokens\.min\.[0-9a-f]+\.css integrity=' "plain $page tokens link"
  expect_in "$pub/$page" 'href=/css/siteman-default\.min\.[0-9a-f]+\.css integrity=' "plain $page theme link"
done
expect_in "$pub/posts/probe/index.html" '<h2 id=heading>Heading</h2>' "plain heading"
expect_in "$pub/posts/probe/index.html" '<nav class=pager|<article>' "plain article"
theme_css="$(find "$pub/css" -name 'siteman-default.min.*.css')"
[ -n "$theme_css" ] || fail "no siteman-default css in the build"
expect_not_in "$theme_css" '#[0-9a-fA-F]{3,8}([^0-9a-zA-Z_-]|$)' "theme css colours"
tokens_css="$(find "$pub/css" -name 'siteman-tokens.min.*.css')"
expect_in "$tokens_css" '--accent-contrast' "tokens css"
pass "a plain site has no docs markup, no style block, and no hex colour outside the tokens"

# --- (b) colour params ------------------------------------------------------
colors="$scratch/colors"
new_site "$colors"
cat >>"$colors/.siteman/hugo.toml" <<'TOML'

[params.siteman.colors.light]
accent = "#126b66"
code_bg = "#eeeeee"
bogus = "#000001"
evil = "red"

[params.siteman.colors.dark]
accent = "#70d4c5"
accent_contrast = "#101010"
TOML
build_site "$colors"
page="$colors/.siteman/public/index.html"
expect_in "$page" '<style>' "colour block"
expect_in "$page" ':root\{[^}]*--accent:#126b66' "light accent"
expect_in "$page" '--code-bg:#eeeeee' "light code-bg"
expect_in "$page" 'not \(prefers-color-scheme:dark\)\{:root\{' "light values skip dark mode"
expect_in "$page" 'prefers-color-scheme:dark\)\{:root\{[^}]*--accent:#70d4c5' "dark accent"
expect_in "$page" '--accent-contrast:#101010' "dark accent-contrast"
expect_not_in "$page" 'bogus|000001|evil' "unknown key"
# The style block comes after the stylesheet links, so it wins.
tail_of_head="$(sed -E 's/.*siteman-default\.min[^>]*>//; s/<\/head>.*//' "$page")"
case "$tail_of_head" in '<style>'*) ;; *) fail "style block does not follow the stylesheet links" ;; esac
pass "colour params reach the page and unknown keys are dropped"

empty="$scratch/empty"
new_site "$empty"
cat >>"$empty/.siteman/hugo.toml" <<'TOML'

[params.siteman.colors.light]
[params.siteman.colors.dark]
unknown = "#123456"
TOML
build_site "$empty"
expect_not_in "$empty/.siteman/public/index.html" '<style' "empty colour tables"
pass "empty or unknown colour tables emit no style block"

# --- (c) the docs layout ----------------------------------------------------
docs="$scratch/docs"
new_site "$docs"
cat >>"$docs/.siteman/hugo.toml" <<'TOML'

[params.siteman]
layout = "docs"
root_title = "Project"
sidebar_home = "Start"
docs_label = "Handbook"
TOML
add_page "$docs" guide/_index.md Guide 1 'Guide index.'
add_page "$docs" guide/intro.md Intro 1 $'## First part\n\nText.\n\n### Detail\n\nMore.'
add_page "$docs" reference/_index.md Reference 2 'Reference index.'
add_page "$docs" reference/api.md Api 1 $'## Calls\n\nText.'
add_page "$docs" about.md About 1 $'## Who\n\nText.'
build_site "$docs"
page="$docs/.siteman/public/guide/intro/index.html"
expect_in "$page" '<body class=layout-docs>' "docs body class"
expect_in "$page" 'class=docs-layout' "docs layout"
expect_in "$page" 'class=sidebar-home href=/>Start<' "sidebar home text"
expect_in "$page" '<a href=/reference/api/>Api</a>' "sidebar lists a section page"
expect_in "$page" '<a href=/guide/intro/ aria-current=page>Intro</a>' "aria-current on the current page"
expect_in "$page" '<a href=/>Project</a>' "root group title"
expect_in "$page" '<a href=/about/>About</a>' "root group page"
expect_in "$page" '<p class=eyebrow>Guide</p>' "section eyebrow"
expect_in "$page" 'class=page-toc' "on-this-page list"
expect_in "$page" 'class=mobile-toc' "mobile on-this-page list"
expect_in "$page" 'class=heading-anchor' "heading anchor"
expect_not_in "$page" 'class=pager|class=meta' "docs layout has no pager or meta"
root_page="$docs/.siteman/public/about/index.html"
expect_in "$root_page" '<p class=eyebrow>Handbook</p>' "root page eyebrow"
expect_in "$root_page" '<a href=/about/ aria-current=page>About</a>' "aria-current on a root page"
pass "the docs layout renders the sidebar, the root group, anchors, and aria-current"

# A docs site with no root page has no root group.
rm "$docs/.siteman/content/about.md"
build_site "$docs"
expect_not_in "$docs/.siteman/public/guide/intro/index.html" '>Project<' "empty root group"
pass "the docs layout skips an empty root group"

# anchors = false removes the anchors, also in the docs layout.
sed -i 's/^layout = "docs"$/layout = "docs"\nanchors = false/' "$docs/.siteman/hugo.toml"
build_site "$docs"
page="$docs/.siteman/public/guide/intro/index.html"
expect_not_in "$page" 'heading-anchor' "anchors = false"
expect_in "$page" '<h2 id=first-part>First part</h2>' "plain heading with anchors off"
expect_in "$page" 'class=docs-layout' "docs layout with anchors off"
pass "anchors = false removes the heading anchors"

# anchors = true adds them to a simple site.
sed -i 's/^layout = "docs"$/layout = "simple"/; s/^anchors = false$/anchors = true/' "$docs/.siteman/hugo.toml"
build_site "$docs"
page="$docs/.siteman/public/guide/intro/index.html"
expect_in "$page" 'class=heading-anchor' "anchors = true"
expect_not_in "$page" 'docs-layout|layout-docs' "simple layout"
pass "anchors = true works on a simple site"

# --- (d) the home hero ------------------------------------------------------
hero="$scratch/hero"
new_site "$hero"
cat >>"$hero/.siteman/hugo.toml" <<'TOML'

[params.siteman.hero]
eyebrow = "Small and plain"
lede = "Build a site from plain files."

[[params.siteman.hero.actions]]
text = "Start here"
href = "guide/intro/"

[[params.siteman.hero.actions]]
text = "Source"
href = "https://example.org/source"
style = "secondary"
TOML
build_site "$hero"
page="$hero/.siteman/public/index.html"
expect_in "$page" '<p class=eyebrow>Small and plain</p>' "hero eyebrow"
expect_in "$page" '<h1>My siteman site</h1>' "hero title default"
expect_in "$page" '<p class=home-lede>Build a site from plain files\.</p>' "hero lede"
expect_in "$page" 'class="button button-primary" href=/guide/intro/>Start here<' "primary button"
expect_in "$page" 'class="button button-secondary" href=https://example.org/source>Source<' "secondary button"
[ "$(grep -o 'class="button ' "$page" | wc -l)" -eq 2 ] || fail "hero does not have two buttons"
pass "hero params render the eyebrow, the lede, and two buttons"

# --- (e) the card shortcodes ------------------------------------------------
cards="$scratch/cards"
new_site "$cards"
add_page "$cards" cards.md Cards 1 $'{{< cards >}}\n{{< card title="Local" href="posts/" >}}Go to the *posts*.{{< /card >}}\n{{< card title="Remote" href="https://example.org/" >}}Elsewhere.{{< /card >}}\n{{< /cards >}}'
build_site "$cards"
page="$cards/.siteman/public/cards/index.html"
expect_in "$page" 'class=card-grid' "card grid"
expect_in "$page" 'class=task-card href=/posts/>' "relative card link"
expect_in "$page" 'class=task-card href=https://example.org/>' "absolute card link"
expect_in "$page" '<span class=card-title>Local</span>' "card title"
expect_in "$page" 'Go to the <em>posts</em>' "card description"
pass "the cards shortcodes render task cards"

echo "ALL THEME CASES PASSED"
