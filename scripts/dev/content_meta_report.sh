#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"
GODOT_BIN="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
SEED_START="${COGAME_META_SEED_START:-1001}"
RUNS="${COGAME_META_RUNS:-100}"
SLOT="${COGAME_META_SLOT:-71}"
PROFILE="${COGAME_META_AI_PROFILE:-balanced}"
rows="$(mktemp)"
trap 'rm -f "$rows"' EXIT

for ((i=0; i<RUNS; i++)); do
  seed=$((SEED_START + i))
  output="$(COGAME_SIM_SEED="$seed" COGAME_SIM_SLOT="$SLOT" COGAME_SIM_VERIFY_RELOAD=0 COGAME_SIM_AI_PROFILE="$PROFILE" "$GODOT_BIN" --headless --path "$ROOT_DIR" -s res://scripts/dev/simulate_run.gd)"
  cards="$(awk '/^card_telemetry /{print substr($0,16)}' <<<"$output" | tail -1)"
  relics="$(awk '/^relic_telemetry /{print substr($0,17)}' <<<"$output" | tail -1)"
  ending="$(awk '/^ending /{print $2}' <<<"$output" | tail -1)"
  hp="$(awk '/^day /{for(i=1;i<=NF;i++)if($i=="hp")print $(i+1)}' <<<"$output" | tail -1)"
  jq -cn --argjson cards "$cards" --argjson relics "$relics" --arg seed "$seed" --arg ending "$ending" --arg hp "${hp:-0}" '{seed:($seed|tonumber),ending:$ending,hp:($hp|tonumber),cards:$cards,relics:$relics}' >> "$rows"
done

echo -e "card_id\tpresented\tpicked\tpick_rate\tplayed\tupgraded\tpower_activations\tavg_power_turn\tpicked_runs\tavg_hp_with\tavg_hp_without\thp_delta"
jq -sr '
  def sm($p;$id): map(getpath($p)[$id] // 0) | add;
  ([.[]|.cards|.presented,.picked,.played,.upgraded,.power_activation_count|keys[]]|unique[]) as $id |
  (sm(["cards","presented"];$id)) as $shown | (sm(["cards","picked"];$id)) as $picked | (sm(["cards","power_activation_count"];$id)) as $pc |
  ([.[]|select((.cards.picked[$id]//0)>0)]) as $with | ([.[]|select((.cards.picked[$id]//0)==0)]) as $without |
  (if ($with|length)>0 then ($with|map(.hp)|add/length) else 0 end) as $whp | (if ($without|length)>0 then ($without|map(.hp)|add/length) else 0 end) as $nhp |
  [$id,$shown,$picked,(if $shown>0 then $picked/$shown else 0 end),sm(["cards","played"];$id),sm(["cards","upgraded"];$id),$pc,(if $pc>0 then sm(["cards","power_activation_turn_total"];$id)/$pc else 0 end),($with|length),$whp,$nhp,($whp-$nhp)] | @tsv
' "$rows" | sort

echo -e "relic_id\towned_runs\tavg_hp_with\tavg_hp_without\thp_delta\tpower_triggers\tpower_effect_units"
jq -sr '([.[].relics.owned[]]|unique[]) as $id | ([.[]|select(.relics.owned|index($id))]) as $with | ([.[]|select((.relics.owned|index($id))|not)]) as $without | (if ($with|length)>0 then ($with|map(.hp)|add/length) else 0 end) as $whp | (if ($without|length)>0 then ($without|map(.hp)|add/length) else 0 end) as $nhp | [$id,($with|length),$whp,$nhp,($whp-$nhp),(map(.relics.trigger_count[$id]//0)|add),(map(.relics.effect_total[$id]//0)|add)] | @tsv' "$rows" | sort
