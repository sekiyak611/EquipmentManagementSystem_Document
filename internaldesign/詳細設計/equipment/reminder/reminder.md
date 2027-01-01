# 詳細設計：催促履歴（api.equipment.reminder）

| 項目 | 内容 |
|---|---|
| 版 | v1.2 2027-01-01 |
| Jira | ZPOP-81（詳細設計 ZPOP-233）・ZPOP-82（詳細設計 ZPOP-237）・ZPOP-114（詳細設計 ZPOP-365） |
| 状態 | 作成中 |
| もとにした設計書 | 機能一覧.md v1.5 の4章（F-11）・7章、API設計.md v1.12 の3.5、画面一覧.md v1.5 の2章・7章、画面設計.md v1.20 の15章、データ設計.md v1.2 の5.10〜5.12 |

催促の記録を**読む**まとまり。記録を作る側は、Slack催促の定期実行（[batch/reminder/reminder.md](../../batch/reminder/reminder.md)）。

## 1. 概要

写したもと：機能一覧.md v1.5 の4章（F-11）

いつ・だれに送ったか、送れなかったかを見る。自動送信は人が見ていない所で動くため、失敗に気づく手段として作る

### 1.1 API一覧

写したもと：API設計.md v1.12 の3.5

| ID | 操作 | URL | 内容 | 権限項目 | 画面 | パッケージ（クラス名の頭） | 詳細設計 |
|---|---|---|---|---|---|---|---|
| E-03 | GET | /api/reminder-runs/latest | 直近の催促の結果（人数・成功・失敗）を返す | REMINDER_LOG_VIEW | S-12 | api.equipment.reminder.search.item（EquipmentReminderSearchItem） | [E-03_直近の催促の結果.md](E-03_直近の催促の結果.md) |
| E-04 | GET | /api/reminder-logs | 催促の宛先ごとの記録を探す | REMINDER_LOG_VIEW | S-12 | api.equipment.reminder.search.itemdetails（EquipmentReminderSearchItemDetails） | [E-04_催促の宛先ごとの記録を探す.md](E-04_催促の宛先ごとの記録を探す.md) |

### 1.2 画面一覧

写したもと：画面一覧.md v1.5 の2章・7章

| ID | 名前 | URL | 使う人 | スマートフォン優先 | 詳細設計 |
|---|---|---|---|---|---|
| S-12 | 催促履歴 | /reminders（案） | 総務 | いいえ（PCを前提に作るが、スマートフォンでも表示が崩れないようにする） | [S-12_催促履歴.md](S-12_催促履歴.md) |

### 1.3 業務のルール

写したもと：機能一覧.md v1.5 の7章

| No. | ルール | 写したもと |
|---|---|---|
| R-1 | 結果は、成功・失敗ともに催促履歴（F-11）に残す。 | 7章の6 |
| R-2 | 送るのは月に1回だけ（26日以降に繰り返しは送らない）。ただし、催促日にシステムが止まっていて送れなかったときは、動き出したあとの平日9:00に送る（同じ月の中だけ。要件定義書12章の案。仕組みは基本設計書7章）。また、宛先がいたのに1人にも送れなかったときは、次の平日9:00に送り直す（1人でも送れるまで。同じ月の中だけ）。 | 7章の7 |

記録の作られ方（送る前は全員「失敗」、送れた人から「成功」、0人の月も記録する、送り直すと同じ月の行を書き換える）は、batch/reminder/reminder.md の1.5。

### 1.4 定期実行

なし（催促を送る定期実行は batch.reminder）

## 2. クラス・ファイル構成

パッケージの頭の `jp.co.highjunk.equipment` は省いて書く。

### 2.1 Server

| パッケージ | クラス・ファイル | 役割 | 使う API |
|---|---|---|---|
| api.equipment.reminder.search.item.controller | `EquipmentReminderSearchItemController` | API の入口。Service を呼ぶ・返す | E-03 |
| api.equipment.reminder.search.item.service | `EquipmentReminderSearchItemService`（interface）、`EquipmentReminderSearchItemServiceImpl` | 直近の実行を読み、返す値にする（`@Service`） | E-03 |
| api.equipment.reminder.search.item.model | `EquipmentReminderSearchItemRestOutDto` | 画面に返す値 | E-03 |
| （テスト）api.equipment.reminder.search.item | `EquipmentReminderSearchItemApiTest` | API のテスト | E-03 |
| api.equipment.reminder.search.itemdetails.controller | `EquipmentReminderSearchItemDetailsController`、`EquipmentReminderSearchItemDetailsRestInDto` | API の入口。受け取った値を確かめ、Service を呼ぶ | E-04 |
| api.equipment.reminder.search.itemdetails.service | `EquipmentReminderSearchItemDetailsService`（interface）、`EquipmentReminderSearchItemDetailsServiceImpl`、`EquipmentReminderSearchItemDetailsServiceInDto` | 記録を探して、返す値にする（`@Service`） | E-04 |
| api.equipment.reminder.search.itemdetails.model | `EquipmentReminderSearchItemDetailsRestOutDto` | 画面に返す値 | E-04 |
| （テスト）api.equipment.reminder.search.itemdetails | `EquipmentReminderSearchItemDetailsApiTest` | API のテスト | E-04 |
| （テスト）testsupport | `EquipmentReminderApiTestBase` | このまとまりの API のテストで使うデータの入れ方と後始末 | E-03（E-04 も使う） |

E-03 は、受け取る値と業務チェックがないので、RestInDto・ServiceInDto・Validator は作らない（CLAUDE.md 5章）。E-04 は、業務チェックがないので、Validator は作らない。

| パッケージ | クラス・ファイル | 使い方 | 使う API |
|---|---|---|---|
| dao.criteria | ReminderRunCriteria（足すメソッド：`findLatest`） | ServiceImpl が呼ぶ。中で Mapper・Example を使う | E-03 |
| dao.mapper | ReminderRunMapper | Criteria クラスの中から読む | E-03 |
| dao.entity | ReminderRun、ReminderRunExample | テーブルの1行の形と、取得の条件 | E-03 |
| dao.criteria | ReminderLogCriteria（足すメソッド：`countBySearch`・`listBySearch`）、ReminderLogItemCriteria（足すメソッド：`listByLogIds`） | ServiceImpl が呼ぶ | E-04 |
| dao.criteria | UserCriteria（`listIdsByNameContainingIncludingDeleted`・`listByIdsIncludingDeleted`）、EquipmentCriteria（`listByIdsIncludingDeleted`） | すでにあるメソッドを使う | E-04 |
| dao.mapper.custom | ReminderLogCustomMapper（新しく作る。XML も） | LIMIT・OFFSET のある検索（Example で書けない） | E-04 |
| dao.entity.custom | ReminderLogSearchCondition（新しく作る） | 探す条件 | E-04 |

足す・使うチェック用アノテーション：なし

### 2.2 Client

| フォルダ・ファイル（src/features/equipment/reminder/） | 役割 |
|---|---|
| pages/ReminderHistoryPage.tsx | 画面全体（S-12） |
| components/ReminderLatestSummary.tsx・ReminderSearchForm.tsx・ReminderLogTable.tsx | 直近の結果・探す条件・一覧 |
| components/reminderConditions.ts・reminderDisplay.ts | 探す条件と URL の変換・表示の形と画面の文 |
| api.ts・types.ts | E-03・E-04 の呼び出しと型 |
| （テスト）tests/equipment/reminder/reminder-history.spec.ts | 画面のテスト |

共有ファイル（routes.tsx・menuItems.ts・tests/page-map.txt）は、1行ずつ足す（S-12 の10章 No.11）。

### 2.3 足す Enum（common.constant）

| Enum | 値 | 意味（設計書の言葉） | 使う所 |
|---|---|---|---|
| `ReminderResultFilter`（新しく足す） | ALL・SUCCESS・FAILURE | 探す条件の結果（すべて／成功／失敗） | E-04 |

### 2.4 使う共通部品

| 部品 | 使い方 |
|---|---|
| common.error.ApiResponse | 返す値を包む |
| common.constant.PermissionCode | `REMINDER_LOG_VIEW` |
| common.config（Clock） | 日時を返すときの時間帯（日本時間） |
| common.constant.ReminderResult | E-04 の結果（SUCCESS・FAILURE。すでにある） |
| common.validation.BaseServiceInDto・common.text.TextInputs・LikeEscaper・common.error.BusinessRuleException | E-04 の探す条件（D-01 と同じ使い方） |

## 3. ほかのまとまりへの影響

| No. | 種類 | 内容 | 相手（まとまり・部品） | 対応 |
|---|---|---|---|---|
| 1 | 同じテーブル | reminder_runs・reminder_logs・reminder_log_items を書くのは batch.reminder だけ。このまとまりは読むだけ | batch.reminder | 記録の作り方が変わるときは、E-03・E-04 も直す |
| 2 | dao.criteria | ReminderRunCriteria に `findLatest`、ReminderLogCriteria に `countBySearch`・`listBySearch`、ReminderLogItemCriteria に `listByLogIds` を足す（相手に伝える。CLAUDE.md 9章） | dao.criteria | criteria.md に足した |
| 3 | common | 新しい Enum `ReminderResultFilter` を足すだけ（相手に伝える） | common.constant | E-04 の実装の MR に入れる |
| 4 | Flyway | 変更なし（テーブルは V1 にある） | ― | ― |
| 5 | dao.mapper.custom | `ReminderLogCustomMapper` を新しく作る（相手に伝える） | dao | E-04 の実装の MR に入れる |

## 4. 設計書にない判断

なし（API ごとの判断は、API詳細の12章）

## 変更履歴

| 版 | 日付 | 内容 |
|---|---|---|
| v1.0 | 2027-01-01 | 初版（ZPOP-233。E-03 の分） |
| v1.1 | 2027-01-01 | ZPOP-237：E-04 の分（API一覧のリンク・クラス・SQL・Enum）を足した |
| v1.2 | 2027-01-01 | ZPOP-365：S-12 の分（画面一覧のリンク・Client のファイル）を足した |
