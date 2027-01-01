# 詳細設計：Slack催促の定期実行（batch.reminder）

| 項目 | 内容 |
|---|---|
| 版 | v1.1 2027-01-01 |
| Jira | ZPOP-127（詳細設計 ZPOP-417） |
| 状態 | 作成中 |
| もとにした設計書 | 機能一覧.md v1.5 の4章（F-10）・7章、基本設計書.md v1.20 の6章・7章、API設計.md v1.12 の3.10・6章・7章、画面設計.md v1.20 の9章（⑤）・15章、画面一覧.md v1.5 の2章（S-05）、データ設計.md v1.2 の5.10〜5.13、インターフェース仕様書.md v1.7 の3章、メッセージ一覧.md v2.7（M-093・M-094） |

API はない。サーバーの中で、決まった時刻に自動で動く処理（定期実行）の設計。催促の結果を見る API（E-03・E-04）と画面（S-12）は、別のタスクで作る。

## 1. 概要

写したもと：機能一覧.md v1.5 の4章（F-10）

毎月25日 9:00に、管理中・貸出中で今月確認済みでない備品の借用者にDMを送る。25日が土日祝日のときは前の平日に送る。ルールは7章

### 1.1 API一覧

なし

### 1.2 画面一覧

なし（DM のリンク先は S-05 自分の備品（/my-equipment）。画面一覧.md v1.5 の2章）

### 1.3 業務のルール

写したもと：機能一覧.md v1.5 の7章

| No. | ルール | 写したもと |
|---|---|---|
| R-1 | 送る日時：毎月25日 9:00。25日が土日祝日のときは、前の平日に送る（例：25日が土曜なら24日（金）、日曜なら23日（金）。その日も祝日なら、さらに前の平日）。 | 7章の1 |
| R-2 | 対象：管理状態が「管理中」で「貸出中」の備品のうち、今月確認済みでないもの（最終確認日が未記入、または先月以前）。 | 7章の3 |
| R-3 | 宛先：その備品の借用者。1人に1通にまとめ、未確認の備品を並べて書く。 | 7章の4 |
| R-4 | 宛先の探し方：ユーザに登録したメールアドレスから、Slackのユーザーを探して送る。会社のメールアドレスと、Slackに登録しているメールアドレスが同じ前提。 | 7章の5 |
| R-5 | 結果は、成功・失敗ともに催促履歴（F-11）に残す。 | 7章の6 |
| R-6 | 送るのは月に1回だけ（26日以降に繰り返しは送らない）。ただし、催促日にシステムが止まっていて送れなかったときは、動き出したあとの平日9:00に送る（同じ月の中だけ。要件定義書12章の案。仕組みは基本設計書7章）。また、宛先がいたのに1人にも送れなかったときは、次の平日9:00に送り直す（1人でも送れるまで。同じ月の中だけ）。 | 7章の7 |
| R-7 | 総務が確認する備品（保管中・不明）は、催促の対象にしない。総務は備品一覧（F-05）の絞り込みで確認する。 | 7章の8 |
| R-8 | 25日を待たずにテストできるよう、送る日時は設定ファイルで変えられるようにする。 | 7章の9 |

祝日の判定（7章の2）と催促日の計算は、common.calendar にある（common.md 3.18）。

### 1.4 定期実行

写したもと：基本設計書.md v1.20 の7章、API設計.md v1.12 の3.10

| 名前 | 動く時刻 | 設定 | クラス |
|---|---|---|---|
| Slack催促 | 毎朝9:00（日本時間） | `app.reminder-cron`（`0 0 9 * * *`） | batch.reminder.ReminderJob |

毎朝動き、次の3つをすべて満たすときだけ送る。

1. 今日が平日（土日祝日でない）。
2. 今日がその月の催促日か、それより後（同じ月の中）。
3. その月の催促をまだ送っていない（reminder_runs の対象の月で確かめる）。宛先がいたのに1人にも送れなかったときは、次の平日からは、まだ送っていないと扱う（送り直す）。

### 1.5 処理の流れ

```mermaid
flowchart TD
    A[ReminderJob#run] --> B{催促を送ってよい日か<br>ReminderCalendar#isReminderDue}
    B -- いいえ --> Z[何もしないで終わる]
    B -- はい --> C{今月の reminder_runs がある}
    C -- ある --> R{送り直す対象か<br>成功0人・失敗1人以上<br>今日より前に始めた}
    R -- いいえ --> Z
    R -- はい --> D
    C -- ない --> D[対象と宛先を読む<br>ReminderTargetCollector#collect]
    D --> Y{宛先がいる}
    Y -- いない --> Y0[0人の実行だけを記録する<br>ReminderRecorder#start]
    Y0 --> Z
    Y -- いる --> E[実行・宛先・備品を記録する<br>ReminderRecorder#start<br>宛先はすべて「失敗」で入れる]
    E -- ほかのサーバーが先に始めた --> Z
    E --> F[1人ずつ DM を送る<br>次の人まで1.5秒あける]
    F --> G[その人の記録に結果を書く<br>ReminderRecorder#recordResult]
    G --> H{次の人がいる}
    H -- いる --> F
    H -- いない --> I[終えた日時を書く<br>ReminderRecorder#finish]
```

1. 今日の日付を時計（Clock）から取り、`ReminderCalendar#isReminderDue(今日)` が false なら終わる（R-1・R-6）。
2. 対象の月（`yyyy-MM`。例：2026-11）の reminder_runs を読む（R-6）。あるときは、次の3つをすべて満たすとき（**送り直し**）だけ続け、そうでなければ終わる。
    - success_count が0（1人も送れていない）。
    - failure_count が1以上（宛先がいた）。
    - started_at の日付が、今日より前（同じ日に2回送らないため。2台のサーバーが同じ時刻に動いても、片方だけが送る）。
3. 対象の備品と宛先を読む（1.6）。
4. **1つのトランザクションで記録を作る**（`ReminderRecorder#start`）。最初に、対象の備品の行を全部、備品の内部IDの順に押さえる（1.9）。
    - reminder_runs：target_month、started_at＝今、finished_at＝空、success_count＝0、failure_count＝宛先の人数。**送り直しのときは、新しく足さず、今月の行を同じ値に書き換える**（`ReminderRunCriteria#updateForRetry`。2 の3つの条件を付けて書き換える。0件なら、ほかのサーバーが先に始めているので、`start` は空を返し、`ReminderJob` は何も送らずに終わる）。前の回の reminder_logs・reminder_log_items は、そのまま残す。
    - reminder_logs（宛先ごと）：run_id、user_id、sent_at＝今、result＝FAILURE、failure_reason＝「Slackへの送信に失敗しました」。
    - reminder_log_items（宛先の備品ごと）：log_id、equipment_id。
    - 対象の月の UNIQUE に当たったときは、ほかのサーバーが先に始めている。`start` は `DuplicateKeyException` をそのまま投げ（全部が元に戻る）、`ReminderJob` が受けて、何も送らずに終わる。
    - 宛先が0人のときは、success_count・failure_count を0、finished_at＝今で reminder_runs だけを作り（送り直しのときは書き換え）、終わる。その月は、あとから未確認の人が出ても送らない。
5. 宛先を1人ずつ送る（`SlackSender#sendDirectMessage`。common.md 3.13）。**トランザクションの外で呼ぶ**（CLAUDE.md 5章）。
6. 送った結果を、その人の記録に書く（`ReminderRecorder#recordResult`。1人ごとに1つのトランザクション）。reminder_logs の行を読み、sent_at＝今、result と failure_reason を下の表のとおりにする。成功のときは、同じトランザクションで reminder_runs の行を読んで success_count・failure_count を直す。件数はメモリに持たず、毎回データベースから読む（書けなかった人がいても、件数と宛先の結果がずれないように）。
    - 結果を書けなかった（例外が出た）ときは、ERROR をログに残す。**この回で成功を1件も記録できていなければ、そこで送るのをやめる**（残りの人は「失敗」のまま、finished_at は空。成功の記録がないので、次の平日に送り直す）。成功を1件でも記録できていれば、次の人へ進む（その月は送り直さないので、二重には届かない）。

| 送った結果（SlackSendResult） | result | failure_reason | 件数 |
|---|---|---|---|
| SENT | SUCCESS | 空 | success_count ＋1、failure_count −1 |
| USER_NOT_FOUND | FAILURE | Slackのユーザーが見つかりません（メールアドレスがSlackと違う可能性があります） | 変えない |
| FAILED | FAILURE | Slackへの送信に失敗しました | 変えない |

失敗の理由の文は、画面設計.md v1.20 の15章の例の2つ（メッセージ一覧 M-093・M-094）をそのまま使う。

7. 次の人がいれば、`app.reminder-job.send-interval`（1.5秒）待ってから送る。最後の人のあとは待たない。待っている間の割り込み（サーバーを止めるときなど）は、割り込みの印を戻して、そこでやめる（残りの人は「失敗」のまま。finished_at は空のまま）。
8. 全員に送り終えたら、reminder_runs の行を読んで finished_at を書き（`ReminderRecorder#finish`）、件数を INFO でログに残す。

**途中でサーバーが止まったとき**は、送っていない人が「失敗」のまま催促履歴に残る。成功が1件でも記録されていれば、その月は送り直さない（二重に送らないため）。総務が催促履歴を見て、直接知らせる（画面設計 15章）。DM を送ったあと、結果を書く前に止まった人は、届いていても「失敗」と残る。

**1人にも送れなかったとき**（ボットトークンの設定の誤り、Slack の障害、最初の結果を書く前に止まった、など）は、次の平日の9:00に送り直し、1人でも送れるまで毎平日繰り返す（同じ月の中だけ）。対象と宛先は、送り直す日に読み直す。前の回の記録は催促履歴に残る。

送り直すかは、**記録**で決める。DM が届いたのに成功を1件も記録できなかったとき（送った直後に止まった、結果を書けなかった）は、その人に、次の平日にもう一度届く（送るのをやめるので、多くても1日に1人）。

### 1.6 対象と宛先の読み方

JOIN・サブクエリを使わず、次の順に読み、Java で突き合わせる（`ReminderTargetCollector#collect`）。

| 順 | 読むもの | 使うメソッド | 条件 |
|---|---|---|---|
| 1 | 貸出中の貸出履歴の全部 | `LoanCriteria#listLent` | 返却日が空で、取り消されていない |
| 2 | 1 の備品 | `EquipmentCriteria#listManagedByIds` | 管理中で、削除されていない（R-2・R-7） |
| 3 | （Java で絞る） | `MonthlyConfirmationRule#isConfirmedThisMonth` | 今月確認済みでないものだけ残す（R-2） |
| 4 | 3 の備品の借用者 | `UserCriteria#listByIdsIncludingDeleted` | 削除されているユーザは宛先から外し、WARN をログに残す |
| 5 | 3 の備品の種別 | `CategoryCriteria#listByIdsIncludingDeleted` | 名前を使う |

- 備品が0件になったところで、後ろは読まない。
- 宛先は、ユーザの内部IDの順。1人の備品は、管理番号の順（R-3）。
- 対象は、この読み込みの時点で決める。送っている間に確認されても、DM は届き、記録にも残る。

### 1.7 DMの文面（⑤）

写したもと：画面設計.md v1.19 の9章（⑤）

| 見出し | 本文に書くこと |
|---|---|
| 【備品管理】今月の備品の確認をお願いします | 今月まだ確認していない備品の件数と一覧（管理番号・種別・メーカー・モデル）。「自分の備品」画面（S-05）へのリンク。手元に見当たらない場合は総務に連絡すること |

本文（画面設計は「書くこと」だけを決めているので、こちらで作った。4章の No.1）：

```
今月まだ確認していない備品が 2件 あります。
手元にあることを確かめて、「自分の備品」で「確認した」を押してください。

・A001 PC Dell Latitude 5440
・B002 モニター EIZO EV2430

自分の備品：
<リンク>

手元に見当たらない場合は、総務に連絡してください。
```

- 「2件」は、その人の対象の備品の数。
- 一覧の1行は「・」＋管理番号・種別の名前・メーカー・モデルを、半角の空白でつなぐ。メーカー・モデルが未記入なら、その項目は書かない。
- 管理番号・種別の名前・メーカー・モデルの中の `&`・`<`・`>` は、`&amp;`・`&lt;`・`&gt;` に置き換える（Slack が、リンクや呼びかけの書き方と読まないようにするため。画面の見た目は同じ）。
- リンクは、`app.base-url`（終わりの「/」は除く）＋ `/my-equipment`。
- Slack に送る形（見出しを太字にする、リンクのプレビューを出さない）は、common.slack が行う（common.md 3.13）。

### 1.8 ログ

API設計.md v1.12 の7章（催促の結果・DMを送れなかったことを残す。残さないものの決まり）をもとに、この設計で決めた。

| 重要度 | いつ | 内容 |
|---|---|---|
| INFO | 送り終えた（0人を含む） | 対象の月、宛先の人数、成功の人数、失敗の人数 |
| INFO | 送り直しを始める | 対象の月、宛先の人数 |
| WARN | DM を送れなかった | SlackApiSender が残す（common.md 3.13）。定期実行では重ねて残さない |
| WARN | 削除されているユーザを宛先から外した | ユーザの内部ID |
| WARN | 割り込みで、途中でやめた | 対象の月 |
| ERROR | 1人の結果を書けなかった | 対象の月、ユーザの内部ID、例外。成功の記録がなければそこでやめ、あれば次の人へ進む |
| ERROR | 対象を読めない・記録を作れない | 例外（そのまま投げ、Spring がログに残す）。何も記録されていないので、次の平日の9:00にもう一度試みる |

メールアドレス・本文は、定期実行のログに出さない。

### 1.9 トランザクションと排他

| 処理 | 1つのトランザクションでする書き込み | 押さえる行（押さえる順） |
|---|---|---|
| `start`（宛先あり） | reminder_runs 1件（送り直しは書き換え）、reminder_logs（人数分）、reminder_log_items（備品の数） | ① 対象の備品の行を `EquipmentCriteria#listByIdsForUpdate` で、内部IDの順に FOR UPDATE（このトランザクションの最初の読み） → ② reminder_runs の INSERT、または主キー指定の UPDATE → ③ 宛先と備品の INSERT（外部キーで、users・equipment の行に共有ロックがかかる） |
| `start`（宛先0人） | reminder_runs 1件（送り直しは書き換え） | reminder_runs の行だけ |
| `recordResult` | reminder_logs 1件、reminder_runs 1件 | 自分が作った行だけ |
| `finish` | reminder_runs 1件 | 自分が作った行だけ |

デッドロックにならない理由（common.md 3.23）：

- 備品を先に全部押さえてから INSERT するので、順番は「備品 → ユーザ」になる。備品をまとめて押さえる B-04・E-02 と、同じ順（内部IDの小さい順）になる。
- 備品を1件ずつ押さえる処理（B-02・B-03・C-04〜C-06）は、押さえた備品のほかに、別の備品を待たない。
- ユーザの行を押さえる処理（A-01・A-04・A-06・G-06 など）は、そのあと備品を待たない（common.md 3.23 の11）。
- 備品の行を押さえているのは、記録を作る間だけ。Slack はトランザクションの外で呼ぶ。
- 送り直しの UPDATE は、主キーを指定する（範囲を読んでロックをかけない。common.md 3.23 の12）。2台のサーバーが同時に送り直すと、あとの方は前の確定を待ち、条件に合わず0件になる。

単体テストでは、`start` と B-04 を同時に動かす LockTest で、両方の順を確かめる（common.md 3.23 の9）。

## 2. クラス・ファイル構成

パッケージの頭の `jp.co.highjunk.equipment` は省いて書く。

### 2.1 Server

| パッケージ | クラス・ファイル | 役割 |
|---|---|---|
| batch.reminder | `ReminderJob`（`@Component`） | `@Scheduled(cron = "${app.reminder-cron}", zone = "${app.time-zone}")` の `run()`。1.5 の流れと、送る間隔の待ち |
| 〃 | `ReminderTargetCollector`（`@Component`） | 1.6 の読み方で、宛先のまとまりを作る |
| 〃 | `ReminderTarget` | 宛先1人分の値：userId、email、items（`ReminderItem` の並び） |
| 〃 | `ReminderItem` | 備品1件の値：equipmentId、managementNo、categoryName、maker、model |
| 〃 | `ReminderMessageFactory`（`@Component`） | 1.7 の見出しと本文から `SlackDirectMessage` を作る |
| 〃 | `ReminderRecorder`（`@Component`） | `findByMonth(対象の月)`、`start`・`recordResult`・`finish`（この3つに `@Transactional`）。送り直しかどうかで、`start` は reminder_runs を足すか書き換える |
| 〃 | `ReminderRunRecord` | `start` が返す値：作った reminder_runs の id と、宛先の userId ごとの reminder_logs の id |
| 〃 | `ReminderSchedulingConfig` | `@Configuration`・`@EnableScheduling`。`@ConditionalOnProperty(name = "app.reminder-job.enabled", matchIfMissing = true)` |
| common.constant | `ReminderResult`（Enum） | SUCCESS、FAILURE |
| dao.criteria | `ReminderRunCriteria`（新） | `findByTargetMonth`、`findById`、`insert`、`update`、`updateForRetry` |
| 〃 | `ReminderLogCriteria`（新） | `findById`、`insert`、`update` |
| 〃 | `ReminderLogItemCriteria`（新） | `insert` |
| （resources） | application.yml | `app.reminder-job.send-interval: 1500ms` を足す |
| 〃 | application-test.yml | `app.reminder-job.enabled: false`、`app.reminder-job.send-interval: 0ms` を足す |
| （テスト）batch.reminder | `ReminderJobTest`、`ReminderRecorderLockTest` | 定期実行の流れのテスト／記録を作る処理と B-04 を同時に動かすテスト |

- `send-interval` は、`ReminderJob` が `@Value` で読む（この処理だけが使うので、common.config の AppProperties は変えない）。
- 自動テストでは、時刻が来ても勝手に動かないように `app.reminder-job.enabled` を false にし、テストから `ReminderJob#run` を呼ぶ。画面のシナリオのテストで動かすときは、true に上書きして、`app.reminder-cron` の時刻を変える。
- `ReminderJob` は `@Transactional` を付けない。トランザクションは `ReminderRecorder` だけ（Slack の呼び出しを含めないため）。
- 使う dao の Mapper：ReminderRunMapper、ReminderLogMapper、ReminderLogItemMapper（Criteria クラスの中で使う。メソッドは criteria.md 4.8）。

### 2.2 Client

なし

### 2.3 足す Enum（common.constant）

| Enum | 値 | 意味（設計書の言葉） | 使う所 |
|---|---|---|---|
| ReminderResult | SUCCESS、FAILURE | 成功、失敗（データ設計 5.11） | ReminderRecorder（E-04 でも使える） |

### 2.4 使う共通部品

| 部品 | 使い方 |
|---|---|
| common.calendar.ReminderCalendar | `isReminderDue`（催促を送ってよい日か） |
| common.calendar.MonthlyConfirmationRule | `isConfirmedThisMonth`（今月確認済みか） |
| common.slack.SlackSender・SlackDirectMessage・SlackSendResult | DM を送る。テストでは偽物 |
| common.config（Clock、AppProperties） | 今の日時、`base-url` |

## 3. ほかのまとまりへの影響

| No. | 種類 | 内容 | 相手（まとまり・部品） | 対応 |
|---|---|---|---|---|
| 1 | 同じルール | 「今月確認済み」は common の部品を使う。書き写さない | common.calendar | 変更なし |
| 2 | 同じテーブル | reminder_runs・reminder_logs・reminder_log_items を書くのは、この処理だけ。E-03・E-04 が読む。finished_at が空の実行は「送っている途中か、途中で止まった」。送り直すと、同じ run に宛先の記録が回数分だけ増え、reminder_runs の件数と started_at は最後の回のもの | api.equipment.reminder | E-03・E-04 の詳細設計で、この章と 1.5 を見る |
| 3 | dao.criteria | Criteria クラスを3つ足す（相手に伝える。CLAUDE.md 9章） | dao.criteria | criteria.md に足した |
| 4 | common | 部品は変えない。Enum を1つ足す（相手に伝える） | common.constant | ― |
| 5 | Flyway | 変更なし（テーブルは V1 にある） | ― | ― |
| 6 | 同じルール | 対象の備品の条件（管理中・貸出中・今月未確認）は、B-01（`MyLoanListAssembler`）と同じ。DM の件数と S-05 の未確認の件数をそろえるため、どちらかを直すときは、もう一方も直す | common.equipment | 変更なし |
| 7 | 設定 | `app.reminder-job.*` は AppProperties で読まないので、common.md 7章（AppProperties の表）には足さない。設定は 2.1 と API設計 6章に書く | common.md | ― |
| 8 | ロックの順番 | common.md 3.23 の表の equipment の「該当する処理」に、催促（ZPOP-127）を足す必要がある | common.md | 共有ファイルなので、2人で相談して小さな MR にする（実装の前） |

## 4. 設計書にない判断

| No. | 判断 | 理由 | 外から見えるか | 人の確認 |
|---|---|---|---|---|
| 1 | DM の本文の言葉（1.7） | 画面設計 9章は「本文に書くこと」だけを決めている | はい（Slack に出る文） | 済（2027-01-01） |
| 2 | 送る前に全員分を「失敗」で記録し、送れた人から「成功」にする。途中で止まっても、1人でも送れていれば、その月は送り直さない | 催促は月に1回（機能一覧 7章の7）。二重に送らず、送れていない人が催促履歴に残り、総務が直接知らせられる | はい | 済（2027-01-01） |
| 3 | 宛先が0人の月も、reminder_runs を0人で記録し、その月は送らない。送り直しの日に0人だったときも同じ（前の回の「失敗」の宛先の記録は残る） | 催促日に動いたことが催促履歴で分かる。催促日より後に DM が届くことがない | はい | 済（2027-01-01） |
| 4 | DM は1人ごとに1.5秒あける。間隔は `app.reminder-job.send-interval` | Slack の「宛先を探す」呼び出し（users.lookupByEmail）の上限は、1分におよそ50回（Slack の公開資料。2027-01-01 に確認）。1,000人なら約25分 | はい | 済（2027-01-01。API設計 6章に足した） |
| 5 | 失敗の理由は、画面設計 15章の例の2つの文だけ。まだ送っていない人（途中で止まった人）も「Slackへの送信に失敗しました」 | 新しい文を作らない。メッセージ一覧 6.4 の No.3「催促の詳細設計で決める」を、この2つに決める | はい（S-12 に出る） | 済（2027-01-01） |
| 6 | 送った日時は、送るまでは催促を始めた日時、送ったあとは実際に送った日時 | sent_at は必須の列（データ設計 5.11） | はい（S-12 に出る） | 済（2027-01-01） |
| 7 | 宛先がいたのに1人にも送れなかったときは、次の平日の9:00に送り直し、1人でも送れるまで繰り返す（同じ月の中だけ。宛先が1人だけのときも同じ）。reminder_runs の行は書き換え、宛先の記録は回ごとに足す | 設定の誤りなどを直せば、その月のうちに届くようにする。テーブルを変えない | はい | 済（2027-01-01。機能一覧 7章などに足した） |
| 8 | 一覧は管理番号の順。メーカー・モデルが未記入なら書かない。送っている間に確認された備品も、そのまま届く | 画面設計 9章に決まりがない | はい（Slack に出る文） | 済（2027-01-01） |
| 9 | 削除されているユーザには送らず、記録もしない | 借りている備品があるユーザは削除できない（画面設計 S-14）ので、通常は起きない | はい（通常は起きない） | 済（2027-01-01） |
| 10 | DM に入れる値の `&`・`<`・`>` を置き換える | Slack の書き方と読まれないようにする | いいえ | ― |
| 11 | 自動テストでは定期実行を止める（`app.reminder-job.enabled`） | テストの途中で9:00になると、テストのデータベースを書き換えてしまう | いいえ | ― |
| 12 | 結果を書けなかったとき、成功の記録が1件もなければ送るのをやめ、あれば次の人へ進む | 成功の記録がないと次の平日に全員へ送り直すので、同じ DM が全員に何度も届くのを防ぐ | はい | 済（2027-01-01） |

## 変更履歴

| 版 | 日付 | 内容 |
|---|---|---|
| v1.0 | 2027-01-01 | 初版（ZPOP-417） |
| v1.1 | 2027-01-01 | ZPOP-365：画面設計 v1.20 に合わせて、15章を写した所の版を直した（写した文と動きは変わらない） |
