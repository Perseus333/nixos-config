{
  stdenv,
  fetchurl,
  bzip2,
}:

stdenv.mkDerivation rec {
  pname = "ivanti-cef";
  version = "132.3.1";

  src = fetchurl {
    url = "https://pcstp.pulsesecure.net/cef/linux/cef64.132.tar.bz2";
    hash = "sha256-Nse/VX7MxoPAgw1S+fmaZyQl7UQeNdx0tY9mfch5JZ4=";
  };

  nativeBuildInputs = [ bzip2 ];

  unpackPhase = ''
    runHook preUnpack
    tar -xjf "$src"
    runHook postUnpack
  '';

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/lib/cefRuntime"
    pkgdir=$(echo cef_binary_*)
    cp -r "$pkgdir/Resources" "$out/lib/cefRuntime/Resources"
    cp -r "$pkgdir/Release" "$out/lib/cefRuntime/Release"
    cp -r "$out/lib/cefRuntime/Resources/." "$out/lib/cefRuntime/Release/"
    test "$(sha256sum "$out/lib/cefRuntime/Release/libcef.so" | cut -d' ' -f1)" = "fe5089b74ffd72d5bbd37f6e1466a71c4459ea53f19b21d145ce07569668b257"
    runHook postInstall
  '';

  dontStrip = true;
  dontPatchELF = true;
}
