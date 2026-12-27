{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  wrapGAppsHook3,
  binutils,
  zstd,
  python3,
  glib,
  gtk3,
  gtkmm3,
  atkmm,
  cairomm_1_0,
  pangomm_1_4,
  pango,
  webkitgtk_4_1,
  libsoup_3,
  nss,
  libbsd,
  util-linux,
  libX11,
  zlib,
  systemdMinimal,
  procps,
  coreutils,
  gsettings-desktop-schemas,
  curl,
  cef,
  alsa-lib,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  libgbm,
  nspr,
  libxcb,
  libXcomposite,
  libXdamage,
  libXext,
  libXfixes,
  libXrandr,
  libxkbcommon,
}:

stdenv.mkDerivation rec {
  pname = "ivanti-secure-access";
  version = "25.1.0-b1399";

  src = fetchurl {
    url = "https://vpnsetup.herts.ac.uk/installers/ps-pulse-linux-25.1.0-b1399-64bit-installer.deb";
    hash = "sha256-Ap8mTUeHXBQ6TI3HuHLjlRFuLM80kXGkcx37hv7KpVY=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    wrapGAppsHook3
    binutils
    zstd
    python3
  ];

  buildInputs = [
    glib
    gtk3
    gtkmm3
    atkmm
    cairomm_1_0
    pangomm_1_4
    webkitgtk_4_1
    libsoup_3
    nss
    libbsd
    util-linux
    libX11
    zlib
    systemdMinimal
    stdenv.cc.cc.lib
    gsettings-desktop-schemas
    curl
    alsa-lib
    at-spi2-core
    atk
    cairo
    cups
    dbus
    expat
    libgbm
    nspr
    libxcb
    libXcomposite
    libXdamage
    libXext
    libXfixes
    libXrandr
    libxkbcommon
  ];

  preFixup = ''
    gappsWrapperArgs+=(--prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [
      curl
      alsa-lib
      at-spi2-core
      atk
      cairo
      cups
      dbus
      expat
      libgbm
      glib
      nss
      nspr
      pango
      systemdMinimal
      libX11
      libxcb
      libXcomposite
      libXdamage
      libXext
      libXfixes
      libXrandr
      libxkbcommon
    ]}")
  '';

  unpackPhase = ''
    runHook preUnpack
    ar x "$src"
    tar --zstd -xf data.tar.zst
    runHook postUnpack
  '';

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/opt" "$out/bin" "$out/share" "$out/share/dbus-1/system.d" "$out/lib/systemd/system"
    cp -a opt/pulsesecure "$out/opt/pulsesecure"
    ln -s ${cef}/lib/cefRuntime "$out/opt/pulsesecure/lib/cefRuntime"
    cp -a usr/share/applications "$out/share/applications"
    cp -a usr/share/man "$out/share/man"
    cp -a usr/share/doc "$out/share/doc"
    cp lib/systemd/system/pulsesecure.service "$out/lib/systemd/system/pulsesecure.service"
    cp "$out/opt/pulsesecure/lib/JUNS/net.psecure.pulse.conf" "$out/share/dbus-1/system.d/net.psecure.pulse.conf"

    substituteInPlace "$out/share/applications/pulse.desktop" \
      --replace-fail /opt/pulsesecure/bin/pulseUI "$out/bin/pulseUI" \
      --replace-fail /opt/pulsesecure/resource/ivanti.png "$out/opt/pulsesecure/resource/ivanti.png"

    patchShebangs "$out/opt/pulsesecure/bin"

    substituteInPlace "$out/opt/pulsesecure/bin/startup.sh" \
      --replace-fail /usr/bin/pgrep "${procps}/bin/pgrep" \
      --replace-fail /usr/bin/logger "${util-linux}/bin/logger" \
      --replace-fail /usr/bin/kill "${coreutils}/bin/kill"

    python3 - "$out" <<'PY'
import sys

out = sys.argv[1]


def patch(relpath, old, new):
    path = out + "/" + relpath
    data = open(path, "rb").read()
    n = data.count(old)
    if n != 1:
        raise SystemExit(f"expected 1 occurrence of {old!r} in {relpath}, found {n}")
    assert len(old) == len(new), (old, new)
    open(path, "wb").write(data.replace(old, new))
    print(f"patched {relpath}: {old!r} -> {new!r}")


def patch_string(relpath, old, new):
    old_bytes = old.encode() + b"\0"
    new_bytes = new.encode().ljust(len(old_bytes), b"\0")
    patch(relpath, old_bytes, new_bytes)


for relpath in (
    "opt/pulsesecure/bin/pulseUI.webkit41",
    "opt/pulsesecure/bin/pulselauncher",
):
    patch_string(relpath, "/usr/bin/gio", "/opt/gio")

for relpath in (
    "opt/pulsesecure/lib/eapService/eapService.so",
    "opt/pulsesecure/lib/ConnectionManager/connectionMgr.so",
):
    patch_string(relpath, "/usr/sbin/dmidecode", "/opt/dmidecode")

patch_string("opt/pulsesecure/lib/TunnelManager/dsTMService.so", "/sbin/ip", "/opt/ip")
patch_string(
    "opt/pulsesecure/lib/ConnectionManager/connectionMgr.so",
    "/usr/bin/nmcli device show",
    "/opt/nmcli device show",
)

import os
import shutil

for dest in ("opt/pulsesecure/bin/pulseUI", "bin/pulseUI"):
    path = out + "/" + dest
    shutil.copyfile(out + "/opt/pulsesecure/bin/pulseUI.webkit41", path)
    os.chmod(path, 0o555)
PY
    runHook postInstall
  '';

  dontStrip = true;
  autoPatchelfIgnoreMissingDeps = true;
}
