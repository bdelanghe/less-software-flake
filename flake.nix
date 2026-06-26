{
  description = "Nix flakes for georgemandis' less.software suite (Zig CLIs over native macOS APIs)";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    # Every tool links macOS system frameworks, so the suite is macOS-only.
    flake-utils.lib.eachSystem [ "aarch64-darwin" "x86_64-darwin" ] (system:
      let
        pkgs = import nixpkgs { inherit system; };
        lib = pkgs.lib;

        # All of these are zig >= 0.16 (the nixpkgs default), declare zero
        # package dependencies (fully offline build), and ship a build.zig with
        # a `-Dmacos-sdk=<path>` option on its cross-compile path. We drive that
        # path with a same-arch `-Dtarget=<arch>-macos` so zig resolves libobjc
        # and *all* linked frameworks from the SDK sysroot -- no need to
        # enumerate frameworks per tool. (See the tezcatl flake for the
        # write-up of why this is needed inside the Nix sandbox.)
        sdk = pkgs.apple-sdk.sdkroot;
        zigArch = if system == "aarch64-darwin" then "aarch64" else "x86_64";

        mkZigMacTool = { pname, version, hash, description }:
          pkgs.stdenv.mkDerivation {
            inherit pname version;

            src = pkgs.fetchFromGitHub {
              owner = "georgemandis";
              repo = pname;
              tag = "v${version}";
              inherit hash;
            };

            nativeBuildInputs = [ pkgs.zig.hook ];

            zigBuildFlags = [
              "-Doptimize=ReleaseFast"
              "-Dtarget=${zigArch}-macos"
              "-Dmacos-sdk=${sdk}"
            ];

            meta = {
              inherit description;
              homepage = "https://github.com/georgemandis/${pname}";
              license = lib.licenses.mit;
              mainProgram = pname;
              platforms = lib.platforms.darwin;
            };
          };

        # name -> { version, hash, description }. Pinned to each tool's latest
        # release tag (the in-tree build.zig.zon version is not always bumped).
        suite = {
          cacophony = {
            version = "0.1.1";
            hash = "sha256-drO18Z5g0moa9/IgAl5X+wv2e8XPx01GOAoj+FGLmPw=";
            description = "Sound classification CLI powered by native macOS SoundAnalysis";
          };
          copycat = {
            version = "0.4.4";
            hash = "sha256-3b4Q51sApdSZkPW/HgpC+mUtwVf+NtzUimCOE8Ey0QI=";
            description = "Cross-platform clipboard CLI and C ABI library";
          };
          fulton = {
            version = "0.3.2";
            hash = "sha256-xIKUHRlhTvr9grNtnqJVSyPW4nILaxxe4v2erfpoEBM=";
            description = "Cross-platform global keyboard shortcut daemon and C library";
          };
          lingua = {
            version = "0.2.1";
            hash = "sha256-bZlhLIPD8eNo9laufEcE5zhp9x0VCKAMEG8tiusTAlo=";
            description = "Natural language processing from the command line (macOS NaturalLanguage)";
          };
          loupe = {
            version = "0.4.0";
            hash = "sha256-KspNeE8UwFwXjv2O0NFPtS4IknWcLufSpoiJBGz/keA=";
            description = "Computer vision CLI -- detect faces, read text, scan barcodes via native OS APIs";
          };
          nearme = {
            version = "0.3.0";
            hash = "sha256-5V8MxSMYwOm1Q8Yb01Q9visTs+pIsFFu4QeOt+ymUOE=";
            description = "Search for places near you from the command line (macOS MapKit)";
          };
          poltergeist = {
            version = "0.2.0";
            hash = "sha256-tMRpR/zbKxVS40pU31EaMAOoIvuZhWlYfJ9fdEhYI50=";
            description = "Cross-platform accessibility CLI and library";
          };
          # spectacle 0.2.0 is excluded: its latest tag/HEAD does not compile
          # with zig 0.16 -- src/main.zig:258 references encoder.writeMicSamples,
          # which no longer exists (upstream breakage, not a packaging issue).
          # Re-add once georgemandis/spectacle builds again:
          #   spectacle = { version = "..."; hash = "..."; description =
          #     "Screen and system audio capture CLI using native OS APIs"; };
          stenographer = {
            version = "0.2.2";
            hash = "sha256-Pb7kOcfu/Unhfk79/BR9rMuQY853CpKqpOiNuRRTu20=";
            description = "Speech-to-text CLI powered by native macOS Speech Recognition";
          };
          whereami = {
            version = "0.3.3";
            hash = "sha256-8dkN+baTvroxk9+rWFKZe6DD0RrhVjT49Pwdzle8iZw=";
            description = "CLI that reports your location via system location services (macOS CoreLocation)";
          };
        };

        packages = lib.mapAttrs
          (pname: spec: mkZigMacTool (spec // { inherit pname; }))
          suite;
      in
      {
        packages = packages // {
          # Convenience aggregate: every tool under one prefix.
          default = pkgs.symlinkJoin {
            name = "less-software-suite";
            paths = lib.attrValues packages;
          };
        };
      });
}
