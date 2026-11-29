{
  autoPatchelfHook,
  inputs,
  lib,
  libgcc,
  stdenvNoCC,
  zlib,
}: let
  releasePin = "maa-cli-${stdenvNoCC.hostPlatform.system}";
  isLinux = stdenvNoCC.hostPlatform.isLinux;
in
  stdenvNoCC.mkDerivation {
    pname = "maa-cli";
    version = inputs._meta.${releasePin}.version or "unstable";
    src = inputs.${releasePin};

    strictDeps = true;
    nativeBuildInputs = lib.optionals isLinux [autoPatchelfHook];
    buildInputs = lib.optionals isLinux [
      libgcc
      zlib
    ];

    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;

    installPhase = ''
      runHook preInstall
      tar -xzf "$src" maa licenses.md
      install -Dm755 maa "$out/bin/maa"
      install -Dm644 licenses.md "$out/share/doc/maa-cli/licenses.md"
      runHook postInstall
    '';

    doInstallCheck = stdenvNoCC.buildPlatform.canExecute stdenvNoCC.hostPlatform;
    installCheckPhase = ''
      runHook preInstallCheck
      "$out/bin/maa" --version
      runHook postInstallCheck
    '';

    meta = {
      description = "Command line tool for MaaAssistantArknights";
      homepage = "https://github.com/MaaAssistantArknights/maa-cli";
      license = lib.licenses.agpl3Only;
      sourceProvenance = [lib.sourceTypes.binaryNativeCode];
      mainProgram = "maa";
      platforms = [
        "aarch64-darwin"
        "x86_64-linux"
      ];
    };
  }
