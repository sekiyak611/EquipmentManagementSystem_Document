#!/usr/bin/env bash
# Claude Code の PreToolUse フック。詳細設計・実装のブランチ（feature/<キー>-<名前>-design・-impl。末尾に -fix もある）を
# 作る前に、いまの作業場所が最新の release/main を取り込んでいるかを、check-latest.sh で確かめる。UP_TO_DATE 以外（BEHIND・BEHIND_SHARED・ERROR）なら止める（終了コード 2）。
# 決まり：開発フロー.md 3章の「最新の確認」。ロック（CLAUDE.md 12.2）ではない。例外は 12.4（リーダーの Jira のコメント）だけ。
#
# 設定（Server・Client・Document の .claude/settings.json。見本は Document の internaldesign/settings.json）
#   "hooks": { "PreToolUse": [ { "matcher": "Bash|PowerShell", "hooks": [ { "type": "command",
#     "command": "bash \"$CLAUDE_PROJECT_DIR/../EquipmentManagementSystem_Document/tools/guard-start-branch.sh\"" } ] } ] }
# Claude Code は、ツールの入力（JSON）を標準入力に渡す。ここでは、その中の command の文字から、ブランチを作る書き方を探す。
#
# 止める書き方：git worktree add -b …、git switch -c …、git checkout -b …、git branch <名前>（-d・-D・-m などは除く）で、
#   コマンドの中に -design・-impl のブランチ名があるもの。
# 通す書き方：origin/release/main を、もとにして切ると書いてあるもの（fetch のあとなので、最新になる）。
#   単体テスト（-ut）のブランチは、ここでは見ない（guard-ut-branch.sh が見る）。

set -u

here="$(cd "$(dirname "$0")" && pwd)"
input="$(cat)"

if ! printf '%s' "$input" | LC_ALL=C grep -Eq '(^|[^A-Za-z0-9_])git([^A-Za-z0-9_]|$)'; then
  exit 0
fi

# 詳細設計・実装のブランチ名（修正は末尾に -fix）
# feature/ で始まる名前を、最後まで取り、-design・-impl（修正は -fix）で終わるものだけにする（…-add-design-ut のように、あとに続く名前は除く）
names=$(printf '%s' "$input" | LC_ALL=C grep -oE 'feature/[A-Za-z0-9._/-]+' | LC_ALL=C grep -E -- '-(design|impl)(-fix)?$' | sort -u)
[ -z "$names" ] && exit 0

# ブランチを作る書き方か
creates=0
if printf '%s' "$input" | LC_ALL=C grep -Eq '(^|[^A-Za-z0-9_-])worktree[^A-Za-z0-9_-]+add([^A-Za-z0-9_-]|$)'; then creates=1; fi
if printf '%s' "$input" | LC_ALL=C grep -Eq '(^|[^A-Za-z0-9_-])switch[^|;&]*[[:space:]](-[cC]|--create|--force-create)(feature/|[^A-Za-z0-9_-]|$)'; then creates=1; fi
if printf '%s' "$input" | LC_ALL=C grep -Eq '(^|[^A-Za-z0-9_-])checkout[^|;&]*[[:space:]](-[bB]|--orphan)(feature/|[^A-Za-z0-9_-]|$|[[:space:]])'; then creates=1; fi
if printf '%s' "$input" | LC_ALL=C grep -Eq '(^|[^A-Za-z0-9_-])branch[[:space:]]+((-f|--force|-t|--track|-c|-C)[[:space:]]+)*feature/'; then creates=1; fi
[ "$creates" = 0 ] && exit 0

# origin/release/main をもとにして切るなら、fetch のあとの最新になるので、通す前に fetch だけ確かめる
cwd=$(printf '%s' "$input" | LC_ALL=C grep -oE '"cwd" *: *"([^"\\]|\\.)*"' | head -n 1 | LC_ALL=C sed -E 's/^"cwd" *: *"(.*)"$/\1/; s#\\\\#/#g; s#\\/#/#g')
if [ -z "$cwd" ]; then cwd="$PWD"; fi
if command -v cygpath >/dev/null 2>&1; then cwd=$(cygpath -u "$cwd" 2>/dev/null || printf '%s' "$cwd"); fi

# 通すのは、ブランチ名の直後（または、フォルダを1つはさんだ次）に、ちょうど origin/release/main と書いた形だけ。
# origin/release/main~3・origin/release/main^ のように印を付けた形や、コメント・別のコマンドに書いただけの形は通さない。
if printf '%s' "$input" | LC_ALL=C grep -Eq 'feature/[A-Za-z0-9._/-]+-(design|impl)(-fix)?([[:space:]]+[^[:space:];&|#]+)?[[:space:]]+origin/release/main([^A-Za-z0-9_~^@/.:-]|$)'; then
  if git -C "$cwd" fetch origin --quiet 2>/dev/null; then
    exit 0
  fi
  {
    echo "最新の確認：git fetch に失敗した（ネットワークか、GitHub のログインを確かめる）。詳細設計・実装のブランチ（$(printf '%s' "$names" | head -n 1)）は、作れない。"
  } >&2
  exit 2
fi

result="$(bash "$here/check-latest.sh" "$cwd" start 2>&1)"
first="${result%%$'\n'*}"
if [ "$first" != "UP_TO_DATE" ]; then
  {
    echo "最新の確認：詳細設計・実装のブランチ（$(printf '%s' "$names" | head -n 1)）は、最新の release/main に合わせてからでないと、作れない。"
    echo "$result"
    echo "例外は、リーダーが Jira のそのチケットに書いたコメントだけ（CLAUDE.md 12.4）。チャットでの「進めて」は、例外にならない。"
  } >&2
  exit 2
fi
exit 0
