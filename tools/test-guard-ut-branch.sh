#!/usr/bin/env bash
# guard-ut-branch.sh のテスト。check-ut-gate.sh と同じ形の一時リポジトリで、フックに渡す JSON を作って確かめる。
set -u
here="$(cd "$(dirname "$0")" && pwd)"
guard="$here/guard-ut-branch.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
fail=0
ok() { echo "  ok   $1"; }
ng() { echo "  FAIL $1"; fail=$((fail + 1)); }

# 期待する終了コードを確かめる（フックには、{"cwd":"…","tool_input":{"command":"…"}} の形を渡す。cwd は、コマンドを動かす場所）
# フックを動かす場所は、リポジトリの外（$work）にして、JSON の cwd を使うことも確かめる
expect() { # 名前 期待する終了コード コマンドの文字
  local name="$1" want="$2" cmd="$3" rc esc
  esc=$(printf '%s' "$cmd" | sed 's/\\/\\\\/g; s/"/\\"/g')
  ( cd "$work" && printf '{"tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$work/dev" "$esc" | bash "$guard" >/dev/null 2>&1 ); rc=$?
  if [ "$rc" = "$want" ]; then ok "$name"; else ng "$name（期待：$want、結果：$rc）"; fi
}

git init -q --bare -b release/main "$work/origin.git"
git clone -q "$work/origin.git" "$work/dev" 2>/dev/null
cd "$work/dev" || exit 1
git config user.email t@example.com; git config user.name t
git checkout -q -b release/main
echo a > a.txt; git add a.txt; git commit -q -m "最初の commit"; git push -q -u origin release/main
git checkout -q -b feature/ZPOP-342-borrow-equipment-impl
echo i > i.txt; git add i.txt; git commit -q -m "ZPOP-342 S-06：画面を作った"; git push -q origin feature/ZPOP-342-borrow-equipment-impl
git checkout -q release/main

echo "[guard-ut-branch.sh]"
UT=feature/ZPOP-343-borrow-equipment-ut
expect "実装が未マージ：worktree add -b …-ut → 止める" 2 "git worktree add -b $UT ../wt origin/release/main"
expect "実装が未マージ：switch -c …-ut → 止める" 2 "git switch -c $UT"
expect "実装が未マージ：checkout -b …-ut → 止める" 2 "git checkout -b $UT origin/release/main"
expect "実装が未マージ：push …-ut → 止める" 2 "git push -u origin $UT"
expect "実装が未マージ：gh pr create --head …-ut → 止める" 2 "gh pr create --head $UT --base release/main"
expect "引用符つきの -C：git -C \"パス\" push …-ut → 止める" 2 "git -C \"/tmp/a b/repo\" push -u origin $UT"
expect "引用符つきの -c：git -c user.name=\"x\" push …-ut → 止める" 2 "git -c user.name=\"x\" push -u origin $UT"
expect "PowerShell の書き方：& git push origin $UT → 止める" 2 "& git push origin $UT"
expect "別の機能の -ut（実装がない）→ 止める" 2 "git switch -c feature/ZPOP-400-other-ut"
expect "実装のブランチを作る → 通す" 0 "git switch -c feature/ZPOP-342-borrow-equipment-impl-fix"
expect "ブランチ名のない git status → 通す" 0 "git status"
expect "関係ない gh pr view → 通す" 0 "gh pr view 23"
expect "ブランチ名のない push（いまのブランチは release/main）→ 通す" 0 "git push"

# いまのブランチが -ut で、名前のない push
git checkout -q -b "$UT"
expect "いまのブランチが …-ut で、名前のない push → 止める" 2 "git push"
git checkout -q release/main

# マージ
git merge -q --no-ff feature/ZPOP-342-borrow-equipment-impl -m "Merge pull request #23 from owner/feature/ZPOP-342-borrow-equipment-impl"
git push -q origin release/main
expect "マージ後：…-ut を作る → 通す" 0 "git worktree add -b $UT ../wt origin/release/main"
expect "マージ後：push …-ut → 通す" 0 "git push -u origin $UT"

echo
if [ "$fail" = 0 ]; then echo "すべて成功"; exit 0; else echo "$fail 件失敗"; exit 1; fi
