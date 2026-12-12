#!/usr/bin/env bash
# 単体テストの作業用ブランチ（feature/<キー>-<名前>-ut）を作る・push する前に、同じ名前の実装（-impl）のブランチが
# release/main に入っているか（ゲート B）を判定する。人の言葉・会話ではなく、この結果で止める（CLAUDE.md 12章）。
#
# 使い方：bash check-ut-gate.sh <リポジトリのフォルダ> <単体テストのブランチ名>
#   例：bash ../EquipmentManagementSystem_Document/tools/check-ut-gate.sh . feature/ZPOP-343-borrow-equipment-ut
#
# 判定のしかた（読むだけ。git fetch でリモートの情報を更新するほかは、何も変えない）
#   開発フロー.md 4章：同じ工程では、リポジトリが違っても、ブランチの英語の機能名は同じ。実装のブランチは
#   feature/<別のキー>-<同じ機能名>-impl（修正は末尾に -fix）。課題キーは、実装と単体テストで違うため、機能名で探す。
#   1. そのブランチが origin に残っていて、release/main に入っていないものが1つでもあれば NOT_MERGED
#   2. なければ、release/main の履歴に「Merge pull request #… from …/feature/…-<機能名>-impl」があるか見て、あれば MERGED
#   3. どちらの証拠もなければ NOT_FOUND（実装のブランチがない、またはスカッシュで名前が残っていない。進まない側に倒す）
# 出力の1行目：MERGED／NOT_MERGED／NOT_FOUND／ERROR のどれか。2行目からは、根拠。
# 終了コード：0=MERGED、1=NOT_MERGED、2=NOT_FOUND、3=ERROR。単体テストのブランチでない名前は、判定の対象外で SKIP（終了コード 0）

set -u

repo="${1:-}"
branch="${2:-}"

if [ -z "$repo" ] || [ -z "$branch" ]; then
  echo "ERROR"
  echo "使い方：check-ut-gate.sh <リポジトリのフォルダ> <単体テストのブランチ名>"
  exit 3
fi

# 単体テストのブランチか（feature/<キー>-<機能名>-ut、修正は末尾に -fix）
re_ut='^feature/[A-Z][A-Z0-9]*-[0-9]+-([a-z0-9]+(-[a-z0-9]+)*)-ut(-fix)?$'
if ! printf '%s' "$branch" | LC_ALL=C grep -Eq "$re_ut"; then
  echo "SKIP"
  echo "単体テストのブランチ（feature/<キー>-<機能名>-ut）ではないので、判定しない：$branch"
  exit 0
fi
name=$(printf '%s' "$branch" | LC_ALL=C sed -E "s#${re_ut}#\\1#")

if [ ! -d "$repo" ]; then
  echo "ERROR"
  echo "リポジトリのフォルダがない：$repo"
  exit 3
fi
if ! git -C "$repo" fetch origin --quiet 2>/dev/null; then
  echo "ERROR"
  echo "git fetch に失敗した（ネットワークか、GitHub のログインを確かめる）：$repo"
  exit 3
fi
base="origin/release/main"
if ! git -C "$repo" rev-parse --verify --quiet "$base" >/dev/null; then
  echo "ERROR"
  echo "$base がない：$repo"
  exit 3
fi

re_impl="^origin/feature/[A-Z][A-Z0-9]*-[0-9]+-${name}-impl(-fix)?\$"

# 1. 実装のブランチで、release/main に入っていないものがあるか
unmerged=""
for b in $(git -C "$repo" for-each-ref --format='%(refname:short)' 'refs/remotes/origin/feature/*'); do
  if printf '%s' "$b" | LC_ALL=C grep -Eq "$re_impl"; then
    if ! git -C "$repo" merge-base --is-ancestor "$b" "$base"; then
      unmerged="${unmerged}${b}"$'\n'
    fi
  fi
done
if [ -n "$unmerged" ]; then
  echo "NOT_MERGED"
  printf '実装のブランチが、まだ release/main に入っていない：\n%s' "$unmerged"
  exit 1
fi

# 2. release/main の履歴に、実装のブランチの Merge pull request があるか
pattern="Merge pull request #[0-9]+ from [^[:space:]]*/feature/[A-Z][A-Z0-9]*-[0-9]+-${name}-impl(-fix)?([[:space:]]|\$)"
hit=$(git -C "$repo" log "$base" --max-count=5000 --format='%h%x09%s' | LC_ALL=C grep -E "$pattern" | head -n 3)
if [ -n "$hit" ]; then
  echo "MERGED"
  printf '%s\n' "$hit"
  exit 0
fi

echo "NOT_FOUND"
echo "release/main にも、origin/feature/…-${name}-impl のブランチにも、証拠がない（実装がまだ、またはスカッシュで名前が残っていない）。単体テストには進まない"
exit 2
