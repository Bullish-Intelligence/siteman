# Syna compatibility fixtures

The pinned Syna revision predates several APIs in the Hugo version used by
siteman. `test-themes.sh` applies project-level overrides for its legacy JSON
and analytics partials, Sass API, RFS import, and pages without section files.
These are test fixtures; siteman does not install them automatically in a
consumer's project.

`assets/vendor/_rfs.scss` is from Bootstrap 4.5.1 and is distributed under the
included `LICENSE.bootstrap` (MIT). The adapted Syna templates retain their
upstream Apache-2.0 notices and source links.
