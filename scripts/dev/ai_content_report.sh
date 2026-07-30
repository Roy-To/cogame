#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEEDS="${COGAME_AI_REPORT_SEEDS:-101 202 303 404 505}"
TARGETS="${COGAME_AI_REPORT_TARGETS:-normal true fiction}"
PROFILES="${COGAME_AI_REPORT_PROFILES:-beginner balanced optimal}"
SLOT="${COGAME_AI_REPORT_SLOT:-54}"

rows_file="$(mktemp)"
cards_file="$(mktemp)"
relics_file="$(mktemp)"
trap 'rm -f "$rows_file" "$cards_file" "$relics_file"' EXIT

for profile in $PROFILES; do
  for target in $TARGETS; do
    for seed in $SEEDS; do
      output="$(
        COGAME_SIM_SEED="$seed" \
        COGAME_SIM_SLOT="$SLOT" \
        COGAME_SIM_VERIFY_RELOAD=0 \
        COGAME_SIM_SKIP_TUTORIAL=1 \
        COGAME_SIM_ROUTE_TARGET="$target" \
        COGAME_SIM_AI_PROFILE="$profile" \
        "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd
      )"
      ending="$(awk '/^ending /{print $2}' <<<"$output" | tail -n 1)"
      route="$(awk '/^final_route /{print $2}' <<<"$output" | tail -n 1)"
      turns="$(awk '/^avg_battle_turns /{print $2}' <<<"$output" | tail -n 1)"
      max_turns="$(awk '/^max_battle_turns /{print $2}' <<<"$output" | tail -n 1)"
      summary="$(awk '/^day /{print $0}' <<<"$output" | tail -n 1)"
      hp="$(awk '{for(i=1;i<=NF;i++) if($i=="hp") print $(i+1)}' <<<"$summary")"
      retire="$(awk '{for(i=1;i<=NF;i++) if($i=="retire_count") print $(i+1)}' <<<"$summary")"
      deck_profile="$(awk '/^deck_profile /{print $0}' <<<"$output" | tail -n 1)"
      attack="$(awk '{for(i=1;i<=NF;i++) if($i=="attack") print $(i+1)}' <<<"$deck_profile")"
      skill="$(awk '{for(i=1;i<=NF;i++) if($i=="skill") print $(i+1)}' <<<"$deck_profile")"
      memory="$(awk '{for(i=1;i<=NF;i++) if($i=="memory") print $(i+1)}' <<<"$deck_profile")"
      curse="$(awk '{for(i=1;i<=NF;i++) if($i=="curse") print $(i+1)}' <<<"$deck_profile")"
      damage="$(awk '{for(i=1;i<=NF;i++) if($i=="damage") print $(i+1)}' <<<"$deck_profile")"
      block="$(awk '{for(i=1;i<=NF;i++) if($i=="block") print $(i+1)}' <<<"$deck_profile")"
      printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" "$profile" "$target" "$seed" "${ending:-unknown}" "${route:-none}" "${turns:-0}" "${max_turns:-0}" "${hp:-0}" "${retire:-0}" "${attack:-0}" "${skill:-0}" "${memory:-0}" "${curse:-0}" "${damage:-0}" "${block:-0}" >>"$rows_file"
      deck_ids="$(awk '/^deck_ids /{print $2}' <<<"$output" | tail -n 1)"
      relic_ids="$(awk '{for(i=1;i<=NF;i++) if($i=="relic_ids") print $(i+1)}' <<<"$summary")"
      tr ',' '\n' <<<"$deck_ids" | awk -v p="$profile" -v t="$target" -v s="$seed" 'NF {print p "\t" t "\t" s "\t" $1}' >>"$cards_file"
      tr ',' '\n' <<<"$relic_ids" | awk -v p="$profile" -v t="$target" -v s="$seed" 'NF {print p "\t" t "\t" s "\t" $1}' >>"$relics_file"
    done
  done
done

echo "== AI Profile Aggregate =="
echo -e "profile\ttarget\truns\twins\ttarget_routes\tavg_turns\tmax_turns\tavg_hp\tavg_retires\tavg_attack\tavg_skill\tavg_memory\tavg_curse\tavg_damage\tavg_block"
awk -F '\t' '
  { key=$1 FS $2; n[key]++; wins[key]+=($4 ~ /_clear$/); routes[key]+=($5==$2); turns[key]+=$6; if($7>max[key])max[key]=$7; hp[key]+=$8; retire[key]+=$9; atk[key]+=$10; skill[key]+=$11; mem[key]+=$12; curse[key]+=$13; dmg[key]+=$14; block[key]+=$15 }
  END { for(key in n) printf "%s\t%d\t%d\t%d\t%.2f\t%d\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\n", key,n[key],wins[key],routes[key],turns[key]/n[key],max[key],hp[key]/n[key],retire[key]/n[key],atk[key]/n[key],skill[key]/n[key],mem[key]/n[key],curse[key]/n[key],dmg[key]/n[key],block[key]/n[key] }
' "$rows_file" | sort -k1,1 -k2,2

echo "== Card Final-Deck Frequency =="
echo -e "card_id\truns_present\ttotal_copies"
awk -F '\t' '{ key=$1 SUBSEP $2 SUBSEP $3 SUBSEP $4; if(!seen[key]++){present[$4]++} copies[$4]++ } END {for(id in copies) print id "\t" present[id] "\t" copies[id]}' "$cards_file" | sort -k2,2nr -k3,3nr -k1,1

echo "== Relic Acquisition Frequency =="
echo -e "relic_id\truns_present"
awk -F '\t' '{ key=$1 SUBSEP $2 SUBSEP $3 SUBSEP $4; if(!seen[key]++)present[$4]++ } END {for(id in present) print id "\t" present[id]}' "$relics_file" | sort -k2,2nr -k1,1

echo "== Card Outcome Correlation =="
echo -e "card_id\truns\twin_rate\tavg_final_hp\tavg_battle_turns"
awk -F '\t' '
  FNR==NR {key=$1 SUBSEP $2 SUBSEP $3; win[key]=($4 ~ /_clear$/); turns[key]=$6; hp[key]=$8; next}
  {key=$1 SUBSEP $2 SUBSEP $3; unique=key SUBSEP $4; if(seen[unique]++)next; id=$4; n[id]++; wins[id]+=win[key]; turn_sum[id]+=turns[key]; hp_sum[id]+=hp[key]}
  END {for(id in n)printf "%s\t%d\t%.4f\t%.2f\t%.2f\n",id,n[id],wins[id]/n[id],hp_sum[id]/n[id],turn_sum[id]/n[id]}
' "$rows_file" "$cards_file" | sort -k3,3nr -k2,2nr -k1,1

echo "== Relic Outcome Correlation =="
echo -e "relic_id\truns\twin_rate\tavg_final_hp\tavg_battle_turns"
awk -F '\t' '
  FNR==NR {key=$1 SUBSEP $2 SUBSEP $3; win[key]=($4 ~ /_clear$/); turns[key]=$6; hp[key]=$8; next}
  {key=$1 SUBSEP $2 SUBSEP $3; unique=key SUBSEP $4; if(seen[unique]++)next; id=$4; n[id]++; wins[id]+=win[key]; turn_sum[id]+=turns[key]; hp_sum[id]+=hp[key]}
  END {for(id in n)printf "%s\t%d\t%.4f\t%.2f\t%.2f\n",id,n[id],wins[id]/n[id],hp_sum[id]/n[id],turn_sum[id]/n[id]}
' "$rows_file" "$relics_file" | sort -k3,3nr -k2,2nr -k1,1

echo "== Cards Never Present In Final Decks =="
comm -23 <(jq -r '.[].id' data/cards.json | sort -u) <(awk -F '\t' '{print $4}' "$cards_file" | sort -u)

echo "== Relics Never Acquired =="
comm -23 <(jq -r '.[].id' data/relics.json | sort -u) <(awk -F '\t' '{print $4}' "$relics_file" | sort -u)
