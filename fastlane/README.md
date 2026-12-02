fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

### screenshots

```sh
[bundle exec] fastlane screenshots
```

Capture iOS App Store screenshots and apply localized frames (pass languages:'fr-FR,es-MX,pt-BR' to run specific locales)

### duo_screenshots

```sh
[bundle exec] fastlane duo_screenshots
```

Capture raw iPhone Duo App Store screenshots (3 shots: Closed List, Open Detail+Picker, Closed Detail) using simctl --display=primary & primary-1

### tvos_screenshots

```sh
[bundle exec] fastlane tvos_screenshots
```

Capture tvOS App Store full-screen screenshots

### all_screenshots

```sh
[bundle exec] fastlane all_screenshots
```

Generate all platform screenshots

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
