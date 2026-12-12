# Dev shell. Gephi is pkgs.gephi. Python is the Nix interpreter, not the OS one.
# The X server path (host DISPLAY, else TigerVNC + noVNC) follows ../mmi_cad_dev.
{
  pkgs,
}:
let
  pythonBin = "${pkgs.python3}/bin/python3";

  xkbExport =
    if pkgs.stdenv.isLinux then
      ''
        export GEPHI_XKB_ROOT="${pkgs.xkeyboard_config}/share/X11/xkb"
      ''
    else
      "";

  linuxGui = if pkgs.stdenv.isLinux then [
    pkgs.tigervnc
    pkgs.novnc
    pkgs.python3Packages.websockify
    pkgs.xorg.xauth
    pkgs.xorg.xset
    pkgs.xorg.xsetroot
    pkgs.xorg.xkbcomp
    pkgs.openbox
    pkgs.libglvnd
    pkgs.mesa
    pkgs.xdotool
  ] else [ ];

  quietManifest = pkgs.writeText "gephi-ic-quiet.mf" ''
    Premain-Class: gephiic.QuietDialogs
  '';

  # Gephi 0.10.1 has no flag to skip the import confirmation. This agent accepts
  # it off-screen, and also closes the welcome and new-release dialogs if the
  # preference files below are ignored.
  quietJar = pkgs.stdenv.mkDerivation {
    pname = "gephi-ic-quiet";
    version = "1";
    src = ./quiet;
    nativeBuildInputs = [ pkgs.jdk11 ];
    dontConfigure = true;
    buildPhase = ''
      runHook preBuild
      mkdir -p classes
      javac --release 11 -d classes gephiic/QuietDialogs.java
      jar cfm quiet.jar ${quietManifest} -C classes .
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      mkdir -p $out/share
      cp quiet.jar $out/share/quiet.jar
      runHook postInstall
    '';
  };

  resolveRoot = ''
    resolve_gephi_ic_root() {
      if [ -n "''${GEPHI_IC_ROOT:-}" ] && [ -f "''${GEPHI_IC_ROOT}/backend/iscas.py" ]; then
        printf '%s\n' "''${GEPHI_IC_ROOT}"
        return 0
      fi
      local dir="''${PWD}"
      while [ -n "$dir" ] && [ "$dir" != "/" ]; do
        if [ -f "$dir/backend/iscas.py" ] && [ -d "$dir/database/iscas85" ]; then
          printf '%s\n' "$dir"
          return 0
        fi
        dir="$(dirname "$dir")"
      done
      echo "gephi-ic: could not find backend/iscas.py" >&2
      echo "Set GEPHI_IC_ROOT to the repo root or run from the project tree." >&2
      return 1
    }
  '';

  exportAppEnv = ''
    ${resolveRoot}
    if ! GEPHI_IC_ROOT="$(resolve_gephi_ic_root)"; then
      exit 1
    fi
    export GEPHI_IC_ROOT
    export PYTHONNOUSERSITE=1
    export PYTHONDONTWRITEBYTECODE=1
    export PYTHONUNBUFFERED=1
    export PYTHONPATH="''${GEPHI_IC_ROOT}/backend''${PYTHONPATH:+:''${PYTHONPATH}}"
    export GEPHI_IC_PYTHON="${pythonBin}"
    export GEPHI_IC_DB="''${GEPHI_IC_DB:-''${GEPHI_IC_ROOT}/database/iscas85.sqlite}"
    export GEPHI_IC_GEXF="''${GEPHI_IC_GEXF:-''${GEPHI_IC_ROOT}/database/gexf}"
    export GEPHI_BIN="${pkgs.gephi}/bin/gephi"
    export GEPHI_QUIET_JAR="${quietJar}/share/quiet.jar"
    export SSL_CERT_FILE="${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt"
    ${pkgs.lib.optionalString pkgs.stdenv.isLinux ''
      export GEPHI_MESA_LIB="${pkgs.libglvnd}/lib:${pkgs.mesa}/lib"
      export GEPHI_MESA_DRI="${pkgs.mesa}/lib/dri"
      export GEPHI_EGL_VENDOR="${pkgs.mesa}/share/glvnd/egl_vendor.d/50_mesa.json"
    ''}
    ${xkbExport}
    export PATH="${pkgs.python3}/bin:${pkgs.gephi}/bin:${pkgs.curl}/bin:$PATH"
  '';

  load = pkgs.writeShellScriptBin "gephi-ic-load" ''
    set -euo pipefail
    ${exportAppEnv}
    exec "${pythonBin}" "''${GEPHI_IC_ROOT}/backend/iscas.py"
  '';

  openGraph = pkgs.writeShellScriptBin "gephi-ic-open" ''
    set -euo pipefail
    ${exportAppEnv}
    display="''${GEPHI_IC_ROOT}/devops/x11/start-display.sh"
    if [ ! -f "$display" ]; then
      echo "gephi-ic: missing $display" >&2
      exit 1
    fi
    if grep -q $'\r' "$display" 2>/dev/null; then
      tmp="''${display}.lf.$$"
      tr -d '\r' < "$display" > "$tmp" && mv -f "$tmp" "$display"
    fi
    # shellcheck source=x11/start-display.sh
    . "$display"
    arg="''${1:-c880}"
    case "$arg" in
      *.gexf|/*|./*|../*)
        gexf="$arg"
        ;;
      *)
        gexf="''${GEPHI_IC_GEXF}/''${arg}.gexf"
        ;;
    esac
    if [ ! -f "$gexf" ]; then
      echo "gephi-ic: missing $gexf" >&2
      echo "gephi-ic: run gephi-ic-load first." >&2
      exit 1
    fi
    if [ ! -x "''${GEPHI_BIN:-}" ]; then
      echo "gephi-ic: Nix Gephi is missing at ''${GEPHI_BIN:-unset}." >&2
      echo "gephi-ic: run ./run.sh so pkgs.gephi provides it." >&2
      exit 1
    fi
    trap gephi_x_cleanup EXIT
    trap 'gephi_x_cleanup; exit 130' INT
    trap 'gephi_x_cleanup; exit 143' TERM
    trap 'gephi_x_cleanup; exit 143' HUP
    gephi_start_display
    if [ -n "''${GEPHI_NOVNC_URL:-}" ]; then
      info "Gephi window: ''${GEPHI_NOVNC_URL}"
    else
      info "Gephi window on DISPLAY=''${DISPLAY}"
    fi
    userdir="''${GEPHI_IC_ROOT}/.gephi-user"
    prefs="$userdir/config/Preferences"
    mkdir -p \
      "$prefs/org/gephi/branding" \
      "$prefs/org/gephi/desktop" \
      "$prefs/org/gephi/welcome" \
      "$prefs/org/gephi/desktopbranding"
    # NbPreferences path is the module code-name. Gephi's modules use either
    # the Java package or the Maven id, so write both.
    printf '%s\n' 'WelcomeScreen_Open_Startup=false' \
      | tee \
        "$prefs/org/gephi/desktop/welcome.properties" \
        "$prefs/org/gephi/welcome/screen.properties" \
        "$prefs/org/gephi/welcomescreen.properties" \
        >/dev/null
    printf '%s\n' 'check_latest_version=false' \
      | tee \
        "$prefs/org/gephi/branding/desktop.properties" \
        "$prefs/org/gephi/desktop/branding.properties" \
        "$prefs/org/gephi/desktopbranding.properties" \
        >/dev/null
    printf '%s\n' 'ReportPanel_autoscale=true' \
      > "$prefs/org/gephi/desktop/importer.properties"
    # Overview hides node labels unless this preference is set before the
    # workspace view is created. Gephi reads it from the visualization module.
    for vizpref in \
      "$prefs/org/gephi/visualization.properties" \
      "$prefs/org/gephi/visualization/impl.properties"
    do
      mkdir -p "$(dirname "$vizpref")"
      touch "$vizpref"
      grep -q '^VizConfig.defaultShowNodeLabels=' "$vizpref" \
        || printf '%s\n' 'VizConfig.defaultShowNodeLabels=true' >> "$vizpref"
    done
    # Welcome is not modal. Unmap it at the X server so it is gone even when
    # Swing's close button only calls setVisible(false), which Linux ignores.
    # Import report is modal: Return accepts it so the graph still loads.
    dismiss_pid=""
    if command -v xdotool >/dev/null 2>&1; then
      (
        i=0
        while [ "$i" -lt 300 ]; do
          i=$((i + 1))
          for id in $(xdotool search --onlyvisible --name '^Welcome$' 2>/dev/null || true); do
            xdotool windowunmap "$id" >/dev/null 2>&1 || true
          done
          for id in $(xdotool search --onlyvisible --name '^Welcome to Gephi$' 2>/dev/null || true); do
            xdotool windowunmap "$id" >/dev/null 2>&1 || true
          done
          for id in $(xdotool search --onlyvisible --name '^New release of Gephi' 2>/dev/null || true); do
            xdotool key --window "$id" Escape >/dev/null 2>&1 || true
          done
          for id in $(xdotool search --onlyvisible --name '^Import report$' 2>/dev/null || true); do
            xdotool key --window "$id" Return >/dev/null 2>&1 || true
          done
          sleep 0.05
        done
      ) &
      dismiss_pid=$!
    fi
    trap 'if [ -n "''${dismiss_pid:-}" ]; then kill "$dismiss_pid" 2>/dev/null || true; fi; gephi_x_cleanup' EXIT
    trap 'if [ -n "''${dismiss_pid:-}" ]; then kill "$dismiss_pid" 2>/dev/null || true; fi; gephi_x_cleanup; exit 130' INT
    trap 'if [ -n "''${dismiss_pid:-}" ]; then kill "$dismiss_pid" 2>/dev/null || true; fi; gephi_x_cleanup; exit 143' TERM
    trap 'if [ -n "''${dismiss_pid:-}" ]; then kill "$dismiss_pid" 2>/dev/null || true; fi; gephi_x_cleanup; exit 143' HUP
    # pkgs.gephi links JOGL against Nix Mesa. A VM GPU leaves the overview
    # on "Initializing...". llvmpipe is the software driver from that Mesa.
    export LIBGL_ALWAYS_SOFTWARE=true
    export GALLIUM_DRIVER=llvmpipe
    export MESA_LOADER_DRIVER_OVERRIDE=llvmpipe
    # JOGL asks for a desktop GL profile. A VM GPU often reports a version
    # too old, and the overview then stays blank.
    export MESA_GL_VERSION_OVERRIDE=3.3
    export MESA_GLSL_VERSION_OVERRIDE=330
    unset GTK_MODULES || true
    if [ -n "''${GEPHI_MESA_DRI:-}" ]; then
      export LIBGL_DRIVERS_PATH="''${GEPHI_MESA_DRI}"
      export LD_LIBRARY_PATH="''${GEPHI_MESA_LIB}''${LD_LIBRARY_PATH:+:}''${LD_LIBRARY_PATH:-}"
    fi
    if [ -n "''${GEPHI_EGL_VENDOR:-}" ]; then
      export __EGL_VENDOR_LIBRARY_FILENAMES="''${GEPHI_EGL_VENDOR}"
    fi
    info "Opening $gexf"
    set +e
    # A bare path after --nosplash/--userdir is ignored ("Ignored unknown option").
    # The launcher only accepts files through --open.
    "''${GEPHI_BIN}" --nosplash --userdir "$userdir" \
      -J-javaagent:"''${GEPHI_QUIET_JAR}" \
      -J--add-opens=java.desktop/sun.awt.X11=ALL-UNNAMED \
      --open "$gexf"
    status=$?
    set -e
    exit "$status"
  '';

  shell = pkgs.mkShell {
    packages = [
      pkgs.python3
      pkgs.gephi
      load
      openGraph
      pkgs.cacert
      pkgs.curl
      pkgs.git
      pkgs.coreutils
      pkgs.gawk
      pkgs.gnused
      pkgs.gnugrep
      pkgs.which
      pkgs.procps
    ] ++ linuxGui;

    shellHook = ''
      ${exportAppEnv}
      echo "ISCAS'85 Gephi shell"
      echo "  Python: ${pythonBin}"
      echo "  Gephi: ${pkgs.gephi}/bin/gephi"
      echo "  Repo root: $GEPHI_IC_ROOT"
      echo "  Database: $GEPHI_IC_DB"
      echo "  gephi-ic-load — build the SQLite database and GEXF files"
      echo "  gephi-ic-open c880 — open a netlist in the Gephi window"
      echo "  Display: desktop X when DISPLAY works, otherwise Nix Xvnc + noVNC"
    '';
  };
in
{
  inherit
    load
    openGraph
    shell
    ;
}
