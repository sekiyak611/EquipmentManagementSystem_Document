#!/usr/bin/env bash
# check-ut-gate.sh のテスト。一時フォルダに、本物の origin と同じ形のリポジトリを作って確かめる（GitHub には何もしない）。
# 使い方：bash test-check-ut-gate.sh（どのフォルダからでもよい）
set -u

here="$(cd "$(dirname "$0")" && pwd)"
script="$here/check-ut-gate.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

fail=0
ok() { echo "  ok   $1"; }
ng() { echo "  FAIL $1"; fail=$((fail + 1)); }

expect() { # 名前 期待する1行目 期待する終了コード コマンド...
  local name="$1" want="$2" code="$3"; shift 3
  local out rc
  out="$("$@")"; rc=$?
  local first="${out%%$'\n'*}"
  if [ "$first" = "$want" ] && [ "$rc" = "$code" ]; then ok "$name"; else ng "$name（期待：$want/$code、結果：$first/$rc）"; fi
}

git init -q --bare -b release/main "$work/origin.git"
git clone -q "$work/origin.git" "$work/dev" 2>/dev/null
cd "$work/dev" || exit 1
git config user.email t@example.com; git config user.name t
git checkout -q -b release/main
echo a > a.txt; git add a.txt; git commit -q -m "最初の commit"; git push -q -u origin release/main

echo "[check-ut-gate.sh]"

UT=feature/ZPOP-343-borrow-equipment-ut

# 実装のブランチも履歴もない
expect "何もない → NOT_FOUND（進まない側）" NOT_FOUND 2 bash "$script" "$work/dev" "$UT"

# 実装のブランチを push（未マージ）。キーは、単体テストと違ってよい
git checkout -q -b feature/ZPOP-342-borrow-equipment-impl
echo i > i.txt; git add i.txt; git commit -q -m "ZPOP-342 S-06：画面を作った"; git push -q origin feature/ZPOP-342-borrow-equipment-impl
git checkout -q release/main
expect "実装が未マージ → NOT_MERGED" NOT_MERGED 1 bash "$script" "$work/dev" "$UT"
expect "修正のブランチ名（-ut-fix）も同じ判定 → NOT_MERGED" NOT_MERGED 1 bash "$script" "$work/dev" feature/ZPOP-343-borrow-equipment-ut-fix
expect "別の機能名の単体テスト → NOT_FOUND" NOT_FOUND 2 bash "$script" "$work/dev" feature/ZPOP-400-borrow-ut
expect "機能名の一部（borrow-equipment の前半）は当たらない → NOT_FOUND" NOT_FOUND 2 bash "$script" "$work/dev" feature/ZPOP-343-borrow-ut

# 単体テストのブランチでない名前は、判定しない
expect "実装のブランチ名 → SKIP" SKIP 0 bash "$script" "$work/dev" feature/ZPOP-342-borrow-equipment-impl
expect "release/main → SKIP" SKIP 0 bash "$script" "$work/dev" release/main
expect "feature/ で始まらない名前 → SKIP" SKIP 0 bash "$script" "$work/dev" fix/ZPOP-343-borrow-equipment-ut

# マージ（GitHub の「Merge pull request」と同じ形）
git merge -q --no-ff feature/ZPOP-342-borrow-equipment-impl -m "Merge pull request #23 from owner/feature/ZPOP-342-borrow-equipment-impl"
git push -q origin release/main
expect "マージ後（ブランチが残っている） → MERGED" MERGED 0 bash "$script" "$work/dev" "$UT"

# ブランチが消えても、Merge pull request の履歴で分かる
git push -q origin --delete feature/ZPOP-342-borrow-equipment-impl
expect "ブランチが消えた → MERGED（履歴で分かる）" MERGED 0 bash "$script" "$work/dev" "$UT"

# 同じ機能の実装の修正ブランチが、あとから未マージで出たら、止める
git checkout -q -b feature/ZPOP-342-borrow-equipment-impl-fix
echo f > f.txt; git add f.txt; git commit -q -m "ZPOP-342 S-06：直した"; git push -q origin feature/ZPOP-342-borrow-equipment-impl-fix
git checkout -q release/main
expect "実装の修正ブランチが未マージ → NOT_MERGED" NOT_MERGED 1 bash "$script" "$work/dev" "$UT"

# 入力の誤り・つながらない
expect "フォルダがない → ERROR" ERROR 3 bash "$script" "$work/none" "$UT"
expect "引数がない → ERROR" ERROR 3 bash "$script"
rm -rf "$work/origin.git"
expect "origin につながらない → ERROR" ERROR 3 bash "$script" "$work/dev" "$UT"

echo
if [ "$fail" = 0 ]; then echo "すべて成功"; exit 0; else echo "$fail 件失敗"; exit 1; fi
