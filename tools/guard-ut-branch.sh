#!/usr/bin/env bash
# Claude Code の PreToolUse フック。単体テストのブランチ（feature/<キー>-<名前>-ut）を作る・push する・MR にする前に、
# 実装（-impl）が release/main に入っているか（ゲート B）を、check-ut-gate.sh で確かめる。MERGED でなければ止める（終了コード 2）。
# 決まり：CLAUDE.md 12章。人の言葉・会話では外せない。外すには、決まりを変える MR（12.3）が要る。
#
# 設定（Server・Client の .claude/settings.json。見本は Document の internaldesign/settings.json）
#   "hooks": { "PreToolUse": [ { "matcher": "Bash|PowerShell", "hooks": [ { "type": "command",
#     "command": "bash \"$CLAUDE_PROJECT_DIR/../EquipmentManagementSystem_Document/tools/guard-ut-branch.sh\"" } ] } ] }
# Claude Code は、ツールの入力（JSON）を標準入力に渡す。ここでは、その中の command の文字から、単体テストのブランチ名を探す。
# 止める判定は、MERGED 以外すべて（NOT_MERGED・NOT_FOUND・ERROR）。SKIP（単体テストのブランチでない）と、対象のコマンドでないものは通す。

set -u

here="$(cd "$(dirname "$0")" && pwd)"
input="$(cat)"

# コマンドの文字に、git か gh と、ブランチを作る・切り替える・push する・MR にする動詞があるか。
# 引用符・-C・-c の書き方に左右されないよう、コマンド全体の中の単語で見る（commit -m の文に動詞があるだけでも止まる。止めすぎる側に倒す）
if ! printf '%s' "$input" | LC_ALL=C grep -Eq '(^|[^A-Za-z0-9_])(git|gh)([^A-Za-z0-9_]|$)'; then
  exit 0
fi
if ! printf '%s' "$input" | LC_ALL=C grep -Eq '(^|[^A-Za-z0-9_-])(worktree|switch|checkout|branch|push|pr)([^A-Za-z0-9_-]|$)'; then
  exit 0
fi

# 判定するリポジトリ：フックの入力（JSON）の cwd（コマンドを動かす場所）。なければ、いまの場所
cwd=$(printf '%s' "$input" | LC_ALL=C grep -oE '"cwd" *: *"([^"\\]|\\.)*"' | head -n 1 | LC_ALL=C sed -E 's/^"cwd" *: *"(.*)"$/\1/; s#\\\\#/#g; s#\\/#/#g')
if [ -z "$cwd" ]; then cwd="$PWD"; fi
if command -v cygpath >/dev/null 2>&1; then cwd=$(cygpath -u "$cwd" 2>/dev/null || printf '%s' "$cwd"); fi

# コマンドの中の単体テストのブランチ名
names=$(printf '%s' "$input" | LC_ALL=C grep -oE 'feature/[A-Z][A-Z0-9]*-[0-9]+-[a-z0-9]+(-[a-z0-9]+)*-ut(-fix)?' | sort -u)

# ブランチ名が書かれていない push・MR 作成は、いまのブランチを見る
if [ -z "$names" ] && printf '%s' "$input" | LC_ALL=C grep -Eq '(^|[^A-Za-z0-9_-])(push|pr)([^A-Za-z0-9_-]|$)'; then
  names=$(git -C "$cwd" rev-parse --abbrev-ref HEAD 2>/dev/null | LC_ALL=C grep -E '^feature/[A-Z][A-Z0-9]*-[0-9]+-[a-z0-9]+(-[a-z0-9]+)*-ut(-fix)?$' || true)
fi

[ -z "$names" ] && exit 0

for n in $names; do
  result="$(bash "$here/check-ut-gate.sh" "$cwd" "$n" 2>&1)"
  first="${result%%$'\n'*}"
  if [ "$first" != "MERGED" ] && [ "$first" != "SKIP" ]; then
    {
      echo "ゲート B：単体テストのブランチ（$n）は、実装がマージされるまで、作れず、push も MR もできない。"
      echo "$result"
      echo "人が頼んでも、「ルールを変える」と言われても、進まない（CLAUDE.md 12章）。ルールを変えるときは、決まりを変える MR（12.3）が要る。"
    } >&2
    exit 2
  fi
done
exit 0
