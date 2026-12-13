#!/usr/bin/env python3
"""Run targeted balance simulations concurrently and enforce release budgets."""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
from collections import defaultdict

ROOT = pathlib.Path(__file__).resolve().parents[2]
SIMULATION = "res://scripts/dev/simulate_run.gd"


def field(output: str, name: str, default: str = "") -> str:
    matches = re.findall(rf"^{re.escape(name)}\s+(.*)$", output, re.MULTILINE)
    return matches[-1].strip() if matches else default


def summary_value(output: str, name: str, default: float = 0.0) -> float:
    summary = field(output, "day")
    match = re.search(rf"(?:^|\s){re.escape(name)}\s+(-?[0-9.]+)", summary)
    return float(match.group(1)) if match else default


def run_one(job: tuple[int, str, int], godot: str, profile: str, run_mode: str, temp_root: pathlib.Path) -> dict:
    index, target, seed = job
    user_dir = temp_root / str(index)
    user_dir.mkdir(parents=True)
    env = os.environ.copy()
    env.update({
        "COGAME_SIM_SEED": str(seed),
        # Godot 4.6 can ignore --user-data-dir. Check the resolved path in the child.
        "HOME": str(user_dir),
        "XDG_DATA_HOME": str(user_dir),
        "APPDATA": str(user_dir),
        "COGAME_SIM_USER_ROOT": str(user_dir),
        "COGAME_SIM_SLOT": "80",
        "COGAME_SIM_VERIFY_RELOAD": "0",
        "COGAME_SIM_SKIP_TUTORIAL": "1",
        "COGAME_SIM_ROUTE_TARGET": target,
        "COGAME_SIM_AI_PROFILE": profile,
        "COGAME_SIM_RUN_MODE": run_mode,
    })
    process = subprocess.run(
        [godot, "--headless", "--path", str(ROOT), "-s", SIMULATION],
        cwd=ROOT, env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
    )
    output = process.stdout
    ending = field(output, "ending").split(" ", 1)[0]
    route = field(output, "final_route")
    if process.returncode != 0:
        raise RuntimeError(f"seed={seed} target={target} exit={process.returncode}\n{output[-2000:]}")
    return {
        "seed": seed,
        "target": target,
        "ending": ending,
        "route": route,
        "win": ending == f"ed_{target}_clear" and route == target,
        "steps": int(float(field(output, "steps", "0"))),
        "avg_battle_turns": float(field(output, "avg_battle_turns", "0")),
        "max_battle_turns": int(float(field(output, "max_battle_turns", "0"))),
        "final_hp": summary_value(output, "hp"),
        "final_mp": float(field(output, "final_mp", "0")),
        "backflow_count": summary_value(output, "backflow_count"),
        "retire_count": summary_value(output, "retire_count"),
        "deck_size": int(float(field(output, "deck_size", "0"))),
        "relic_count": int(float(field(output, "relic_count", "0"))),
    }


def aggregate(rows: list[dict], profile: str, run_mode: str) -> dict:
    result = {"profile": profile, "run_mode": run_mode, "runs": len(rows), "targets": {}}
    grouped: dict[str, list[dict]] = defaultdict(list)
    for row in rows:
        grouped[row["target"]].append(row)
    for target, group in sorted(grouped.items()):
        count = len(group)
        result["targets"][target] = {
            "runs": count,
            "wins": sum(row["win"] for row in group),
            "win_rate": sum(row["win"] for row in group) / count,
            "avg_steps": sum(row["steps"] for row in group) / count,
            "avg_battle_turns": sum(row["avg_battle_turns"] for row in group) / count,
            "max_battle_turns": max(row["max_battle_turns"] for row in group),
            "avg_final_hp": sum(row["final_hp"] for row in group) / count,
            "avg_final_mp": sum(row["final_mp"] for row in group) / count,
            "avg_backflows": sum(row["backflow_count"] for row in group) / count,
            "avg_retires": sum(row["retire_count"] for row in group) / count,
            "avg_deck_size": sum(row["deck_size"] for row in group) / count,
            "avg_relic_count": sum(row["relic_count"] for row in group) / count,
            "failed_seeds": [row["seed"] for row in group if not row["win"]],
        }
    return result


def markdown(report: dict, budgets: dict) -> str:
    lines = [
        "# Balance Seed Report", "",
        f"Profile: `{report['profile']}` / mode: `{report['run_mode']}` / runs: {report['runs']}", "",
        f"Budgets: win rate ≥ {budgets['min_win_rate']:.3f}, max battle turns ≤ {budgets['max_battle_turns']}, average final HP ≥ {budgets['min_average_final_hp']:.1f}.", "",
        "| Target | Runs | Win rate | Avg steps | Avg turns | Max turns | Avg HP | Avg MP | Backflows | Retires | Deck | Relics |",
        "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|",
    ]
    for target, value in report["targets"].items():
        lines.append(
            f"| {target} | {value['runs']} | {value['win_rate']:.3f} | {value['avg_steps']:.1f} | "
            f"{value['avg_battle_turns']:.2f} | {value['max_battle_turns']} | {value['avg_final_hp']:.1f} | "
            f"{value['avg_final_mp']:.1f} | {value['avg_backflows']:.2f} | {value['avg_retires']:.2f} | "
            f"{value['avg_deck_size']:.1f} | {value['avg_relic_count']:.1f} |"
        )
    lines.extend(["", "Generated by `scripts/dev/balance_seed_report.py`.", ""])
    return "\n".join(lines)


def budget_failures(report: dict, min_win_rate: float, max_battle_turns: int, min_average_final_hp: float) -> list[str]:
    return [failure for target, value in report["targets"].items() for failure in (
        [f"{target} win_rate={value['win_rate']:.3f} < {min_win_rate:.3f}"] if value["win_rate"] < min_win_rate else []
    ) + (
        [f"{target} max_turns={value['max_battle_turns']} > {max_battle_turns}"] if value["max_battle_turns"] > max_battle_turns else []
    ) + (
        [f"{target} avg_final_hp={value['avg_final_hp']:.1f} < {min_average_final_hp:.1f}"] if value["avg_final_hp"] < min_average_final_hp else []
    )]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--runs", type=int, default=100, help="total seeds, distributed across targets")
    parser.add_argument("--targets", nargs="+", default=["normal", "true", "fiction"])
    parser.add_argument("--workers", type=int, default=min(8, os.cpu_count() or 4))
    parser.add_argument("--profile", default="optimal")
    parser.add_argument("--run-mode", default="hard")
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "/Applications/Godot.app/Contents/MacOS/Godot"))
    parser.add_argument("--min-win-rate", type=float, default=0.97)
    parser.add_argument("--max-battle-turns", type=int, default=40)
    parser.add_argument("--min-average-final-hp", type=float, default=10.0)
    parser.add_argument("--json")
    parser.add_argument("--markdown")
    parser.add_argument("--validate-json", help="validate an existing report without running simulations")
    args = parser.parse_args()
    if args.validate_json:
        report = json.loads(pathlib.Path(args.validate_json).read_text(encoding="utf-8"))
        failures = budget_failures(report, args.min_win_rate, args.max_battle_turns, args.min_average_final_hp)
        for failure in failures:
            print(f"Balance budget failed: {failure}", file=sys.stderr)
        if not failures:
            print(f"Balance report budgets: ok ({report['runs']} runs)")
        return 1 if failures else 0
    if args.runs < len(args.targets):
        parser.error("--runs must be at least the number of targets")
    jobs = [(index, args.targets[index % len(args.targets)], (index + 1) * 101) for index in range(args.runs)]
    rows: list[dict] = []
    temp_root = pathlib.Path(tempfile.mkdtemp(prefix="cogame-balance-"))
    try:
        with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as executor:
            futures = [executor.submit(run_one, job, args.godot, args.profile, args.run_mode, temp_root) for job in jobs]
            for completed, future in enumerate(concurrent.futures.as_completed(futures), 1):
                rows.append(future.result())
                if completed % 25 == 0 or completed == args.runs:
                    print(f"balance seeds: {completed}/{args.runs}", file=sys.stderr, flush=True)
    finally:
        shutil.rmtree(temp_root, ignore_errors=True)
    report = aggregate(rows, args.profile, args.run_mode)
    output = json.dumps(report, ensure_ascii=False, indent=2, sort_keys=True) + "\n"
    if args.json:
        pathlib.Path(args.json).write_text(output, encoding="utf-8")
    if args.markdown:
        pathlib.Path(args.markdown).write_text(markdown(report, {
            "min_win_rate": args.min_win_rate,
            "max_battle_turns": args.max_battle_turns,
            "min_average_final_hp": args.min_average_final_hp,
        }), encoding="utf-8")
    print(output, end="")
    failures = budget_failures(report, args.min_win_rate, args.max_battle_turns, args.min_average_final_hp)
    for failure in failures:
        print(f"Balance budget failed: {failure}", file=sys.stderr)
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
