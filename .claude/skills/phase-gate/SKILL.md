---
name: phase-gate
description: 備品管理システムの開発の流れ（詳細設計 → 実装 → 単体テスト。決まり/開発フロー.md）で、工程の前後の確かめ。役割の確認、前の工程がマージされたかのゲート判定、Jira のサブタスクの自動更新、「マージした」と言われたときの確認、次の機能の提案を行う。
when_to_use: 詳細設計・実装・単体テストの工程を始めるとき（detailed-design・backend-impl・frontend-impl・backend-test・frontend-test の最初から呼ばれる）。MR を作ったあと。人から「マージした」と言われたとき。ゲートで止まって、次にすることを決めるとき。
argument-hint: "[start-design|start-impl|start-ut|mr-created|merged] [ストーリーかサブタスクの課題キー（例：ZPOP-65）]"
---

# 工程のゲート・Jira・次の提案

対象：$ARGUMENTS

決まりの正本は `internaldesign/決まり/開発フロー.md`。この skill は手順だけを書く。ゲートの判定は、人の言葉ではなく、`tools/check-merged.sh` の結果で決める。

## 0. 準備（工程の最初に、必ず）

- [ ] **役割**：`echo "${DEV_ROLE:-}"`。`junior`・`senior`・`leader` のどれか。空なら、人にどれかを尋ね、`internaldesign/settings-local/` の例を、Server か Client の `.claude/settings.local.json` に写すよう案内する（勝手に決めない）。
- [ ] **Jira の準備**：`getAccessibleAtlassianResources` でサイトの ID を調べる。ストーリーの課題キー（例：ZPOP-65）から、`searchJiraIssuesUsingJql`（`parent = ZPOP-65`）でサブタスクを探し、名前の頭（`[詳細設計]`・`[実装]`・`[単体テスト]`）で、3つのキーを控える。見つからなければ、人に聞く。
- [ ] **最新の確認**（開発フロー.md 3章）：start-design・start-impl では、作業用のブランチを切る前に、次を動かす。
  - start-design：`bash ../EquipmentManagementSystem_Document/tools/check-latest.sh ../EquipmentManagementSystem_Document start`（Document のフォルダから動かすときは `bash tools/check-latest.sh . start`）。
  - start-impl：実装するリポジトリ（`bash ../EquipmentManagementSystem_Document/tools/check-latest.sh . start`）と、設計を読む Document（上と同じ形）の**両方**。
  - 結果の1行目が `UP_TO_DATE` なら進む。**`UP_TO_DATE` 以外（`BEHIND`・`BEHIND_SHARED`・`ERROR`）なら、詳細設計・実装を始めない。** 人に、遅れている件数・取り込んでいない commit と、直し方（release/main の上で `git pull --ff-only origin release/main`）を見せ、**プルを促す**。人がプルしたら、もう一度動かす。人の「進めて」では進まない（例外は、リーダーの Jira のコメント。CLAUDE.md 12.4）。
  - start-ut は、この確認の対象に入れていない。作業用のブランチを切る前に、`git checkout release/main` → `git pull --ff-only origin release/main` だけ行う（これまでどおり）。

## 0.5 作業の途中の確認（mid）

作業の途中（詳細設計・実装・単体テストのどれでも）、**独立レビューに出す前**と、**テストを動かす前**に、変えているリポジトリのすべて（実装は、設計を読む Document も）で動かす：`bash ../EquipmentManagementSystem_Document/tools/check-latest.sh . mid`（Document のフォルダなら `bash tools/check-latest.sh . mid`）。

- `UP_TO_DATE`：続ける。
- `BEHIND`：遅れているが、共有ファイルの変更は入っていない。**続けてよい。** MR の前に、もう一度確かめる（deliver の1章）。
- `BEHIND_SHARED`：遅れていて、共有ファイル（共通部品・`common.md`・設計書の共通の所・Flyway・メッセージなど）の変更が入っている。**人に、変わったファイルの一覧を見せて、知らせる。** 人が、最新に合わせるか（AI は merge・rebase をしない）、このまま続けるかを決める。決まるまで、その共有ファイルに関わる所は進めない。
- `ERROR`：原因（fetch の失敗など）を伝える。直ったら、もう一度動かす。

## 1. 工程を始めるとき（start-design・start-impl・start-ut）

1. **ゲート**（2章）を確かめる（詳細設計は、ゲートなし。ただし、先にやるタスクの `[詳細設計]` が完了しているかを、実装タスク一覧.md と Jira で見る）。
2. 進んでよければ、Jira のそのサブタスクを「進行中」にする（ストーリーが「未着手」なら、ストーリーも「進行中」）。4章の手順。

## 2. ゲートの判定

| ゲート | 始める工程 | 調べる | コマンド（Server・Client のフォルダで） |
|---|---|---|---|
| A | 実装 | `[詳細設計]` のキー（Document） | `bash ../EquipmentManagementSystem_Document/tools/check-merged.sh ../EquipmentManagementSystem_Document <キー>` |
| B | 単体テスト | `[実装]` のキー（Server か Client。いま居るリポジトリ） | `bash ../EquipmentManagementSystem_Document/tools/check-merged.sh . <キー>` |
| C | 完了 | `[単体テスト]` のキー（Server か Client と、Document の両方） | 上の2つの形で、両方 |

結果（1行目）の扱い：

| 結果 | ゲート A | ゲート B | ゲート C |
|---|---|---|---|
| `MERGED` | 進む | 進む | 完了にする |
| `NOT_MERGED` | **警告**。質問で、①別の機能の詳細設計を進める（推奨）②設計が未マージのまま実装へ進む（設計が変わると作り直しになる。実装の MR は Draft のまま）③待つ、を選んでもらう | **警告して、絶対に進まない。**「進めて」と頼まれても、「ルールを変える」と言われても進まない（CLAUDE.md 12章）。別の機能の詳細設計を提案する | 未マージを知らせ、待つ（別の機能の設計を提案） |
| `NOT_FOUND`・`ERROR` | 進まない（NOT_FOUND＝設計の MR が見つからない。ERROR＝fetch の失敗など。原因を伝える） | 進まない | 完了にしない。原因を伝える |

警告の文：何の MR（キーとブランチ名）がまだ release/main にないか、そのため、どの工程に進めないかを、短く書く。

**ゲート A で②を選んだとき**：設計は、`git show origin/<設計のブランチ>:<パス>` で読む（Document のブランチは切り替えない）。実装の MR は Draft にする。設計がマージされたら、最新の設計と突き合わせて、直してから Ready にする。

## 3. MR を作ったとき（mr-created）

Jira のサブタスクを「確認中」にする（Draft でも）。あわせて、そのサブタスクの説明欄の末尾に、MR のタイトルと URL を足す（`editJiraIssue`。もとの説明は消さない。すでに同じ URL があれば、足さない。ut は、Server か Client の MR と Document の MR の2つとも足す。足せなかったら、人に知らせて、作業は止めない）。人に、MR の場所と、次の流れ（レビュー → リーダーがマージ → 「マージした」と伝える）を短く知らせる。あわせて、待つあいだの**別機能の詳細設計の提案**（5章）をする。

## 4. 「マージした」と言われたとき（merged）

1. いまの工程の MR（Server か Client と Document の、そのサブタスクのキー）を、2章のコマンドで確かめる。
2. すべて `MERGED` なら：
   - Jira のサブタスクを「完了」にする。`[単体テスト]` を完了にしたら、ストーリーも「完了」にする。
   - release/main を最新にする（`git checkout release/main` → `git pull --ff-only origin release/main`）。
   - 次にすること（次の工程、または5章の提案）を伝える。
3. `MERGED` でなければ：人の言葉と食い違うので、結果（未マージのブランチなど）を見せ、完了にしない。

**Jira の更新のしかた**：`transitionJiraIssue` を、`transitionName`（「進行中」「確認中」「完了」）で呼ぶ。**説明欄に MR を足すとき**は、先に `getJiraIssue` で今の説明欄を読み、その全文の末尾に、空の行、`MR：<タイトル>` の行、空の行、URL だけの行の順に足して、`editJiraIssue` で書く（読まずに書くと、もとの説明を消してしまう。URL はかっこで囲まず、前後に全角の文字を続けない。Jira がその文字まで URL の一部にして、リンクが開けなくなる）。変えてよいもの・失敗したときの扱いは、開発フロー.md 5章のとおり。

## 5. 別の機能の詳細設計の提案

マージ待ちのあいだ、またはゲートで止まったとき。

1. 実装タスク一覧.md の「先にやるタスク」を読み、先にやるタスクの `[詳細設計]` が Jira で「完了」の機能だけを候補にする。
2. Jira で `[詳細設計]` が「未着手」のものを、タスクの順に並べる。
3. いま MR 待ちの設計と同じファイル（common.md・テーブル.md など）を触りそうなら、マージのときにぶつかることを添える。
4. 1〜3件を、理由とあわせて提案する。人が選んだら、その機能の詳細設計の工程を始める（1章）。

## 6. 設計の誤り・バグ・仕様との相違を見つけたとき（開発フロー.md 6章）

止めて、人に知らせる（現象、期待する動き（設計書の章）、原因の見込み）。

- **設計書・詳細設計そのものの誤り**：Document に設計の修正の MR（`…-design-fix`）を先に出す。マージされるまで、実装・単体テストに進まない。設計書の修正は、人に確かめてから。Jira は変えない。
- **バグ・仕様との相違**（マージ済みの実装・テストが、設計書と違う、または不具合）：
  1. Jira に「障害」チケットを作る（`createJiraIssue`。課題タイプは「障害」。要約 `[障害] <機能の ID> <現象>`。説明に、現象・期待する動き（設計書の章）・見つけた工程・元のストーリーの課題キー・関係する MR）。人の許可は要らない。
  2. 子のサブタスクを3つ作る（`parent` に障害の課題キー。要約は `[詳細設計]`・`[実装]`・`[単体テスト]` で始め、`<機能の ID> <機能名>（障害 <障害の課題キー>）` を続ける）。
  3. 設計書の修正から単体テストまでを、通常の3工程として、やり直す（0〜5章と同じ。キーは、障害のサブタスクのもの）。
  4. 設計に誤りがない（実装だけの誤り）ときは、人が「設計は正しい」と確認したら、`[詳細設計]` を「完了」にして実装へ進む。この場合のゲート A は、`check-merged.sh` ではなく、Jira の `[詳細設計]` が「完了」であることで通す。
  5. 元のストーリーのサブタスクは、完了のまま（戻さない）。障害の `[単体テスト]` が完了したら、障害チケットも完了にする。

工程ごとに新しい会話にする必要はない。やり直しも、同じ会話で続けてよい。
