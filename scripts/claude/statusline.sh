#!/usr/bin/env bash
# Claude Code statusline: two lines, Catppuccin Mocha, width-aware.
export LC_ALL=C.UTF-8

# --- icons and colours (edit freely) ---
I_DIR=$''; I_BR=$''; I_PR=$''
fg() { printf '\e[38;2;%sm' "$1"; }
RST=$'\e[0m'
C_DIR=$(fg 137\;180\;250); C_GREEN=$(fg 166\;227\;161); C_YEL=$(fg 249\;226\;175)
C_TEAL=$(fg 148\;226\;213); C_MAUVE=$(fg 203\;166\;247); C_MUTED=$(fg 147\;153\;178)
C_DIM=$(fg 88\;91\;112); C_RED=$(fg 243\;139\;168); C_PEACH=$(fg 250\;179\;135)
C_TEXT=$(fg 205\;214\;244)

# --- parse input: one jq call, \x1f-separated so empty fields survive ---
S=$'\x1f'
input=$(cat)
out=$(printf '%s' "$input" | jq -r '
  def s: if type=="string" then gsub("[\u0001-\u001f\u007f-\u009f]";"") else "" end;
  def n: if type=="number" then round|tostring else "" end;
  [ ((.workspace.current_dir // .cwd)|s), (.model.display_name|s), (.effort.level|s),
    (.context_window.used_percentage|n), (.context_window.total_input_tokens|n),
    (.context_window.context_window_size|n),
    (.rate_limits.five_hour.used_percentage|n), (.rate_limits.five_hour.resets_at|n),
    (.rate_limits.seven_day.used_percentage|n), (.rate_limits.seven_day.resets_at|n),
    (.cost.total_lines_added|n), (.cost.total_lines_removed|n),
    (.pr.number|n), (.pr.url|s), (.pr.review_state|s), "end" ] | join("\u001f")' 2>/dev/null) || exit 0
[[ -n $out ]] || exit 0
IFS=$S read -r dir model effort ctx_pct tok size p5 r5 p7 r7 added removed prnum prurl prstate _ <<<"$out"

# Windows paths: forward slashes, and a HOME in the same C:/ form to match against
HOME=${USERPROFILE//\\//}; dir=${dir//\\//}; dir=${dir^}

avail=$(( ${COLUMNS:-120} - 4 )); printf -v now '%(%s)T' -1
[[ $dir == "$HOME" ]] && dir='~'; [[ -n $HOME && $dir == "$HOME"/* ]] && dir="~${dir#"$HOME"}"

# --- git: one status call ---
br=''; gp=''; gc=''
if [[ -n $dir ]]; then
  real=${dir/#\~/$HOME}
  if gout=$(timeout 1 git --no-optional-locks -C "$real" status --porcelain=v2 --branch 2>/dev/null); then
    oid=''; head=''; ab_a=0; ab_b=0; st=0; mo=0; un=0; cf=0
    while IFS= read -r l; do
      case $l in
        '# branch.oid '*) oid=${l#\# branch.oid } ;;
        '# branch.head '*) head=${l#\# branch.head } ;;
        '# branch.ab '*) t=${l#\# branch.ab +}; ab_a=${t%% *}; ab_b=${t##*-} ;;
        '? '*) ((un++)) ;;
        u\ *) ((cf++)) ;;
        [12]\ *) x=${l:2:1}; y=${l:3:1}; [[ $x != . ]] && ((st++)); [[ $y != . ]] && ((mo++)) ;;
      esac
    done <<<"$gout"
    [[ $head == '(detached)' ]] && head=${oid:0:7}
    br=${head//[[:cntrl:]]/}
    add() { gp+=" $2"; gc+=" $1$2$RST"; }
    ((st))  && add "$C_GREEN" "+$st"
    ((mo))  && add "$C_YEL" "~$mo"
    ((un))  && add "$C_YEL" "?$un"
    ((cf))  && add "$C_RED" "!$cf"
    ((ab_a)) && add "$C_TEAL" "↑$ab_a"
    ((ab_b)) && add "$C_TEAL" "↓$ab_b"
    [[ -z $gp ]] && add "$C_GREEN" "✓"
  fi
fi

# --- helpers ---
lvl() { # pct base-colour -> colour in $REPLY
  if ((10#$1 >= 90)); then REPLY=$C_RED; elif ((10#$1 >= 80)); then REPLY=$C_PEACH
  elif ((10#$1 >= 60)); then REPLY=$C_YEL; else REPLY=$2; fi
}
cd_fmt() { # epoch -> countdown in $REPLY ('' if unusable)
  REPLY=''; [[ $1 =~ ^[0-9]+$ ]] || return; local s=$(($1 - now)); ((s > 0)) || return
  local d=$((s / 86400)) h=$((s % 86400 / 3600)) m=$((s % 3600 / 60))
  if ((d)); then REPLY="${d}d${h}h"; elif ((h)); then printf -v REPLY '%dh%02d' "$h" "$m"
  else REPLY="$((m > 0 ? m : 1))m"; fi
}
human() { # tokens -> $REPLY
  local n=$1
  if ((n >= 999500)); then local t=$(((n + 50000) / 100000))
    if ((t % 10)); then REPLY="$((t / 10)).$((t % 10))M"; else REPLY="$((t / 10))M"; fi
  elif ((n >= 1000)); then REPLY="$(((n + 500) / 1000))k"; else REPLY=$n; fi
}
# P = plain text (width), C = coloured text.
sepr() { [[ -n $P ]] && { P+="  │  "; C+="  ${C_DIM}│${RST}  "; }; }

# --- line 1 ---
build1() {
  P=''; C=''
  [[ -n $dirv ]] && { P+="$I_DIR $dirv"; C+="$C_DIR$I_DIR $dirv$RST"; }
  if [[ -n $br ]]; then
    [[ -n $P ]] && { P+='   '; C+='   '; }
    P+="$I_BR $branchv$gp"; C+="$C_GREEN$I_BR $branchv$RST$gc"
  fi
  if ((pr)) && [[ -n $prnum ]]; then
    local col=$C_MUTED txt="$I_PR #$prnum"
    [[ $prstate == approved ]] && col=$C_GREEN; [[ $prstate == changes_requested ]] && col=$C_RED
    [[ -n $P ]] && { P+='   '; C+='   '; }
    P+=$txt
    if [[ $prurl == https://* ]]; then C+=$'\e]8;;'"$prurl"$'\a'"$col$txt$RST"$'\e]8;;\a'; else C+="$col$txt$RST"; fi
  fi
  if [[ -n $model ]]; then
    sepr; P+=$model; C+="$C_MAUVE$model$RST"
    if ((eff)) && [[ -n $effort ]]; then P+=" · $effort"; C+=" ${C_MUTED}· $effort$RST"; fi
  fi
}
over() { build1; ((${#P} > avail)); }
dirv=$dir; branchv=$br; eff=1; pr=1
base=${dir##*/}; [[ -z $base ]] && base=$dir
over && eff=0
over && pr=0
over && dirv=$base
over && [[ -n $br ]] && { n=${#branchv}; nn=$((n - ${#P} + avail)); ((nn < 4)) && nn=4; ((nn < n)) && branchv="${branchv:0:nn-1}…"; }
over && { n=${#dirv}; nn=$((n - ${#P} + avail)); ((nn < 2)) && nn=2; ((nn < n)) && dirv="…${dirv: -$((nn-1))}"; }
build1; L1=$C

# --- line 2 ---
build2() {
  P=''; C=''
  local pct=${ctx_pct:-0}; ((pct > 100)) && pct=100; ((pct < 0)) && pct=0
  local f=$(((pct * bw + 50) / 100)); ((pct > 0 && f < 1)) && f=1
  lvl "$pct" "$C_TEAL"; local col=$REPLY bar='' e='' i
  for ((i = 0; i < bw; i++)); do if ((i < f)); then bar+='▰'; else e+='▱'; fi; done
  P+="$bar$e $pct%"; C+="$col$bar$C_DIM$e$RST $col$pct%$RST"
  if ((tk)) && [[ -n $tok && -n $size ]]; then
    human "$tok"; local a=$REPLY; human "$size"; P+=" $a/$REPLY"; C+=" $C_MUTED$a/$REPLY$RST"
  fi
  local lab p r cdv
  for lab in 5h 7d; do
    if [[ $lab == 5h ]]; then p=$p5 r=$r5 cdv=$c5; else p=$p7 r=$r7 cdv=$c7; fi
    [[ -n $p ]] || continue
    sepr; lvl "$p" "$C_TEXT"; P+="$lab $p%"; C+="$C_MUTED$lab $REPLY$p%$RST"
    if ((cdv)); then cd_fmt "$r"; [[ -n $REPLY ]] && { P+=" ↻ $REPLY"; C+=" $C_MUTED↻ $REPLY$RST"; }; fi
  done
  if ((ln)) && ((${added:-0} + ${removed:-0} > 0)); then
    sepr; P+="+${added:-0} −${removed:-0}"; C+="$C_GREEN+${added:-0}$RST $C_RED−${removed:-0}$RST"
  fi
}
over2() { build2; ((${#P} > avail)); }
ln=1 tk=1 c7=1 c5=1 bw=10
over2 && ln=0
over2 && tk=0
over2 && c7=0
over2 && c5=0
over2 && bw=5
build2; L2=$C

printf '%s\n%s\n' "$L1" "$L2"
exit 0
