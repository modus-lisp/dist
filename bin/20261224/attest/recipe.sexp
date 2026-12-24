;;; /build/recipe.sexp -- written by scripts/make-release-archive.py; read as DATA
(:modus-release-recipe 1
 :repos (("cairn" . "b2f7d27f7586be6cd78fb3e55d2abd1dc98d8c4b")
         ("cl-transport" . "19394b9ca11c128812ab45631c9e82eec31117b9")
         ("conch" . "f3f96fed4d71f15312e5e382737e01f3cc88d02e")
         ("cram" . "b5715949a63c2f630a64212450c455a71b4b7fd8")
         ("kiln" . "23d2d5cbdef46cbeb92e059144993c911ac23d5b")
         ("modus" . "9bf290ffc9b4140468ade5a992c9bda1ace026b2")
         ("natrium" . "d0b1b4c8cc7b2c5779c0b299efb15ddbfbe1901b")
         ("seal" . "cee7d39c0d9c016731a1d6f5c70d933e8e1b6aff")
         ("vessel" . "af2d462ffa7be38ee1b8867f8f18ac87df087319"))
 :targets (
  ("linux-x64" :script "mvm/build-generic-cli.lisp" :root "/modus/"
   :env (("MODUS_SOURCE_COMMIT" . "9bf290ffc9b4140468ade5a992c9bda1ace026b2")
         ("MODUS_BUILD_ID" . "163522831")
         ("MODUS_CLI_OUT" . "/out/modus-linux-x64"))
   :outputs ("/out/modus-linux-x64"))
  ("windows-x64" :script "mvm/build-win64-cli.lisp" :root "/modus/"
   :env (("MODUS_SOURCE_COMMIT" . "9bf290ffc9b4140468ade5a992c9bda1ace026b2")
         ("MODUS_BUILD_ID" . "163522831")
         ("MODUS_WIN64_OUT" . "/out/modus-windows-x64.exe"))
   :outputs ("/out/modus-windows-x64.exe"))
  ("macos-arm64" :script "../vessel/host/build/build-macos-cli.lisp" :root "/modus/"
   :env (("MODUS_SOURCE_COMMIT" . "9bf290ffc9b4140468ade5a992c9bda1ace026b2")
         ("MODUS_BUILD_ID" . "163522831")
         ("MODUS_MACOS_OUT" . "/out/modus-macos-arm64"))
   :outputs ("/out/modus-macos-arm64"))
  ("linux-arm64" :script "mvm/build-aarch64-cli.lisp" :root "/modus/"
   :env (("MODUS_SOURCE_COMMIT" . "9bf290ffc9b4140468ade5a992c9bda1ace026b2")
         ("MODUS_BUILD_ID" . "163522831")
         ("MODUS_CLI_OUT" . "/out/modus-linux-arm64"))
   :outputs ("/out/modus-linux-arm64"))
  ("web" :script "mvm/build-web.lisp" :root "/modus/"
   :env (("MODUS_SOURCE_COMMIT" . "9bf290ffc9b4140468ade5a992c9bda1ace026b2")
         ("MODUS_BUILD_ID" . "163522831")
         ("MODUS_NO_JIT" . "1")
         ("MODUS_WEB_OUT" . "/out/modus.mvmw"))
   :outputs ("/out/modus.mvmw"))
  ("builder-linux-x64" :script "mvm/build-generic-cli.lisp" :root "/modus/"
   :env (("MODUS_SOURCE_COMMIT" . "9bf290ffc9b4140468ade5a992c9bda1ace026b2")
         ("MODUS_BUILD_ID" . "163522831")
         ("MODUS_BUILDER" . "1")
         ("MODUS_NARROW_STRINGS" . "1")
         ("MODUS_CLI_OUT" . "/out/modus-builder-linux-x64"))
   :outputs ("/out/modus-builder-linux-x64"))
  ("builder-windows-x64" :script "mvm/build-win64-cli.lisp" :root "/modus/"
   :env (("MODUS_SOURCE_COMMIT" . "9bf290ffc9b4140468ade5a992c9bda1ace026b2")
         ("MODUS_BUILD_ID" . "163522831")
         ("MODUS_BUILDER" . "1")
         ("MODUS_NARROW_STRINGS" . "1")
         ("MODUS_WIN64_OUT" . "/out/modus-builder-windows-x64.exe"))
   :outputs ("/out/modus-builder-windows-x64.exe"))
  ("kiln-windows-x64" :script "mvm/build-kiln-windows.lisp" :root "/modus/"
   :env (("MODUS_SOURCE_COMMIT" . "9bf290ffc9b4140468ade5a992c9bda1ace026b2")
         ("MODUS_BUILD_ID" . "163522831")
         ("MODUS_BUILDER" . "1")
         ("MODUS_NARROW_STRINGS" . "1")
         ("MODUS_KILN_OUT" . "/out/modus-kiln-windows-x64.exe"))
   :outputs ("/out/modus-kiln-windows-x64.exe"))))
