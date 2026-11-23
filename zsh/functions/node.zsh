# ---- nodev: switch Node.js versions with n (brew install n) ----
# nodev                   active version, installed versions, latest LTS / current
# nodev <version>         install if missing and switch: 24, 24.19, 24.19.0, lts, latest, current
# nodev pick              choose one with fzf: installed versions, then any released version to install
# nodev auto              the version the current project asks for (.nvmrc, .node-version, package.json engines)
# nodev rm <version>      remove an installed version (not the active one)
# n keeps every version in /usr/local/n/versions/node and copies the active one to /usr/local/bin
# (editors, GUI apps; needs sudo). Terminals use the version pinned on PATH in ~/.zshrc
# (export PATH="/usr/local/n/versions/node/<version>/bin:$PATH"): a switch rewrites that line and
# this shell's PATH, so every new terminal gets the same one. Terminals already open keep theirs.

nodev() {
  local dir=/usr/local/n/versions/node
  command -v n >/dev/null || { echo "n is not installed: brew install n"; return 1; }
  case ${1:-} in
    '')
      local active=$(node -v 2>/dev/null) v
      echo "active  ${active:-none}  ($(command -v node))"
      echo "pinned  $(perl -ne 'print "v$1" if m{/usr/local/n/versions/node/([^/]+)/bin}' ~/.zshrc) in ~/.zshrc · global $(/usr/local/bin/node -v 2>/dev/null) in /usr/local/bin"
      echo "installed:"
      for v in ${(f)"$(ls $dir 2>/dev/null | sort -V)"}; do
        [[ v$v == $active ]] && echo "  ● $v" || echo "    $v"
      done
      echo "latest lts  $(n --lts 2>/dev/null)"
      ;;
    pick)
      # installed first, then every released version (from 18 up) to install; typing a version that
      # is not listed and pressing enter uses what was typed
      local cur=$(node -v 2>/dev/null) out choice
      out=$( { ls $dir | sort -rV | while read -r v; do [[ v$v == $cur ]] && echo "$v  ● active" || echo "$v  installed"; done
               echo "lts  $(n --lts 2>/dev/null)"; echo "auto  project version"
               n lsr --all 2>/dev/null | grep -vE 'alpha|beta|rc' | grep -vxF -f <(ls $dir) | awk -F. '$1 >= 18 { print $0 "  install" }'; } \
             | fzf --height=60% --reverse --print-query --prompt="node > " --header="installed first, then versions to install · type any version + enter")
      (( $? == 130 )) && return   # esc; 1 = no match, then the typed version is used
      choice=${${(f)out}[2]:-${${(f)out}[1]}}
      [ -n "$choice" ] && nodev ${choice%% *}
      ;;
    rm|remove)
      [ -n "${2:-}" ] || { echo "usage: nodev rm <version>"; return 1; }
      # the highest installed version matching what was typed: 24.1 -> 24.1.0
      local v=$(ls $dir | sort -V | grep -E "^${2//./\\.}(\\.|\$)" | tail -1)
      [ -n "$v" ] || { echo "❌ no installed version matches $2"; return 1; }
      [[ v$v == $(node -v 2>/dev/null) ]] && { echo "❌ $v is active; switch first"; return 1; }
      sudo n rm "$v" && echo "removed $v"
      ;;
    *)
      local before=$(node -v 2>/dev/null) target=$1
      [[ $target == latest ]] && target=current
      # globals of the version being left, to say what to reinstall
      local -a globals=(${(f)"$(npm ls -g --depth=0 --parseable 2>/dev/null | tail -n +2 | xargs -n1 basename 2>/dev/null)"})
      if [[ $target == auto ]]; then sudo n auto || return 1; else sudo n "$target" || return 1; fi
      local after=$(/usr/local/bin/node -v)
      local bin=$dir/${after#v}/bin
      [ -x $bin/node ] || { echo "❌ $bin/node not found"; return 1; }
      # pin it for every new terminal, and for this one
      perl -pi -e "s{/usr/local/n/versions/node/[^/]+/bin}{$bin}" ~/.zshrc
      path=($bin ${path:#$dir/*/bin})
      hash -r
      echo "node ${before:-none} → $(node -v) · npm $(npm -v) · pinned in ~/.zshrc (open terminals keep the old one until restarted)"
      local -a now=(${(f)"$(npm ls -g --depth=0 --parseable 2>/dev/null | tail -n +2 | xargs -n1 basename 2>/dev/null)"})
      local -a missing=(${globals:|now})
      missing=(${missing:#(npm|corepack)})
      (( ${#missing} )) && echo "global packages from $before not in $after: ${missing[*]} (sudo npm i -g ${missing[*]})"
      return 0
      ;;
  esac
}

# ---- gca: refresh the Google Artifact Registry tokens in ~/.npmrc (what `npm run auth:gca` does) ----
# google-artifactregistry-auth 3.5.0 (latest) crashes on Node 26 (its yargs 17 is CJS in an ESM package),
# so it runs on the newest installed Node below 26. Run it from the repo whose .npmrc names the registry
# (default: ~/Documents/GitHub/hpanel when the current directory has no .npmrc).
gca() {
  local dir=/usr/local/n/versions/node v
  v=$(ls $dir 2>/dev/null | sort -V | awk -F. '$1 < 26' | tail -1)
  [ -n "$v" ] || { echo "❌ no Node below 26 installed: nodev 24"; return 1; }
  local repo=$PWD; [ -f .npmrc ] || repo=~/Documents/GitHub/hpanel
  echo "google-artifactregistry-auth on node $v in $repo"
  ( cd "$repo" && PATH=$dir/$v/bin:$PATH npx -y google-artifactregistry-auth "$@" ) && echo "✓ tokens refreshed"
}

# wtdeps [dir]: node_modules for a worktree on the repo's .nvmrc Node (see dotfiles/bin/wtdeps)
wtdeps() { ~/Documents/GitHub/dotfiles/bin/wtdeps "$@"; }
