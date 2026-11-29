# Syna compatibility overrides

The demo pins Syna v0.17.5 from July 2025. That release uses Hugo APIs that the
current Hugo version deprecated or removed. These project layouts adapt the
theme.

The `head.html`, `_default/baseof.html`, `_default/list.html`, and fragment
helper adapt templates from the pinned Syna release. They update Hugo API calls
and resolve Syna's headless fragment bundles on current Hugo. The navigation
partial removes a multilingual selector because this demo has one language.
The other partials adapt removed APIs and a removed analytics template. The Sass
include path uses the local RFS source in `assets/vendor/`.

The original Syna theme uses the Apache-2.0 license. See the source links in
the adapted templates. The RFS source uses the MIT license in
`LICENSE.bootstrap`.
