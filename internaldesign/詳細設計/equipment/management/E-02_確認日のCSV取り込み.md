# API詳細設計：E-02 確認日を入れたCSVを取り込む

| 項目 | 内容 |
|---|---|
| 版 | v1.0 2026-12-28 |
| Jira | ZPOP-80（サブタスク：[詳細設計] ZPOP-229） |
| 状態 | 作成中（12章の外から見える判断は、人の確認済み 2026-12-28） |
| まとまり | [management](management.md)（api.equipment.management） |
| もとにした設計書 | API設計.md v1.10 の2.3・2.4・2.6・3.5・4.9・6章・7章、画面設計.md v1.17 の14章、データ設計.md v1.2 の2章・5.3・5.6、機能一覧.md v1.4 の F-09・5章・10章、インターフェース仕様書.md v1.5 の4章、メッセージ一覧.md v2.5 の3章（S-11） |

## 1. API基本情報

写したもと：API設計.md v1.10 の3.5

| 項目 | 内容 |
|---|---|
| ID | E-02 |
| 名前 | 確認日を入れたCSVを取り込む |
| 操作 | POST |
| URL | /api/confirmation-csv |
| 内容 | 確認日を入れたCSVを取り込む |
| 権限項目 | CONFIRM_CSV |
| 使う画面 | S-11 |
| パッケージ | api.equipment.management.importer.confirmation（API_パッケージとクラス名_決定版.md のとおり。`import` は Java の予約語なので `importer`） |
| クラス名の頭（`<頭>`） | EquipmentManagementImporterConfirmation |
| Controller のメソッド | `controller.<頭>Controller#importCsv` |
| Service のメソッド | `service.<頭>Service#importCsv`（中身は `service.<頭>ServiceImpl`） |
| Validator のメソッド | `validator.<頭>Validator#validateError`（渡す値は `validator.<頭>ValidatorDto`） |

## 2. リクエスト定義

写したもと：API設計.md v1.10 の2.6、画面設計.md v1.17 の14章、インターフェース仕様書.md v1.5 の4章

### 2.1 パスの値

なし

### 2.2 クエリ（URL の ? の後ろ）

なし

### 2.3 本文（multipart/form-data）

RestInDto：`controller.<頭>RestInDto`（形式のチェック。6章）。Controller は、`@Valid @ModelAttribute` で RestInDto に受ける（`@RequestParam` にすると、`file` がないときに E00045 を出せないため）。

| 項目名 | 型 | 必須 | 制約 | 説明 |
|---|---|---|---|---|
| file | ファイル | ○ | 拡張子が .csv。1MB まで（設定値 `app.csv-max-size`） | 確認日を入れた CSV |

### 2.4 ファイル（CSV を受け取る API だけ）

E-01 が出すファイル（[E-01_テンプレートのダウンロード.md](E-01_テンプレートのダウンロード.md) の3章）に、総務が確認日を書いたもの。

| 決まり | 内容 |
|---|---|
| 文字コード | UTF-8 と Shift_JIS のどちらでも受け付ける。先頭の BOM は読み飛ばす。まず UTF-8 として読み、UTF-8 として正しくなければ、Shift_JIS（Windows の Excel が使う CP932）として読む |
| 区切り・改行 | カンマ区切り。改行は CRLF・LF・CR のどれでもよい |
| 引用符 | `"` で囲んだ値の中の、カンマ・改行は値の一部。`""` は `"` 1つ |
| 1行目 | `管理番号,種別,メーカー,モデル,前回の最終確認日,確認日`（この名前と順。右の空の列は無視する） |
| 使う列 | 1列目（管理番号）と6列目（確認日）だけ。2〜5列目は参考の列で、書き換えられていても見ない。6列目より右の値は見ない |
| 足りない列 | 値が6つより少ない行は、足りない列を空とみなす（12章の No.14） |
| 読み飛ばす行 | すべての値が、前後の空白を取ると空になる行（件数にも数えない） |
| 行番号 | 見出しを1行目として数えた、表の行の番号（Excel の行番号と同じ）。引用符の中の改行は、行を増やさない。読み飛ばす行も数える |

列の値の直し方（チェックの前に行う）

| 列 | 直し方 |
|---|---|
| 管理番号 | 前後の空白（全角も）を取り除く（`TextInputs.strip`。C-03 の入力と同じ）。そのあと、1つ以上の `'` のあとに `=` `+` `-` `@` がある形なら、先頭の `'` を1つ外す（E-01 の3章の「数式の無害化」を元に戻す） |
| 確認日 | 前後の空白を取り除く |

分けるのは、共通部品 `common.csv.CsvReader`（**新しく作る**。`List<List<String>> read(byte[] content)`）にまかせる。

- 文字コードの判定と BOM の読み飛ばしは、`CsvReader` が行う。行は、空の行も含めて、すべて返す（行番号がずれないように）。値の直しと、空の行を読み飛ばすのは、ServiceImpl が行う。
- 読めないときは、`common.csv.CsvFormatException`（新しく作る）を投げる：UTF-8 としても CP932 としても正しくない／閉じていない `"` がある／閉じる `"` の後ろに、カンマ・改行・ファイルの終わり以外の文字がある。ServiceImpl が受けて、E00048 にする。
- `"` で始まらない値の途中の `"`（例：`24"`）は、ただの文字として読む。

### 2.5 Service に渡す値（ServiceInDto）

ServiceInDto：`service.<頭>ServiceInDto`（`BaseServiceInDto` を継ぐ）

| 項目名 | 型 | もと | 付けるチェック用アノテーション |
|---|---|---|---|
| content | バイトの列 | RestInDto の file の中身 | なし |
| loginUserId | 数 | ログインしている人 | なし |

DB との整合性は、行ごとに読んだ値が要るので、アノテーションではなく Validator で確かめる（5章）。

## 3. レスポンス定義

写したもと：API設計.md v1.10 の2.4・4.9

### 3.1 成功

| status | message |
|---|---|
| 200 | 処理が正常に完了しました。 |

RestOutDto：`model.<頭>RestOutDto`

| 項目名 | 型 | null になるか | もと | 説明 |
|---|---|---|---|---|
| updatedCount | 数 | ならない | 計算 | 最終確認日を更新した件数 |
| blankCount | 数 | ならない | 計算 | 確認日が空だった件数 |
| olderCount | 数 | ならない | 計算 | 今の最終確認日より古い日付だったため、更新しなかった件数 |

```json
{
  "status": 200,
  "message": "処理が正常に完了しました。",
  "data": { "updatedCount": 30, "blankCount": 5, "olderCount": 2 },
  "errors": null
}
```

### 3.2 失敗

9章のとおり。行のエラーの例（写したもと：API設計.md v1.10 の4.9）

```json
{
  "status": 400,
  "message": "エラーがあったため、更新していません。直してからもう一度アップロードしてください。",
  "data": null,
  "errors": [
    { "field": null, "row": 12, "managementNo": "D003", "message": "不明の備品です。見つかった場合は、備品の編集で管理状態を管理中に戻してください" }
  ]
}
```

## 4. 処理フロー

1. Spring Security が、CSRF の合言葉（`X-XSRF-TOKEN`）と、ログインしているか（していなければ 401）を確かめる。
2. Controller が `file` を受け取り、`@Valid` で RestInDto の形式のチェック（選んでいるか・拡張子・大きさ。6章）をする。
3. `@PreAuthorize` で権限項目 CONFIRM_CSV を確かめる（10章）。
4. Controller が `<頭>ServiceInDto` を作り、`<頭>Service#importCsv` を呼ぶ。ここから8章の `@Transactional` の範囲。
5. ServiceImpl が、`CsvReader` でファイルを行と値に分け、1行目を確かめる（右の空の値を除いた6つが、順も同じ）。読めない・1行目が違うときは、`file` の欄のエラー（9章の No.2）。
6. ServiceImpl が、全部の値が空の行を除き、2.4 のとおりに値を直す。確認日が空の行は、件数を数えて、ここで外す（このあとのチェックをしない。12章の No.1）。
7. 残った行の管理番号で、備品をまとめて読む（`EquipmentCriteria#listByManagementNos`）。
8. 7 で見つかった備品を、ID の小さい順に、まとめて押さえて読み直す（`EquipmentCriteria#listByIdsForUpdate`）。このあとの判断は、押さえて読んだ値を使う。
9. ServiceImpl が、行と備品を `<頭>ValidatorDto` に入れて `<頭>Validator#validateError` を呼ぶ。1件でも誤りがあれば `CsvErrorException`（何も更新しない）。
10. ServiceImpl が、確認日が今の最終確認日より古い行を数えて外し（最終確認日がまだない備品は、「古い」にならない）、残りを確認日ごとにまとめて、`EquipmentCriteria#markConfirmedByIds` で更新する。
11. Controller が、件数を `ApiResponse.ok(…)` で包んで返す。

```mermaid
sequenceDiagram
    participant 画面
    participant Controller as …ImporterConfirmationController
    participant ServiceImpl as …ImporterConfirmationServiceImpl
    participant Reader as CsvReader
    participant Criteria as EquipmentCriteria
    participant Validator as …ImporterConfirmationValidator
    画面->>Controller: POST /api/confirmation-csv（file）
    Note over Controller: 形式のチェック（RestInDto）と権限項目
    Controller->>ServiceImpl: importCsv(ServiceInDto)
    ServiceImpl->>Reader: ファイルを行と値に分ける
    Note over ServiceImpl: 1行目を確かめ、値を直し、確認日が空の行を外す
    ServiceImpl->>Criteria: 管理番号で備品を読む
    ServiceImpl->>Criteria: ID の順に押さえて読み直す（FOR UPDATE）
    ServiceImpl->>Validator: validateError（行ごとのチェック）
    ServiceImpl->>Criteria: 確認日ごとにまとめて更新する
    ServiceImpl-->>Controller: 件数
    Controller-->>画面: 200
```

## 5. 条件分岐・業務ルール

| No. | 条件・ルール | 写したもと | 守る場所 | 守れないとき | 同じルールを書いているほかの機能 |
|---|---|---|---|---|---|
| 1 | 確認日が空の行は、更新しない（エラーにもしない）。ほかのチェックもしない | 画面設計 14章、機能一覧 F-09、12章の No.1 | ServiceImpl | ―（blankCount に数える） | ― |
| 2 | 1行でもエラーがあれば、何も更新しない | 画面設計 14章、機能一覧 F-09 | Validator が投げ、`@Transactional` で元に戻る | 9章の No.3 | I-01〜I-03 |
| 3 | 確認日が今の最終確認日より古い行は、更新しない（エラーにもしない）。同じ日は更新する | 画面設計 14章、機能一覧 F-09（「古い」に、同じ日は入らない） | ServiceImpl | ―（olderCount に数える） | ― |
| 4 | 最終確認日を、確認日にする。version を1増やし、更新した日時と人を入れる | データ設計 2章、management.md の R-9・R-10 | `EquipmentCriteria#markConfirmedByIds` | ― | B-04・C-06・貸出と返却 |
| 5 | 貸出中の備品も受け付ける | 画面設計 14章の「行ごとのチェック」に、貸出中のエラーがない（E-01 の8章と同じ） | ― | ― | ― |
| 6 | 削除した備品の管理番号は、「備品がない」と同じに扱う | データ設計 2章（論理削除） | `EquipmentCriteria`（`deleted_at IS NULL`） | 9章の No.3 | C-01 ほか |
| 7 | 管理番号は、大文字・小文字を区別して、同じ文字のものを探す | データ設計 2章（照合順序）、C-03 の6章 | DB の照合順序、Validator | 9章の No.3 | C-03・C-04 |

## 6. バリデーション仕様

写したもと：画面設計.md v1.17 の14章、メッセージ一覧.md v2.5（文は一字も変えない）

### 6.1 ファイルのチェック（`file` の欄の誤り）

上から順に確かめ、最初の1つだけを返す。

| 順 | 決まり | コード | メッセージ | 確かめる場所 |
|---|---|---|---|---|
| 1 | ファイルを選んでいる（`file` があり、ファイル名が空でない） | E00045 | ファイルを選んでください | RestInDto の `@CsvFile`（common.validation。新しく作る） |
| 2 | 拡張子が .csv（大文字でもよい。12章の No.15） | E00046 | CSVファイルを選んでください | 同上 |
| 3 | 大きさが `app.csv-max-size`（1MB）以下 | E00047 | ファイルが大きすぎます（1MBまで） | 同上。上限（下の表）を超えたものは GlobalExceptionHandler |
| 4 | CSV として読めて、1行目がテンプレートと同じ列名 | E00048 | テンプレートの形と違います。テンプレートをダウンロードして使ってください | ServiceImpl（FieldErrorException） |

No.4 の「読めない」は、`CsvReader` が `CsvFormatException` を投げたとき（2.4）。中身が空（0バイト）のファイルは、1行目がないので、「1行目が違う」になる。

**文の出し方**：`@CsvFile` の中身（`CsvFileCheck`）は、`ErrorMessages` でコードを文にしてから、エラーの文にする。`GlobalExceptionHandler` の形式のチェックの経路（`MethodArgumentNotValidException`）は、コードを文に直さないため（アノテーションの `message` にコードを書くだけでは、画面にコードが出る）。大きさの上限を超えた例外を受ける所も、`ErrorMessages` で E00047 を文にする。

大きさの上限の持ち方

| 設定 | 値 | 役割 |
|---|---|---|
| `app.csv-max-size`（すでにある） | 1MB | 画面設計の上限。超えたら E00047 |
| `spring.servlet.multipart.max-file-size`・`max-request-size`（足す） | 10MB・11MB | Spring が受け付ける上限。既定は 1MB で、超えると `@CsvFile` まで届かないため、大きくする。これも超えたら `MaxUploadSizeExceededException` を GlobalExceptionHandler で受けて、E00047 の 400 にする |

10MB を超えるファイルは、サーバーが受け取りきる前に接続を切り、画面には「つながらない」と出る可能性がある（**推測**。実装の工程で、実機で確かめる）。

### 6.2 行ごとのチェック（CSV の行のエラー）

確認日が空でない行を、行番号の順に確かめる。**1行につき、上から見て最初の1件だけ**を返す（12章の No.3）。

| 順 | 場合 | コード | メッセージ |
|---|---|---|---|
| 1 | 管理番号の備品がない（管理番号が空、削除した備品を含む） | E00049 | 管理番号が見つかりません |
| 2 | 廃棄した備品（管理状態が DISPOSED） | E00050 | 廃棄した備品です |
| 3 | 不明の備品（管理状態が MISSING） | E00051 | 不明の備品です。見つかった場合は、備品の編集で管理状態を管理中に戻してください |
| 4 | 同じ管理番号が、確認日のある行に2行以上ある（当てはまる行のすべてに出す） | E00054 | 同じ管理番号が複数の行にあります |
| 5 | 確認日が日付の形でない | E00052 | 確認日の形が正しくありません（例：2026/11/02） |
| 6 | 確認日が未来（今日より後。今日は Clock の日本時間） | E00053 | 確認日に未来の日付は入れられません |

日付として受け付ける形：`yyyy/M/d` か `yyyy-M-d`（年は4桁。月と日は1桁か2桁。区切りは2つとも同じ。数字は半角）。形は正規表現 `^(\d{4})([/-])(\d{1,2})\2(\d{1,2})$` で確かめてから、日付にする（`DateTimeFormatter` の `M`・`d` だけだと、3桁の `005` も通るため）。`2026/2/30` のような暦にない日と、全角の数字は、「形が正しくありません」にする（12章の No.2・16）。年の下限は決めない（12章の No.17）。

## 7. DB操作仕様

写したもと：データ設計.md v1.2 の2章・5.6

| No. | Criteria クラスのメソッド | 中で呼ぶ Mapper のメソッド | 使う所 | 操作 | テーブル | 条件 | 読む・書く列 | 件数 |
|---|---|---|---|---|---|---|---|---|
| 1 | `EquipmentCriteria#listByManagementNos(Collection<String> managementNos)`（**新しく足す**。空なら SQL を出さない） | EquipmentMapper#selectByExample | ServiceImpl | SELECT | equipment | `andManagementNoIn(…).andDeletedAtIsNull()` | 全列（id を使う） | 0件〜行の数 |
| 2 | `EquipmentCriteria#listByIdsForUpdate`（すでにある） | EquipmentCustomMapper#selectByIdsForUpdate | ServiceImpl | SELECT … FOR UPDATE | equipment | `id IN (…) AND deleted_at IS NULL`（ID の小さい順に渡す） | 全列 | 0件〜No.1 の数 |
| 3 | `EquipmentCriteria#markConfirmedByIds`（すでにある） | EquipmentCustomMapper#updateLastConfirmedOnByIds | ServiceImpl | UPDATE | equipment | `id IN (…)`（SQL に `deleted_at IS NULL` も付いている） | last_confirmed_on, version（+1）, updated_at, updated_by | 確認日の種類の数だけ出す |

- 手で書く Mapper は、すでにあるものだけを使う（新しい SQL は書かない）。
- まとめて読む・書く所（N+1 を防ぐ）：No.1・2 は1回ずつ。No.3 は、行ごとではなく、確認日ごとに1回。
- 削除済みを除く条件：No.1・2 の `deleted_at IS NULL`。No.1 のあと、No.2 までに削除されたり、管理番号が変わったりした備品は、No.2 の結果で照らし合わせるので、「管理番号が見つかりません」になる。
- 更新した件数の見方：No.3 の行は、No.2 で押さえているので、件数は渡した ID の数と同じになる。

## 8. トランザクション・排他制御

| 項目 | 内容 |
|---|---|
| @Transactional | `<頭>ServiceImpl#importCsv` に付ける |
| 楽観ロック（version） | 使わない（CSV に version がない）。行を押さえてから、今の値で判断する |
| 同時に操作されたとき | ほかの人が同じ備品を変えていれば、終わるのを待ってから、新しい値で確かめる（例：直前に廃棄されたら「廃棄した備品です」） |
| 押さえる行（common.md 3.23） | equipment の行だけを、ID の小さい順に（3.23 の表の順3。順5）。categories・loans の行は押さえない |
| 最初の読みの決まり（common.md 3.23 の7） | 7章の No.1（普通の SELECT）が、FOR UPDATE より前にある。No.1 は ID を知るためだけに使い、判断と更新は、No.2 で押さえて読んだ値だけで行う。押さえたあとに、普通の読み直しをしないので、古い値を見ることはない |
| 押さえすぎ | 対象の行が多いと、データベースが表を端から読み、対象でない行も押さえるおそれがある（**推測**）。ID の順に押さえるのでデッドロックにはならないが、ほかの備品の処理が、終わるまで待つ。LockTest で確かめる |
| デッドロックにならない理由 | まとめて押さえる B-04 と同じ ID の順。ほかの備品の処理（C-03〜C-06、貸出・返却）は、備品を1件ずつ押さえ、このAPIが持つ行より上の順（種別・貸出履歴）を、このAPIは取りに行かない。`updated_by` の外部キーがかけるユーザの行の共有ロックは、C-06 と同じ |
| Slack を送るタイミング | 送らない |

実装の工程で、`…LockTest` を作り、C-04（廃棄にする）・B-04 と同時に動かして確かめる（common.md 3.23 の9）。

## 9. エラー処理仕様

写したもと：API設計.md v1.10 の2.3・2.4・4.9、画面設計.md v1.17 の14章

| No. | 場面 | 投げる例外 | status | message | errors |
|---|---|---|---|---|---|
| 1 | ファイルのチェック（6.1 の順1〜3） | （Bean Validation）／ MaxUploadSizeExceededException | 400 | 入力内容に誤りがあります。 | `file` の欄の文1件 |
| 2 | ファイルが読めない・1行目が違う | FieldErrorException | 400 | 入力内容に誤りがあります。 | `file` の欄の E00048 |
| 3 | 行にエラーがある | CsvErrorException | 400 | エラーがあったため、更新していません。直してからもう一度アップロードしてください。 | 行ごとに1件（row・managementNo・message。行番号の順） |
| 4 | ログインしていない | （Spring Security） | 401 | ログインしてください。 | null |
| 5 | CONFIRM_CSV がない、CSRF の合言葉がない | （Spring Security） | 403 | この操作を行う権限がありません。 | null |
| 6 | デッドロック | （GlobalExceptionHandler） | 503 | ただいま操作が重なっています。時間をおいて、もう一度お試しください。 | null |
| 7 | サーバーの不具合 | （GlobalExceptionHandler） | 500 | 問題が発生しました。時間をおいて、もう一度お試しください。続く場合は総務に連絡してください。 | null |

見つからない（404）・ぶつかった（409）は起きない。`managementNo` には、2.4 のとおりに直したあとの値を入れる（空なら空の文字）。

## 10. 認証・認可仕様

写したもと：データ設計.md v1.2 の5.3、権限の対応表.md（S-11）

| 項目 | 内容 |
|---|---|
| ログイン | 要る |
| 権限項目 | `@PreAuthorize("hasAuthority('CONFIRM_CSV')")` |
| 対象の確かめ（IDOR） | ID を受け取らない。CONFIRM_CSV を持つ人は、すべての備品の確認日を入れられる |

## 11. 外部API連携仕様

なし

## 12. 設計書にない判断

| No. | 判断 | 理由 | 外から見えるか | 人の確認 |
|---|---|---|---|---|
| 1 | 確認日が空の行は、管理番号のチェック（ない・廃棄・不明・重複）もしない | ダウンロードのあとに廃棄になった行が空のまま残っても、ほかの行を取り込める | はい | 済（2026-12-28） |
| 2 | 確認日の月と日は、1桁でも2桁でも受け付ける（`/`・`-` とも） | Excel が保存すると `2026/1/5` の形になることがある | はい | 済（2026-12-28） |
| 3 | 1行の誤りは、管理番号の誤りを先に、日付の誤りを後にして、最初の1件だけを返す | 一覧が読みやすい | はい | 済（2026-12-28） |
| 4 | 右の空の列と、全部が空の行は無視する | Excel が保存すると付くことがある | はい | 済（2026-12-28） |
| 5 | 行番号は、見出しを1行目とする表の行の番号 | 総務が Excel でそのまま行を探せる | はい | 済（2026-12-28） |
| 6 | 管理番号は、前後の空白を取り除いて探す | 画面の入力（C-03）と同じ | はい | 済（2026-12-28） |
| 7 | UTF-8 でも Shift_JIS でも読めない、閉じていない `"` がある、0バイトのファイルは、「テンプレートの形と違います」（E00048） | 専用の文が画面設計にない | はい | 済（2026-12-28） |
| 8 | 見出しだけのファイル（対象の行がない）は、200 で、件数はすべて 0 | エラーの文が画面設計にない | はい | 済（2026-12-28） |
| 9 | 2〜5列目が書き換えられていても、エラーにしない | 画面設計の「書き換えない」は総務への案内で、エラーの定めがない | はい | 済（2026-12-28） |
| 10 | 文字コードは、UTF-8 として正しければ UTF-8、そうでなければ CP932 として読む | 日本語の Shift_JIS のファイルは、UTF-8 として正しくならないことがほとんど（推測） | いいえ | ― |
| 11 | CSV を読む処理は、共通部品 `common.csv.CsvReader` に置く。ライブラリは足さない | common.md 3.24（読む側は common.csv に足す）。I-01〜I-03 も使う。**common は2人で共有するので、実装の前に、もう1人に相談して、部品だけの小さな MR を先に main に入れる**（CLAUDE.md 9章） | いいえ | まだ |
| 12 | 列の名前（6つ）は、E-01 と E-02 の ServiceImpl がそれぞれ持つ | API のパッケージどうしは使い合わない（CLAUDE.md 5章）。common に移すと、E-01 も直すことになる。2つがずれないことは、E-01 の出したファイルを E-02 に入れるテストで確かめる | いいえ | まだ |
| 13 | ログは、更新できたら、更新した備品の管理番号の一覧と件数（更新・空・古い）を1行残す（INFO）。操作した人は付けない。ファイルの中身は残さない。エラーで更新しなかったときは、ログを足さない | API設計 7章の「データの変更（何を）」と「操作した人は付けない」のとおり。B-04 も管理番号の一覧を残す | いいえ | ― |
| 14 | 列が足りない行は、足りない列を空とみなす（例：管理番号だけの行は、「確認日が空」に数える） | 手で直したファイルで起きても、500 にしない | はい | 済（2026-12-28） |
| 15 | 拡張子は、大文字（`.CSV`）でもよい | Windows では大文字の拡張子もある | はい | 済（2026-12-28） |
| 16 | 暦にない日（`2026/2/30`）と全角の数字は、「確認日の形が正しくありません」 | 画面設計に、ほかの文がない | はい | 済（2026-12-28） |
| 17 | 確認日の年の下限は決めない（`0026/11/02` のような打ち間違いは、最終確認日がまだない備品だと、そのまま入る） | 画面設計に下限の定めと文がない | はい | 済（2026-12-28） |

## 13. 実装のときに足すもの（もう1人と共有するファイル）

| 場所 | 足すもの |
|---|---|
| common.csv | `CsvReader`（バイトの列を、行と値に分ける）、`CsvFormatException`。common.md に章を足す（3.24 の CsvWriter と同じ形） |
| common.validation | `@CsvFile`・`CsvFileCheck`（ファイルを選んだか・拡張子・大きさ） |
| common.error.GlobalExceptionHandler | `MaxUploadSizeExceededException` を 400（`file` の E00047）にする |
| errormessage.properties | E00045〜E00054 |
| common.md 3.23 の表 | 「equipment（備品）」の行に E-02 を足す |
| application.yml | `spring.servlet.multipart.max-file-size`・`max-request-size` |
| dao.criteria.EquipmentCriteria | `listByManagementNos` |

## 変更履歴

| 版 | 日付 | 内容 |
|---|---|---|
| v1.0 | 2026-12-28 | 初版（ZPOP-229） |
