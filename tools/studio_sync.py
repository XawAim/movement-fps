#!/usr/bin/env python3
"""Синхронизация кода из Roblox Studio (place 100) в src/ этого репозитория.

Как это работает:
  1. Запусти этот скрипт:  python tools/studio_sync.py
     Он находит свежий лог Studio (Output) и ждёт в нём маркеры экспорта.
  2. В Studio (Edit-режим, нужный place открыт) выполни код из
     tools/studio_sync_exporter.luau (Command Bar или через execute_luau).
     Экспортёр обходит все LuaSourceContainer и печатает исходники в Output
     строками с маркерами ##STUDIOSYNC##<run>##LINE##...
  3. Скрипт собирает файлы, раскладывает их по src/ и печатает, что
     изменилось, а что осталось без изменений. Дальше — обычный git add/commit/push.

Соответствие путей Studio -> src/:
  ReplicatedStorage.Shared.*                  -> src/shared/
  ServerScriptService.Server.*                -> src/server/
  StarterPlayer.StarterPlayerScripts.Client.* -> src/client/
  StarterPlayer.StarterPlayerScripts.*        -> src/starterscripts/
Расширения: ModuleScript -> .luau, Script -> .server.luau, LocalScript -> .client.luau.

Ограничения:
  - переносится только код (LuaSourceContainer); ассеты, модели, GUI и
    свойства инстансов в git не попадают;
  - логи Studio лежат в %LOCALAPPDATA%\\Roblox\\logs (другой путь — --log);
  - файлы в src/, которых нет в Studio, по умолчанию только показываются
    как «лишние»; удалить их можно флагом --prune.
"""

from __future__ import annotations

import argparse
import os
import sys
import time
from pathlib import Path

MARKER = "##STUDIOSYNC##"


class SyncState:
    def __init__(self, src_root: Path):
        self.src_root = src_root.resolve()
        self.run_id: str | None = None
        self.lines: dict[str, dict[int, str]] = {}
        self.empty: set[str] = set()
        self.errors: list[str] = []
        self.done = False
        self.expected_files = 0

    def feed(self, payload: str) -> None:
        parts = payload.split("##", 4)
        if len(parts) < 2:
            return
        run_id, kind = parts[0], parts[1]
        if self.run_id is not None and run_id != self.run_id:
            return
        if kind == "LINE" and len(parts) >= 4:
            rel, idx = parts[2], int(parts[3])
            text = parts[4] if len(parts) == 5 else ""
            if self.run_id is None:
                self.run_id = run_id
            self.lines.setdefault(rel, {})[idx] = text
        elif kind == "EMPTY" and len(parts) >= 3:
            if self.run_id is None:
                self.run_id = run_id
            self.empty.add(parts[2])
        elif kind == "END":
            if self.run_id is None:
                self.run_id = run_id
            self.expected_files = int(parts[2]) if len(parts) >= 3 and parts[2].isdigit() else 0
            self.done = True

    def sources(self) -> dict[str, str]:
        result: dict[str, str] = {}
        for rel in self.empty:
            if rel not in self.lines:
                result[rel] = ""
        for rel, line_map in self.lines.items():
            total = max(line_map) + 1
            missing = [i for i in range(total) if i not in line_map]
            if missing:
                self.errors.append(f"{rel}: не дошло строк {len(missing)} (первая {missing[0]})")
                continue
            result[rel] = "\n".join(line_map[i] for i in range(total)) + "\n"
        return result


def log_dir() -> list[Path]:
    dirs: list[Path] = []
    local = os.environ.get("LOCALAPPDATA")
    if local:
        dirs.append(Path(local) / "Roblox" / "logs")
    dirs.append(Path.home() / ".local" / "share" / "roblox" / "logs")
    return [d for d in dirs if d.is_dir()]


def newest_log(explicit: Path | None) -> Path | None:
    if explicit:
        return explicit if explicit.exists() else None
    best: Path | None = None
    for d in log_dir():
        for p in d.glob("*_Studio_*_last.log"):
            try:
                if best is None or p.stat().st_mtime > best.stat().st_mtime:
                    best = p
            except OSError:
                continue
    return best


def apply_files(state: SyncState, prune: bool) -> int:
    files = state.sources()
    added, changed, unchanged = [], [], []
    for rel, source in sorted(files.items()):
        target = state.src_root / rel
        if state.src_root not in target.resolve().parents:
            state.errors.append(f"путь вне src/: {rel}")
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        text = source.replace("\r\n", "\n").replace("\r", "\n")
        if text and not text.endswith("\n"):
            text += "\n"
        if target.exists():
            old = target.read_text(encoding="utf-8")
            if old == text:
                unchanged.append(rel)
                continue
            changed.append(rel)
        else:
            added.append(rel)
        with open(target, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(text)

    sent = set(files)
    stale = []
    for path in sorted(state.src_root.rglob("*")):
        if path.is_file() and path.suffix in {".luau", ".lua"}:
            rel = path.relative_to(state.src_root).as_posix()
            if rel not in sent:
                stale.append(rel)
                if prune:
                    path.unlink()

    print(f"[studio-sync] получено файлов: {len(files)} (Studio сообщил {state.expected_files})")
    print(f"[studio-sync] новых: {len(added)}, изменено: {len(changed)}, без изменений: {len(unchanged)}")
    for rel in added:
        print(f"  + {rel}")
    for rel in changed:
        print(f"  ~ {rel}")
    if stale:
        verb = "удалены из src/" if prune else "есть в src/, но нет в Studio (--prune чтобы удалить)"
        print(f"[studio-sync] лишние файлы: {len(stale)} — {verb}")
        for rel in stale:
            print(f"  - {rel}")
    if state.errors:
        print(f"[studio-sync] ошибок: {len(state.errors)}")
        for err in state.errors[:20]:
            print(f"  ! {err}")
    return 1 if state.errors else 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--src", type=Path, default=Path(__file__).resolve().parent.parent / "src", help="куда писать файлы")
    parser.add_argument("--log", type=Path, default=None, help="лог Studio вручную (по умолчанию самый свежий *_Studio_*_last.log)")
    parser.add_argument("--timeout", type=float, default=600.0, help="сколько секунд ждать экспорт из Studio")
    parser.add_argument("--prune", action="store_true", help="удалять файлы в src/, которых нет в Studio")
    args = parser.parse_args()

    state = SyncState(args.src)
    deadline = time.monotonic() + args.timeout
    print("[studio-sync] жду экспорт из Studio (tools/studio_sync_exporter.luau -> Output)…")

    current_log: Path | None = None
    offset = 0
    pending = ""
    while not state.done and time.monotonic() < deadline:
        path = newest_log(args.log)
        if path is None:
            time.sleep(0.25)
            continue
        if path != current_log:
            current_log = path
            offset = path.stat().st_size  # старые маркеры в логе не наши
            pending = ""
        try:
            size = path.stat().st_size
            if size < offset:
                offset = 0
            if size > offset:
                with open(path, "rb") as fh:
                    fh.seek(offset)
                    chunk = fh.read(size - offset)
                offset = size
                pending += chunk.decode("utf-8", errors="replace")
                lines = pending.split("\n")
                pending = lines.pop()
                for line in lines:
                    pos = line.find(MARKER)
                    if pos >= 0:
                        state.feed(line[pos + len(MARKER):].rstrip("\r"))
        except OSError:
            pass
        if not state.done:
            time.sleep(0.25)

    if not state.done:
        print("[studio-sync] экспорт из Studio не завершился (таймаут)", file=sys.stderr)
        return 2
    print(f"[studio-sync] экспорт получен (run {state.run_id}, лог {current_log})")
    return apply_files(state, args.prune)


if __name__ == "__main__":
    sys.exit(main())
