# Finly Desktop

A native Linux desktop personal finance manager built with **C++20**, **Qt 6**, and **SQLite**, available in two UI editions:
- **`finly-desktop`** (default, `-DUSE_KIRIGAMI=OFF`): Pure Qt 6 QML (`src/qml/`) with zero KDE/KF6 dependencies.
- **`finly-desktop-kirigami`** (`-DUSE_KIRIGAMI=ON`): KDE Kirigami UI (`src/kirigami/`) with `KF6` integration.

## Tech Stack
- **UI**: Pure Qt 6 QML (`src/qml/`) or KDE Kirigami (`src/kirigami/`)
- **Backend**: C++20, Qt 6 (`Core`, `Quick`, `Qml`, `QuickControls2`, `Sql`, `Network`, `Widgets`)
- **KDE Frameworks** *(optional, `USE_KIRIGAMI=ON`)*: `KF6Kirigami`, `KF6I18n`, `KF6CoreAddons`, `KF6Config`, `KF6Notifications`
- **Database**: Local SQLite (`QSQLITE`)
- **Build System**: CMake (+ ECM when `USE_KIRIGAMI=ON`)

## Building & Running

### Arch Linux Dependencies
Pure Qt QML (`finly-desktop`):
```bash
sudo pacman -S --needed cmake ninja qt6-base qt6-declarative qt6-svg sqlite
```
KDE Kirigami (`finly-desktop-kirigami`):
```bash
sudo pacman -S --needed cmake ninja extra-cmake-modules qt6-base qt6-declarative qt6-svg kirigami ki18n kcoreaddons kconfig knotifications qqc2-desktop-style breeze-icons sqlite
```

### Build & Run
Pure Qt QML (default):
```bash
cmake -S . -B build -G Ninja
cmake --build build
./build/bin/finly
```
KDE Kirigami:
```bash
cmake -S . -B build-kde -G Ninja -DUSE_KIRIGAMI=ON
cmake --build build-kde
./build-kde/bin/finly
```

### Run Tests
```bash
ctest --test-dir build --output-on-failure
```

## Linux Packaging

Every packaging target produces both `finly-desktop` (pure Qt QML) and `finly-desktop-kirigami` (KDE Kirigami):

### Arch Linux (`PKGBUILD`)
Builds split packages `finly-desktop` and `finly-desktop-kirigami`:
```bash
cd packaging/arch
makepkg -s
# Install either edition:
sudo pacman -U finly-desktop-*.pkg.tar.zst
# or
sudo pacman -U finly-desktop-kirigami-*.pkg.tar.zst
```

### Debian (`.deb`)
Automated in [`.github/workflows/debian.yml`](.github/workflows/debian.yml) (built on Debian 13 / Trixie), producing `finly-desktop_<version>_amd64.deb` and `finly-desktop-kirigami_<version>_amd64.deb`. To build locally on Debian 13+:
```bash
cp -r packaging/debian debian
dpkg-buildpackage -us -uc -b
# Install either edition:
sudo apt install ../finly-desktop_*.deb
# or
sudo apt install ../finly-desktop-kirigami_*.deb
rm -rf debian
```

### Flatpak
Pure Qt QML (`finly-desktop`):
```bash
flatpak-builder --repo=flatpak-repo --force-clean build-flatpak com.kumar.finly.json
flatpak build-bundle flatpak-repo finly-desktop.flatpak com.kumar.finly
```
KDE Kirigami (`finly-desktop-kirigami`):
```bash
flatpak-builder --repo=flatpak-repo --force-clean build-flatpak com.kumar.finly.kirigami.json
flatpak build-bundle flatpak-repo finly-desktop-kirigami.flatpak com.kumar.finly
```

### AppImage
Automated in [`.github/workflows/appimage.yml`](.github/workflows/appimage.yml), producing `finly-desktop-x86_64.AppImage` and `finly-desktop-kirigami-x86_64.AppImage`.

### Portable Linux Tarball (Any Distro)
Automated in [`.github/workflows/linux-tarball.yml`](.github/workflows/linux-tarball.yml), producing self-contained `finly-desktop-linux-x86_64.tar.gz` and `finly-desktop-kirigami-linux-x86_64.tar.gz` archives with bundled Qt6/KF6 libraries:
```bash
tar -xzf finly-desktop-linux-x86_64.tar.gz
./finly-desktop/finly
```

## License
MIT
