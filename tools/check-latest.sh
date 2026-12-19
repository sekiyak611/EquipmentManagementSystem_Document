#!/usr/bin/env bash
# いまの作業場所が、GitHub の最新の release/main を取り込んでいるかを判定する。
# 決まりは Document の internaldesign/決まり/開発フロー.md（3章の「最新の確認」）。
#
# 使い方：bash check-latest.sh <リポジトリのフォルダ> <start|mr|mid>
#   例：bash ../EquipmentManagementSystem_Document/tools/check-latest.sh . start
#   start：詳細設計・実装を始める前。遅れていたら、始めない（プルしてから、もう一度確かめる）
#   mr   ：MR を出す前。遅れていたら、人に知らせて、最新に合わせてもらう（AI は merge・rebase をしない）
#   mid  ：作業の途中（独立レビューに出す前・テストを動かす前）。遅れていても、共有ファイルの変更がなければ、続けてよい（終了コード 0）。
#          共有ファイルの変更を含んでいれば、人に知らせる（終了コード 1）
#
# 判定のしかた（読むだけ。git fetch でリモートの情報を更新するほかは、何も変えない）
#   1. git fetch origin で、origin/release/main を最新にする
#   2. origin/release/main が、いまの HEAD の履歴に入っていれば UP_TO_DATE
#   3. 入っていなければ遅れている。取り込んでいない commit に、共有ファイル（CLAUDE.md 9章の表。共通部品・設計書の共通の所・
#      Flyway・メッセージなど。下の shared_re）の変更が入っていれば BEHIND_SHARED、入っていなければ BEHIND
# 出力の1行目：UP_TO_DATE／BEHIND／BEHIND_SHARED／ERROR のどれか。2行目からは、根拠と、直し方。
# 終了コード：0=UP_TO_DATE（mid は、BEHIND も 0）、1=BEHIND・BEHIND_SHARED、3=ERROR

set -u

repo="${1:-}"
mode="${2:-}"

if [ -z "$repo" ] || { [ "$mode" != "start" ] && [ "$mode" != "mr" ] && [ "$mode" != "mid" ]; }; then
  echo "ERROR"
  echo "使い方：check-latest.sh <リポジトリのフォルダ> <start|mr|mid>"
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

# 共有ファイル（2人で共有するもの。CLAUDE.md 9章の表と、設計書・決まりの共通の所）。Document・Server・Client の3つ分をまとめて書く。
# 表にないが、設計書の本体（API設計・画面設計・データ設計など）と、決まり（CLAUDE.md・決まり/・.claude/・tools/・.github/）も、共有扱いにしている。
# 実装タスク一覧.md は、進み具合の表で頻繁に変わるので、入れていない。
# 他人の変更が、この中に入っていると、古い共通部品・古い設計書を土台に作っていることになる。
shared_re='^internaldesign/CLAUDE\.md$|^internaldesign/決まり/|^internaldesign/詳細設計/(common|criteria|テーブル)\.md$|^internaldesign/(API設計|画面設計|データ設計|テスト方針|環境構築手順書)\.md$|^externaldesign/|^\.claude/|^tools/|^\.github/|^CLAUDE\.md$|^src/main/java/jp/co/highjunk/equipment/(common|dao)/|^src/main/resources/(errormessage\.properties|db/|jp/)|^mybatis-generator/|^src/test/java/.*/testsupport/|^build\.gradle$|^settings\.gradle$|^src/common/|^src/routes\.tsx$|^src/.*menuItems\.ts$|^package(-lock)?\.json$|^tests/support/'

branch=$(git -C "$repo" rev-parse --abbrev-ref HEAD 2>/dev/null)
behind=$(git -C "$repo" rev-list --count "HEAD..$base")
state="BEHIND"
shared=""
shared_total=0
if mb=$(git -C "$repo" merge-base HEAD "$base" 2>/dev/null) && [ -n "$mb" ]; then
  shared_all=$(git -C "$repo" -c core.quotepath=off diff --no-renames --name-only "$mb" "$base" | LC_ALL=C grep -E "$shared_re")
  shared=$(printf '%s\n' "$shared_all" | head -n 10)
  shared_total=$(printf '%s' "$shared_all" | grep -c .)
else
  shared="（共通の祖先がなく、比べられない。共有ファイルの変更があるものとして扱う）"
fi
[ -n "$shared" ] && state="BEHIND_SHARED"

echo "$state"
echo "いまの作業場所（$branch）は、最新の $base に、$behind 件の commit 分、遅れている。取り込んでいない commit（新しい順に5件まで）："
git -C "$repo" log "HEAD..$base" --max-count=5 --format='  %h %s'
if [ -n "$shared" ]; then
  echo "取り込んでいない分に、共有ファイルの変更が入っている（10件まで。合計 ${shared_total:-?} 件）："
  printf '%s\n' "$shared" | sed 's/^/  /'
else
  echo "取り込んでいない分に、共有ファイルの変更は入っていない。"
fi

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
elif [ "$mode" = "mr" ]; then
  echo "【MR を出す前に、人に最新へ合わせてもらう】AI は merge・rebase をしない（CLAUDE.md 7章）。人が、この作業用のブランチを最新の release/main に合わせたあと、もう一度 check-latest.sh を動かす。合わせるまで、push・MR に進まない（「このまま出す」と言われても出さない）。ここまでの変更は、作業用のブランチへ commit してよい。例：人が git fetch のあと、git merge origin/release/main で合わせる。積み重ね（開発フロー.md 8章）のときは、親のブランチに最新を取り込んでから、子に親を取り込む。"
  echo "  合わせるとぶつかる所（共有ファイル・メッセージ番号・Flyway の版）があれば、人が手で直す（CLAUDE.md 9章）。"
else
  if [ "$state" = "BEHIND_SHARED" ]; then
    echo "【途中の確認：人に知らせる】共有ファイルが変わっている。使っている共通部品・設計書が、古いかもしれない。人に、上の一覧を見せて、最新に合わせるかを決めてもらう（AI は merge・rebase をしない）。決まるまで、その共有ファイルに関わる所は、進めない。"
    exit 1
  fi
  echo "【途中の確認：続けてよい】遅れているが、共有ファイルの変更は入っていない。MR を出す前に、もう一度確かめる（mr）。"
  exit 0
fi
exit 1
