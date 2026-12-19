#!/usr/bin/env bash
# いまの作業場所が、GitHub の最新の release/main を取り込んでいるかを判定する。
# 決まりは Document の internaldesign/決まり/開発フロー.md（3章の「最新の確認」）。
#
# 使い方：bash check-latest.sh <リポジトリのフォルダ> <start|mr>
#   例：bash ../EquipmentManagementSystem_Document/tools/check-latest.sh . start
#   start：詳細設計・実装を始める前。BEHIND なら、始めない（プルしてから、もう一度確かめる）
#   mr   ：MR を出す前。BEHIND なら、人に知らせて、最新に合わせてもらう（AI は merge・rebase をしない）
#
# 判定のしかた（読むだけ。git fetch でリモートの情報を更新するほかは、何も変えない）
#   1. git fetch origin で、origin/release/main を最新にする
#   2. origin/release/main が、いまの HEAD の履歴に入っていれば UP_TO_DATE
#   3. 入っていなければ BEHIND（最新の release/main に、まだ取り込んでいない commit がある）
# 出力の1行目：UP_TO_DATE／BEHIND／ERROR のどれか。2行目からは、根拠と、直し方。
# 終了コード：0=UP_TO_DATE、1=BEHIND、3=ERROR

set -u

repo="${1:-}"
mode="${2:-}"

if [ -z "$repo" ] || { [ "$mode" != "start" ] && [ "$mode" != "mr" ]; }; then
  echo "ERROR"
  echo "使い方：check-latest.sh <リポジトリのフォルダ> <start|mr>"
  exit 3
fi
if [ ! -d "$repo" ]; then
  echo "ERROR"
  echo "リポジトリのフォルダがない：$repo"
  exit 3
fi
if ! git -C "$repo" rev-parse --git-dir >/dev/null 2>&1; then
  echo "ERROR"
  echo "git のフォルダではない：$repo"
  exit 3
fi
# ログインの入力待ちで固まらないよう、GIT_TERMINAL_PROMPT=0 にする
if ! fetch_err=$(GIT_TERMINAL_PROMPT=0 git -C "$repo" fetch origin --quiet 2>&1); then
  echo "ERROR"
  echo "git fetch に失敗した（ネットワークか、GitHub のログインを確かめる）：$repo"
  printf '%s\n' "$fetch_err" | head -n 3
  exit 3
fi

base="origin/release/main"
if ! git -C "$repo" rev-parse --verify --quiet "$base" >/dev/null; then
  echo "ERROR"
  echo "$base がない：$repo"
  exit 3
fi
if ! git -C "$repo" rev-parse --verify --quiet HEAD >/dev/null; then
  echo "ERROR"
  echo "HEAD がない（commit が1つもない）：$repo"
  exit 3
fi

git -C "$repo" merge-base --is-ancestor "$base" HEAD
rc=$?
if [ "$rc" = 0 ]; then
  echo "UP_TO_DATE"
  echo "いまの作業場所は、最新の $base（$(git -C "$repo" rev-parse --short "$base")）を取り込んでいる"
  exit 0
fi
if [ "$rc" != 1 ]; then
  echo "ERROR"
  echo "履歴の比べ方に失敗した（git merge-base の終了コード：$rc）：$repo"
  exit 3
fi

branch=$(git -C "$repo" rev-parse --abbrev-ref HEAD 2>/dev/null)
behind=$(git -C "$repo" rev-list --count "HEAD..$base")
echo "BEHIND"
echo "いまの作業場所（$branch）は、最新の $base に、$behind 件の commit 分、遅れている。取り込んでいない commit（新しい順に5件まで）："
git -C "$repo" log "HEAD..$base" --max-count=5 --format='  %h %s'

if [ "$mode" = "start" ]; then
  echo "【始められない】先に、最新に合わせる。もう一度 check-latest.sh を動かして UP_TO_DATE になってから始める。"
  if [ "$branch" = "release/main" ]; then
    echo "  直し方：いまは release/main の上。次を動かす（早送りだけ。許可している）："
    echo "    git pull --ff-only origin release/main"
  else
    echo "  直し方：作業用のブランチの上では、pull しない。release/main に移ってから pull し、そこから新しいブランチを切る。"
    echo "    git checkout release/main && git pull --ff-only origin release/main"
    echo "  release/main を別の作業場所が使っているときは、最新の origin/release/main から新しい作業場所を作る："
    echo "    git worktree add -b feature/<新しいブランチ名> <フォルダ> origin/release/main"
    echo "  （積み重ね（開発フロー.md 8章）のときは、上の案内は当てはまらない。人が、親のブランチに最新の release/main を取り込む）"
  fi
else
  echo "【MR を出す前に、人に最新へ合わせてもらう】AI は merge・rebase をしない（CLAUDE.md 7章）。人が、この作業用のブランチを最新の release/main に合わせたあと、もう一度 check-latest.sh を動かす。"
  echo "  合わせるとぶつかる所（共有ファイル・メッセージ番号・Flyway の版）があれば、人が手で直す（CLAUDE.md 9章）。"
fi
exit 1
