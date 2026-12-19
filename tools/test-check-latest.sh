#!/usr/bin/env bash
# check-latest.sh と guard-start-branch.sh のテスト。一時の origin と、2つの作業場所（dev・other）を作って確かめる。
# dev が「いま作業する人」、other が「もう1人」。other が release/main を進めたあと、dev がプルしていない状態を作る。
set -u
here="$(cd "$(dirname "$0")" && pwd)"
check="$here/check-latest.sh"
guard="$here/guard-start-branch.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
fail=0
ok() { echo "  ok   $1"; }
ng() { echo "  FAIL $1"; fail=$((fail + 1)); }

first_line() { printf '%s' "$1" | head -n 1; }

expect_check() { # 名前 期待する1行目 期待する終了コード フォルダ モード
  local name="$1" want="$2" wantrc="$3" dir="$4" mode="$5" out rc
  out="$(bash "$check" "$dir" "$mode" 2>&1)"; rc=$?
  if [ "$(first_line "$out")" = "$want" ] && [ "$rc" = "$wantrc" ]; then ok "$name"; else ng "$name（期待：$want/$wantrc、結果：$(first_line "$out")/$rc）"; fi
}

expect_guard() { # 名前 期待する終了コード cwd コマンドの文字
  local name="$1" want="$2" cwd="$3" cmd="$4" rc esc
  esc=$(printf '%s' "$cmd" | sed 's/\\/\\\\/g; s/"/\\"/g')
  ( cd "$work" && printf '{"tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$cwd" "$esc" | bash "$guard" >/dev/null 2>&1 ); rc=$?
  if [ "$rc" = "$want" ]; then ok "$name"; else ng "$name（期待：$want、結果：$rc）"; fi
}

git init -q --bare -b release/main "$work/origin.git"
git clone -q "$work/origin.git" "$work/dev" 2>/dev/null
git clone -q "$work/origin.git" "$work/other" 2>/dev/null
for d in dev other; do ( cd "$work/$d" && git config user.email t@example.com && git config user.name t ); done

cd "$work/dev" || exit 1
git checkout -q -b release/main
echo a > a.txt; git add a.txt; git commit -q -m "最初の commit"; git push -q -u origin release/main
cd "$work/other" && git fetch -q origin && git checkout -q -B release/main origin/release/main

echo "[check-latest.sh：最新のとき]"
expect_check "release/main が最新 → UP_TO_DATE（start）" UP_TO_DATE 0 "$work/dev" start
expect_check "release/main が最新 → UP_TO_DATE（mr）" UP_TO_DATE 0 "$work/dev" mr

# もう1人が release/main を進める
cd "$work/other" || exit 1
echo b > b.txt; git add b.txt; git commit -q -m "ZPOP-1 別の機能を足した"; git push -q origin release/main

echo "[check-latest.sh：遅れているとき]"
expect_check "dev は未プル → BEHIND（start）" BEHIND 1 "$work/dev" start
expect_check "dev は未プル → BEHIND（mr）" BEHIND 1 "$work/dev" mr
out="$(bash "$check" "$work/dev" start 2>&1)"
if printf '%s' "$out" | grep -q 'git pull --ff-only origin release/main' && printf '%s' "$out" | grep -q 'ZPOP-1 別の機能を足した'; then ok "release/main の上：pull の直し方と、取り込んでいない commit を出す"; else ng "release/main の上：直し方と commit が出ない"; fi

# dev は、作業用のブランチの上にいる（古い release/main から切ったもの）
cd "$work/dev" && git checkout -q -b feature/ZPOP-10-sample-impl
echo c > c.txt; git add c.txt; git commit -q -m "ZPOP-10 作った"
expect_check "作業用のブランチも遅れている → BEHIND（start）" BEHIND 1 "$work/dev" start
out="$(bash "$check" "$work/dev" start 2>&1)"
if printf '%s' "$out" | grep -q 'worktree add -b'; then ok "作業用のブランチの上：新しい作業場所の作り方を出す"; else ng "作業用のブランチの上：作り方が出ない"; fi
out="$(bash "$check" "$work/dev" mr 2>&1)"
if printf '%s' "$out" | grep -q 'merge・rebase をしない' && printf '%s' "$out" | grep -q 'push・MR に進まない'; then ok "mr：AI は merge・rebase をしないと伝える"; else ng "mr：merge・rebase の注意が出ない"; fi

echo "[check-latest.sh：途中の確認（mid）と、共有ファイル]"
# いまは、共有ファイルでない b.txt だけが遅れている
out="$(bash "$check" "$work/dev" mid 2>&1)"; rc=$?
if [ "$(first_line "$out")" = "BEHIND" ] && [ "$rc" = 0 ] && printf '%s' "$out" | grep -q '続けてよい'; then ok "mid：共有ファイルの変更がない遅れ → BEHIND、終了コード 0（続けてよい）"; else ng "mid：共有でない遅れ（結果：$(first_line "$out")/$rc）"; fi
# もう1人が、共有ファイル（Client の common、Server の Flyway、Document の common.md）を足す
cd "$work/other" || exit 1
mkdir -p src/common internaldesign/詳細設計 src/main/resources/db/migration
echo x > src/common/util.ts; echo y > "internaldesign/詳細設計/common.md"; echo z > src/main/resources/db/migration/V99__x.sql
git add . && git commit -q -m "ZPOP-2 共通部品を足した" && git push -q origin release/main
for m in start mr; do expect_check "共有ファイルの変更が入った → BEHIND_SHARED（$m）" BEHIND_SHARED 1 "$work/dev" "$m"; done
out="$(bash "$check" "$work/dev" start 2>&1)"
if printf '%s' "$out" | grep -q 'src/common/util.ts' && printf '%s' "$out" | grep -q '合計 3 件'; then ok "start：共有ファイルの一覧と、合計の件数を出す"; else ng "start：一覧・合計が出ない"; fi
out="$(bash "$check" "$work/dev" mid 2>&1)"; rc=$?
if [ "$(first_line "$out")" = "BEHIND_SHARED" ] && [ "$rc" = 1 ]; then ok "mid：共有ファイルの変更を含む遅れ → BEHIND_SHARED、終了コード 1"; else ng "mid：共有の遅れ（結果：$(first_line "$out")/$rc）"; fi
if printf '%s' "$out" | grep -q 'src/common/util.ts' && printf '%s' "$out" | grep -q '詳細設計/common.md' && printf '%s' "$out" | grep -q 'db/migration/V99__x.sql'; then ok "共有ファイルの名前（日本語の名前を含む）を一覧に出す"; else ng "共有ファイルの一覧が出ない"; fi
if printf '%s' "$out" | grep -q 'b.txt'; then ng "共有でない b.txt まで一覧に出た"; else ok "共有でないファイル（b.txt）は一覧に出さない"; fi

echo "[共有ファイルの正規表現（shared_re）：実際のパスで、当たる・当たらない]"
shared_re=$(grep '^shared_re=' "$here/check-latest.sh" | sed "s/^shared_re='//; s/'\$//")
for f in \
  internaldesign/CLAUDE.md "internaldesign/決まり/開発フロー.md" "internaldesign/詳細設計/common.md" "internaldesign/詳細設計/criteria.md" "internaldesign/詳細設計/テーブル.md" \
  internaldesign/API設計.md internaldesign/画面設計.md internaldesign/データ設計.md externaldesign/画面一覧.md .claude/skills/phase-gate/SKILL.md tools/check-latest.sh .github/workflows/x.yml \
  CLAUDE.md .claude/rules/java.md build.gradle settings.gradle \
  src/main/java/jp/co/highjunk/equipment/common/constant/RoleCode.java src/main/java/jp/co/highjunk/equipment/dao/criteria/LoanCriteria.java \
  src/main/java/jp/co/highjunk/equipment/dao/mapper/custom/X.java src/main/resources/errormessage.properties src/main/resources/db/migration/V1__x.sql \
  src/main/resources/jp/co/highjunk/equipment/dao/mapper/UsersMapper.xml mybatis-generator/generatorConfig.xml src/test/java/jp/co/highjunk/equipment/testsupport/CsrfTestHelper.java \
  src/common/api/client.ts src/routes.tsx src/common/components/menuItems.ts package.json package-lock.json tests/support/mock.ts; do
  if printf '%s\n' "$f" | LC_ALL=C grep -Eq "$shared_re"; then ok "共有ファイルに当たる：$f"; else ng "当たらない（当たるはず）：$f"; fi
done
for f in \
  "internaldesign/詳細設計/equipment/mine/borrow.md" internaldesign/実装タスク一覧.md "evidence/20261213_x/テスト結果.md" \
  src/features/equipment/mine/pages/BorrowPage.tsx tests/equipment/mine/borrow.spec.ts src/main/java/jp/co/highjunk/equipment/api/equipment/mine/borrow/BorrowController.java \
  src/main/resources/application-dev.yml src/main/resources/logback-spring.xml src/test/java/jp/co/highjunk/equipment/api/equipment/mine/BorrowTest.java README.md; do
  if printf '%s\n' "$f" | LC_ALL=C grep -Eq "$shared_re"; then ng "当たる（当たらないはず）：$f"; else ok "共有ファイルに当たらない：$f"; fi
done

echo "[check-latest.sh：ERROR]"
expect_check "フォルダがない → ERROR" ERROR 3 "$work/none" start
expect_check "mid：フォルダがない → ERROR" ERROR 3 "$work/none" mid
expect_check "モードが違う → ERROR" ERROR 3 "$work/dev" later
( cd "$work" && git init -q lonely ) && expect_check "origin がない → ERROR" ERROR 3 "$work/lonely" start
mkdir -p "$work/plain" && expect_check "git のフォルダではない → ERROR" ERROR 3 "$work/plain" start

echo "[check-latest.sh：読むだけ（何も変えない）]"
before="$(cd "$work/dev" && git rev-parse HEAD && git rev-parse --abbrev-ref HEAD && git status --porcelain)"
bash "$check" "$work/dev" start >/dev/null 2>&1
after="$(cd "$work/dev" && git rev-parse HEAD && git rev-parse --abbrev-ref HEAD && git status --porcelain)"
if [ "$before" = "$after" ]; then ok "動かしたあとも、HEAD・ブランチ・作業中のファイルは同じ"; else ng "動かしたあとに、HEAD・ブランチ・作業中のファイルが変わった"; fi

echo "[guard-start-branch.sh：遅れているとき]"
cd "$work/dev" && git checkout -q release/main
IMPL=feature/ZPOP-20-sample-impl
DESIGN=feature/ZPOP-21-sample-design
expect_guard "未プル：switch -c …-impl → 止める" 2 "$work/dev" "git switch -c $IMPL"
expect_guard "未プル：checkout -b …-design → 止める" 2 "$work/dev" "git checkout -b $DESIGN"
expect_guard "未プル：worktree add -b …-impl（もとの指定なし）→ 止める" 2 "$work/dev" "git worktree add -b $IMPL ../wt"
expect_guard "未プル：…-impl-fix → 止める" 2 "$work/dev" "git switch -c ${IMPL}-fix"
expect_guard "未プル：Jira の課題がない名前の …-design → 止める" 2 "$work/dev" "git switch -c feature/latest-check-design"
expect_guard "未プル：引用符つきの -C → 止める" 2 "$work/dev" "git -C \"$work/dev\" switch -c $IMPL"
expect_guard "未プル：git branch …-impl → 止める" 2 "$work/dev" "git branch $IMPL"
expect_guard "未プル：origin/release/main をもとにする worktree add → 通す（fetch で最新になる）" 0 "$work/dev" "git worktree add -b $IMPL ../wt origin/release/main"
expect_guard "未プル：switch -c <名前> origin/release/main → 通す" 0 "$work/dev" "git switch -c $IMPL origin/release/main"
expect_guard "未プル：もとが origin/release/main~3（古い所）→ 止める" 2 "$work/dev" "git worktree add -b $IMPL ../wt origin/release/main~3"
expect_guard "未プル：もとが origin/release/main^ → 止める" 2 "$work/dev" "git switch -c $IMPL origin/release/main^"
expect_guard "未プル：コメントに origin/release/main を書いただけ → 止める" 2 "$work/dev" "git switch -c $IMPL # origin/release/main"
expect_guard "未プル：別のコマンドに origin/release/main を書いただけ → 止める" 2 "$work/dev" "git switch -c $IMPL; git log origin/release/main"
expect_guard "未プル：&& でつなげた別のコマンド → 止める" 2 "$work/dev" "git switch -c $IMPL && git log origin/release/main"
expect_guard "未プル：-c に名前をくっつけた書き方 → 止める" 2 "$work/dev" "git switch -c$IMPL"
expect_guard "未プル：-b に名前をくっつけた書き方 → 止める" 2 "$work/dev" "git checkout -b$IMPL"
expect_guard "未プル：checkout --orphan → 止める" 2 "$work/dev" "git checkout --orphan $IMPL"
expect_guard "未プル：名前に _ が入る …-impl → 止める" 2 "$work/dev" "git switch -c feature/ZPOP-23-user_mgmt-impl"
expect_guard "未プル：-ut の名前に design が入る（…-add-design-ut）→ 通す" 0 "$work/dev" "git switch -c feature/ZPOP-24-add-design-ut"
expect_guard "未プル：単体テスト（-ut）は、ここでは見ない → 通す" 0 "$work/dev" "git switch -c feature/ZPOP-22-sample-ut"
expect_guard "未プル：ブランチ名のない git status → 通す" 0 "$work/dev" "git status"
expect_guard "未プル：git push（作る書き方でない）→ 通す" 0 "$work/dev" "git push -u origin $IMPL"
expect_guard "未プル：git branch -D（消す）→ 通す" 0 "$work/dev" "git branch -D $IMPL"
expect_guard "未プル：git でないコマンド → 通す" 0 "$work/dev" "ls feature/ZPOP-20-sample-impl"

echo "[guard-start-branch.sh：プルしたあと]"
cd "$work/dev" && git pull -q --ff-only origin release/main
expect_check "プルしたあと → UP_TO_DATE" UP_TO_DATE 0 "$work/dev" start
expect_check "プルしたあと → UP_TO_DATE（mid）" UP_TO_DATE 0 "$work/dev" mid

echo "[check-latest.sh：名前を変えて共有の外へ出した・共通の祖先がない]"
git init -q --bare -b release/main "$work/o2.git"
git clone -q "$work/o2.git" "$work/d2" 2>/dev/null; git clone -q "$work/o2.git" "$work/x2" 2>/dev/null
for d in d2 x2; do ( cd "$work/$d" && git config user.email t@example.com && git config user.name t ); done
( cd "$work/d2" && git checkout -q -b release/main && mkdir -p src/common && echo 1 > src/common/u.ts && git add . && git commit -q -m base && git push -q -u origin release/main )
( cd "$work/x2" && git fetch -q origin && git checkout -q -B release/main origin/release/main && git mv src/common/u.ts src/moved.ts && git commit -q -m "共有の外へ移した" && git push -q origin release/main )
out="$(bash "$check" "$work/d2" mid 2>&1)"; rc=$?
if [ "$(first_line "$out")" = "BEHIND_SHARED" ] && [ "$rc" = 1 ] && printf '%s' "$out" | grep -q 'src/common/u.ts'; then ok "名前を変えて共有の外へ出しても、元の共有ファイル（src/common/u.ts）を見つける"; else ng "名前の変更を見逃した（結果：$(first_line "$out")/$rc）"; fi
( cd "$work" && git init -q -b release/main orph && cd orph && git config user.email t@example.com && git config user.name t && git remote add origin "$work/o2.git" && echo o > o.txt && git add . && git commit -q -m "別の履歴" )
out="$(bash "$check" "$work/orph" mid 2>&1)"; rc=$?
if [ "$(first_line "$out")" = "BEHIND_SHARED" ] && [ "$rc" = 1 ] && printf '%s' "$out" | grep -q '共通の祖先がなく'; then ok "共通の祖先がない → BEHIND_SHARED（安全側）"; else ng "共通の祖先がない場合（結果：$(first_line "$out")/$rc）"; fi
expect_guard "プル後：switch -c …-impl → 通す" 0 "$work/dev" "git switch -c $IMPL"
expect_guard "プル後：checkout -b …-design → 通す" 0 "$work/dev" "git checkout -b $DESIGN"

echo
if [ "$fail" = 0 ]; then echo "すべて成功"; exit 0; else echo "$fail 件失敗"; exit 1; fi
