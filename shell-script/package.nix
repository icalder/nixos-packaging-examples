# https://www.reddit.com/r/NixOS/comments/1fls541/a_good_guide_on_how_to_create_a_flake_based/

{ 
  version,
  lib,
  stdenv,
  makeWrapper,
  # receives(*) pkgs.curl
  # curl,
  # can be overridden with `yourPackage.override { enableSomething = true; }`
  # enableSomething ? false
}: let
  inherit (lib) makeBinPath;
in
  stdenv.mkDerivation (finalAttrs: {
    ## Metadata
      name = "special-hello";
      inherit version;

      ## Source
      # This adds our shell script directly to the nix store. I'd advise
      # against doing this in practice, but rather using the tarball or
      # source directory that you're packaging. If we didn't import the
      # file directly, we could completely skip the `unpackCmd` below.
      #
      # If your script is tiny enough that you don't need all this
      # packaging, just use `writeShellApplication` instead, but this
      # derivation is written for educational purposes!
      src = ./special-hello.sh;
      ##

      ## Dependencies
      #
      # See also https://nixos.org/manual/nixpkgs/stable/#variables-specifying-dependencies
      # Fair warning, this is all about cross-compilation, which you
      # hardly care about for shell scripts.
      #
      # `nativeBuildInputs` are the build inputs that will run on the
      # build host natively, and are expected to create files that will
      # run on the target host.
      #
      # The distinction is practically pointless for `makeWrapper`,
      # because it produces shell scripts that are target-independent, but
      # for completeness' sake I split it out.
      nativeBuildInputs = [makeWrapper];

      # These are the build inputs that are actually expected to run on
      # the target host.
      #
      # *Normally* nix will inspect the output, and make sure that any of
      # these whose paths end up in the output will also be installed as
      # runtime dependencies. Since we're packaging a shell script,
      # however, this doesn't work, because we rely on $PATH, so we need
      # to use `makeWrapper`.
      #
      # I still like putting `buildInputs` in these kinds of packages
      # because it's very explicit, and who knows, maybe one day nix will
      # be smart enough to propagate these kinds of dependencies.
      buildInputs = [];
      #
      # I get these wrong all the time, so if @Nobbz comes and scolds me,
      # sorry!
      ##

      ## Source unpacking
      # Nix will assume we are using a tarball of some sort by default,
      # and try to unpack the shell script, which obviously fails, so we
      # need to handle this ourselves.
      #
      # A real shell script we want to package probably comes with a
      # directory, likely bundled in a tarball, so this wouldn't normally
      # be necessary.
      #
      # See also https://nixos.org/manual/nixpkgs/stable/#ssec-unpack-phase
      unpackCmd = ''
        # $curSrc is the variable that contains the path to our source.
        mkdir src

        # We rename the file here, because when nix adds files to the
        # store it adds a hash, which obviously we don't want for our
        # shell script.
        cp $curSrc src/special-hello.sh
      '';
      ##

      # Note that we don't have a build phase. You'd think that we would
      # need one to patch our shebang, but actually,
      # `stdenv.mkDerivation` patches all shebangs it can find by
      # default in the `fixupPhase` (which comes after the build phase),
      # so we don't have to worry about patching shebangs.
      #
      # See also https://nixos.org/manual/nixpkgs/stable/#ssec-fixup-phase

      ## Installation
      installPhase = ''
        # Before we wrap it, we need to actually install our script.
        #
        # For reference, -D creates leading directories, and m755 makes
        # it root-read-write-exec, all other users read-exec. This is
        # pretty standard for binaries, because this allows root to
        # easily delete the file if need-be.
        #
        # In practice, on NixOS, the file will be read-only for all
        # users, but it's the thought that counts.
        #
        # See also `man install`
        #
        install -Dm755 special-hello.sh $out/bin/special-hello.sh

        # This is where we create the wrapping script that sets PATH.
        #
        # Note the single quotes around our makeBinPath - after all, this
        # is just an argument to a binary executed by bash. While nix
        # paths can technically never result in splitting, this makes it
        # very explicit that we're putting something in bash args that may
        # need escaping otherwise.
        #
        # See also https://nixos.org/manual/nixpkgs/stable/#fun-wrapProgram
        #
        wrapProgram $out/bin/special-hello.sh --prefix PATH : '${makeBinPath finalAttrs.buildInputs}'
      '';
      ##
  })
