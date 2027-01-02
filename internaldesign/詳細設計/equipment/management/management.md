# 詳細設計：備品の管理（api.equipment.management）

| 項目 | 内容 |
|---|---|
| 版 | v2.27 2027-01-02 |
| Jira | ZPOP-68（C-01）、ZPOP-69（C-02）、ZPOP-70（C-03）、ZPOP-73（C-06）、ZPOP-72（C-05）、ZPOP-109（S-07）、ZPOP-71（C-04）、ZPOP-111（S-09）。C-07（ZPOP-74）、C-08（ZPOP-75）、S-08（ZPOP-110）。D-01（ZPOP-76）、D-02（ZPOP-77）、D-03（ZPOP-78）。S-10（ZPOP-112。ZPOP-357）、E-01（ZPOP-79）、E-02（ZPOP-80。ZPOP-229）、I-02（ZPOP-101。ZPOP-313）、I-03（ZPOP-102。ZPOP-317）。S-11（ZPOP-113。ZPOP-361）、S-20（ZPOP-425。ZPOP-427）、S-21（ZPOP-426。ZPOP-430）。障害 ZPOP-497（ZPOP-498） |
| 状態 | 作成中 |
| もとにした設計書 | 機能一覧.md v1.0 の1章・4章（F-05〜F-07・F-09）（C-02 は v1.3 の13章）、API設計.md v1.2 の2.3〜2.5・3.3・4.8（C-02 は v1.6）、画面設計.md v1.3 の10〜12章（S-07 は v1.11 の10章）、画面一覧.md v1.0 の2章・7章（S-07・S-08 は v1.4）、データ設計.md v1.0 の2章・5.1・5.3・5.5〜5.7・6章（C-05 は、API設計.md v1.7 の2.4.1・3.3、画面設計.md v1.12 の11章、メッセージ一覧.md v2.0 の3章、データ設計.md v1.1）。S-09 は、画面設計.md v1.13 の12章、画面一覧.md v1.5 の2章・7章、画面レイアウト.md v1.3、メッセージ一覧.md v2.1 の3章（S-09）。C-04 は、API設計.md v1.7 の2.7・3.3、画面設計.md v1.12 の12章、メッセージ一覧.md v2.0 の3章（S-09）、データ設計.md v1.1 の5.6・5.7。C-07 は、API設計.md v1.8 の2.3〜2.7・3.3、画面設計.md v1.13 の11章・13章、機能一覧.md v1.4 の5章、データ設計.md v1.1 の5.7、メッセージ一覧.md v2.1 の3章（S-08）・4章。C-08 は、API設計.md v1.8 の2.3〜2.7・3.3、画面設計.md v1.13 の11章・13章、機能一覧.md v1.4 の5章、データ設計.md v1.1 の5.7、メッセージ一覧.md v2.1 の3章（S-08）・4章。S-08 は、画面設計.md v1.13 の1章・11章・13章・22章、画面一覧.md v1.5 の2章・4章・7章、画面レイアウト.md v1.3、メッセージ一覧.md v2.1 の3章（S-08）、機能一覧.md v1.4 の4章・5章・13章、データ設計.md v1.1 の5.7、権限の対応表.md v1.2、API設計.md v1.8 の2.4.1・3.7。D-01 は、API設計.md v1.8 の2.3〜2.5・3.4・7章、画面設計.md v1.15 の13章、機能一覧.md v1.4 の4章（F-20）・5章、データ設計.md v1.1 の2章・5.1・5.7、メッセージ一覧.md v2.3 の4章。D-02 は、API設計.md v1.8 の2.3・2.4・2.7・3.4・7章、画面設計.md v1.15 の13章、機能一覧.md v1.4 の4章（F-20）・5章、データ設計.md v1.1 の2章・5.7、メッセージ一覧.md v2.3 の3章（S-10）・4章。D-03 は、API設計.md v1.8 の2.3・2.4・3.4・7章、画面設計.md v1.15 の13章、機能一覧.md v1.4 の4章（F-20）・5章、データ設計.md v1.1 の2章・5.7、メッセージ一覧.md v2.3 の3章（S-10）・4章。S-10 は、画面設計.md v1.15 の13章・22章、画面一覧.md v1.5 の2章・4章・5章・7章、画面レイアウト.md v1.3 の S-10、権限の対応表.md v1.2。E-01 は、API設計 v1.8、画面設計 v1.16 の14章、インターフェース仕様書 v1.4 の4章。E-02 は、API設計.md v1.10 の3.5・4.9、画面設計.md v1.17 の14章、機能一覧.md v1.4 の F-09、インターフェース仕様書.md v1.5 の4章。S-11 は、画面設計.md v1.17 の1章・14章・22章、画面一覧.md v1.5 の2章・4章・7章、API設計.md v1.10 の2.3・2.4・2.6・3.5・4.9、メッセージ一覧.md v2.5、権限の対応表.md v1.2。I-02 は、画面設計.md v1.21 の12章・21章、機能一覧.md v1.6 の13章、API設計.md v1.13 の4.9、メッセージ一覧.md v2.9、I-03 は、API設計.md v1.14 の3.9・4.9、画面設計.md v1.22 の21章、データ設計.md v1.2 の5.1・5.7、機能一覧.md v1.7 の F-16・5章、メッセージ一覧.md v2.10 の3章。S-20 は、画面設計.md v1.23 の1章・14章・21章・22章、画面一覧.md v1.5 の2章・4章・7章、API設計.md v1.14 の2.3・2.4・2.6・3.9・4.9、メッセージ一覧.md v2.11、権限の対応表.md v1.2、画面レイアウト.md v1.7（案）。S-21 は、画面設計.md v1.24 の1章・14章・21章・22章、画面一覧.md v1.5 の2章・4章・7章、API設計.md v1.14 の2.3・2.4・2.6・3.9・4.9、メッセージ一覧.md v2.12、権限の対応表.md v1.2、画面レイアウト.md v1.8（案）。障害 ZPOP-497 の分は、画面設計.md v1.25 の13章、メッセージ一覧.md v2.13 の3章（S-10） |

## 1. 概要

写したもと：機能一覧.md v1.0 の4章（F-05）

検索・絞り込み。管理状態・貸出状態・借用者・最終確認日を表示し、それぞれで絞り込める。今のExcelの棚卸対象（管理中で今月確認済みでないもの、不明のもの）もすぐに出せるようにする。色分けは今のExcelと同じにする（廃棄＝灰色、不明＝青色、最終確認日が未記入か先月以前＝黄色）

### 1.1 API一覧

写したもと：API設計.md v1.2 の3.3

| ID | 操作 | URL | 内容 | 権限項目 | 画面 | 詳細設計 |
|---|---|---|---|---|---|---|
| C-01 | GET | /api/equipment | 備品を探す（絞り込み・並び替え・ページ分け） | ログイン（全員） | S-07 | [C-01_備品を探す.md](C-01_備品を探す.md) |
| C-02 | GET | /api/equipment/{備品のID} | 備品1件と、その備品の貸出履歴（新しい順に5件）を返す | ログイン（全員） | S-08、S-09（編集） | [C-02_備品1件を返す.md](C-02_備品1件を返す.md) |
| C-03 | POST | /api/equipment | 備品を登録する | EQUIPMENT_CREATE | S-09 | [C-03_備品を登録する.md](C-03_備品を登録する.md) |
| C-04 | PUT | /api/equipment/{備品のID} | 備品を変える | EQUIPMENT_UPDATE | S-09 | [C-04_備品を変える.md](C-04_備品を変える.md) |
| C-05 | DELETE | /api/equipment/{備品のID} | 備品を削除する。管理状態が「廃棄」「不明」のときは、警告を返し、`warningConfirmed=true` で呼び直すと削除する | EQUIPMENT_DELETE | S-08 | [C-05_備品を削除する.md](C-05_備品を削除する.md) |
| C-06 | POST | /api/equipment/{備品のID}/confirmation | 備品を「確認した」にする | CONFIRM_ALL | S-07、S-08 | [C-06_確認した.md](C-06_確認した.md) |
| C-07 | POST | /api/equipment/{備品のID}/loans | 総務が、ほかの人の貸出を登録する | LOAN_MANAGE | S-08 | [C-07_総務の貸出登録.md](C-07_総務の貸出登録.md) |
| C-08 | POST | /api/equipment/{備品のID}/return | 総務が、返却を登録する | LOAN_MANAGE | S-08 | [C-08_総務の返却登録.md](C-08_総務の返却登録.md) |
| D-01 | GET | /api/loans | 貸出履歴を探す（絞り込み・ページ分け。貸出日の新しい順に50件ずつ） | LOAN_HISTORY_VIEW | S-10 | [D-01_貸出履歴を探す.md](D-01_貸出履歴を探す.md) |
| D-02 | PUT | /api/loans/{貸出履歴のID} | 貸出履歴を直す（借用者・貸出日・返却予定日・返却日・メモ。version を送る） | LOAN_MANAGE | S-10 | [D-02_貸出履歴を直す.md](D-02_貸出履歴を直す.md) |
| D-03 | DELETE | /api/loans/{貸出履歴のID} | 貸出履歴を取り消す（論理削除） | LOAN_MANAGE | S-10 | [D-03_貸出履歴を取り消す.md](D-03_貸出履歴を取り消す.md) |
| E-01 | GET | /api/confirmation-csv/template | テンプレートをダウンロードする | CONFIRM_CSV | S-11 | [E-01_テンプレートのダウンロード.md](E-01_テンプレートのダウンロード.md) |
| E-02 | POST | /api/confirmation-csv | 確認日を入れたCSVを取り込む | CONFIRM_CSV | S-11 | [E-02_確認日のCSV取り込み.md](E-02_確認日のCSV取り込み.md) |
| I-02 | POST | /api/imports/equipment | 備品のCSVを取り込む | EQUIPMENT_CREATE | S-20 | [I-02_備品のCSV取り込み.md](I-02_備品のCSV取り込み.md) |
| I-03 | POST | /api/imports/loans | 今貸出中の情報のCSVを取り込む | LOAN_MANAGE | S-21 | [I-03_貸出中のCSV取り込み.md](I-03_貸出中のCSV取り込み.md) |

### 1.2 画面一覧

写したもと：画面一覧.md v1.0 の2章・7章（S-07・S-08 の行は、画面一覧.md v1.4 の2章・7章）

| ID | 名前 | URL | 使う人 | スマートフォン優先 | 詳細設計 |
|---|---|---|---|---|---|
| S-07 | 備品一覧 | /equipment | 社員全員（ログイン中なら全員） | はい（スマートフォン優先。PCでは表、スマートフォンではカード） | [S-07_備品一覧.md](S-07_備品一覧.md) |
| S-08 | 備品詳細 | /equipment/:id（画面一覧 2章の案のとおり） | 社員全員（ログイン中なら全員。ボタンごとに権限項目） | いいえ（PC を前提に、スマートフォンでも崩れない。貸出履歴は、PC では表、スマートフォンでは1件ずつのカード。2026-12-16 に人が決めた） | [S-08_備品詳細.md](S-08_備品詳細.md) |
| S-09 | 備品登録・編集 | /equipment/new（登録）、/equipment/:id/edit（編集）（画面一覧 2章の案のとおり） | 総務（登録は EQUIPMENT_CREATE、編集は EQUIPMENT_UPDATE） | いいえ（PCだけ） | [S-09_備品登録・編集.md](S-09_備品登録・編集.md) |
| S-10 | 貸出履歴 | /loans（画面一覧 2章の案のとおり） | 総務（LOAN_HISTORY_VIEW。「修正」「取り消し」は LOAN_MANAGE） | いいえ（PC を前提に、スマートフォンでも崩れない。広い表は横にスクロール） | [S-10_貸出履歴.md](S-10_貸出履歴.md) |
| S-11 | 最終確認日の一括更新 | /equipment/confirm（画面一覧 2章の案のとおり） | 総務（CONFIRM_CSV） | いいえ（PCだけ） | [S-11_最終確認日の一括更新.md](S-11_最終確認日の一括更新.md) |
| S-20 | 備品の一括登録（移行） | /equipment/import（画面一覧 2章の案のとおり） | 総務（EQUIPMENT_CREATE） | いいえ（PCだけ） | [S-20_備品の一括登録.md](S-20_備品の一括登録.md) |
| S-21 | 今貸出中の情報の一括登録（移行） | /loans/import（画面一覧 2章の案のとおり） | 総務（LOAN_MANAGE） | いいえ（PCだけ） | [S-21_今貸出中の情報の一括登録.md](S-21_今貸出中の情報の一括登録.md) |

### 1.3 業務のルール

写したもと：機能一覧.md v1.0 の1章、画面設計.md v1.3 の10章、データ設計.md v1.0 の2章・5.7

| No. | ルール | 写したもと |
|---|---|---|
| R-1 | 論理削除。deleted_at に値が入っている備品は出さない | データ設計 2章 |
| R-2 | 貸出中＝返却日が空で、取り消されていない貸出履歴がある | データ設計 5.7 |
| R-3 | 今月確認済み＝最終確認日の月が今月（common.calendar.MonthlyConfirmationRule。common.md 3.11） | 機能一覧 1章 |
| R-4 | 画面での検索は、大文字・小文字を区別しない | データ設計 2章 |
| R-5 | 棚卸対象＝管理中で今月確認済みでないもの＋不明のもの | 画面設計 10章 |

| R-6 | 管理番号はほかの備品と重ならない。削除済みの備品の番号は使い直せる | 画面設計 12章 |
| R-7 | 登録するときの管理状態は管理中、最終確認日は登録した日 | 機能一覧 F-06、画面設計 12章 |
| R-8 | 備品を足す・種別を変えるときは、送られた種別の行を、備品の行より先に FOR SHARE で読む（K-04 と同時に動いても、消した種別の備品ができない。デッドロックにもならない。common.md 3.23）。C-04 は、種別が同じでも読む | equipment/category/category.md 3章の No.2 |

| R-9 | 「確認した」は最終確認日をその日の日付にする。確認できるのは管理中の備品だけ | 機能一覧 F-07、画面設計 10章 |
| R-10 | 保存のたびに version を1増やす（最終確認日だけを変えるときも。2026-11-11 に人が決めた） | データ設計 2章 |

| R-11 | 貸出履歴は、取り消されていないものを、貸出日の新しい順（同じ日は貸出履歴のIDの大きい順）に、最新5件まで返す | 画面設計 11章、データ設計 5.7（C-02。2026-12-02） |
| R-12 | 保証切れ＝保証期日が今日（日本時間）より前。保証期日の当日は、まだ保証内 | 画面設計 11章（C-02。2026-12-02） |

| R-13 | 貸出中の備品は削除できない。管理状態が「廃棄」「不明」の備品は、警告を見たうえでだけ削除する（`warningConfirmed=true`）。「管理中」は、そのまま削除する（C-05。2026-12-06） | 画面設計 11章、API設計 2.4.1 |
| R-14 | 削除は論理削除。貸出履歴・催促履歴は残す。削除した備品の管理番号は、ほかの備品で使い直せる（C-05。2026-12-06） | データ設計 2章、機能一覧 4章の共通ルール |
| R-15 | 貸出中の備品は、管理状態を「廃棄」にできない（「不明」にはできる）。廃棄のときは廃棄日が要り（今日以前・購入日以降）、廃棄以外のときは廃棄日を空にする（C-04。2026-12-12） | 画面設計 12章、機能一覧 4章（F-06）、データ設計 5.6 |
| R-16 | 編集（C-04）では、管理番号と最終確認日は変えない。ほかの人が先に保存していたら 409（version。保存のたびに R-10 で1増やす）（2026-12-12） | 画面設計 12章、API設計 2.7 |
| R-17 | 総務が貸出を登録するとき、借りられるのは管理中で貸出中でない備品だけ。貸出日は今日以前で、その備品の前回の返却日以降。返却予定日は貸出日以降（任意）。登録した日を、その備品の最終確認日にする（C-07。2026-12-16）。借用者は、登録が終わるまで削除されないように押さえて確かめる（ZPOP-497） | 画面設計 11章、機能一覧 5章の1・4・6 |
| R-18 | 総務が返却を登録するとき、貸出中の備品だけ。返却日は今日以前で、貸出日以降（同じ日でもよい）。メモは200文字まで。管理状態は問わず（不明の備品でもよい）、変えない。登録した日を、その備品の最終確認日にする。貸出履歴と備品の version を1増やす（C-08。2026-12-16） | 画面設計 11章、機能一覧 5章の2・4・5・6 |

| R-19 | 貸出履歴の一覧（D-01）は、取り消されていない貸出履歴を、貸出日の新しい順（同じ日は貸出履歴のIDの大きい順）に、50件ずつ返す。削除済みの備品の貸出履歴も出す。overdue（返却予定日を過ぎて返却されていない）と、登録した人（SELF＝借用者本人、ADMIN＝総務）は、サーバーが計算して返す（D-01。2026-12-19） | 画面設計 13章、データ設計 5.7 |

| R-20 | 貸出履歴を直す（D-02）：借用者（変えるときは削除されていないユーザ）・貸出日（今日以前）・返却予定日（貸出日以降）・返却日（今日以前・貸出日以降。空にできるのは、その備品のいちばん新しい履歴だけ）・メモ（200文字まで。空にすると消える）を直す。同じ備品のほかの履歴と期間が重なる直しは保存しない（履歴を（貸出日、ID）の順に並べ、となり同士で、前の返却日が空、または次の貸出日より後ろなら、重なる。端の日が同じなら重ならない）。削除済みの備品の履歴は、返却日を空にする直しができない。最終確認日・備品の version は変えない。貸出履歴の version を1増やす。貸出履歴 → 備品 → 借用者の行の順に押さえる（D-02。2026-12-19。借用者の行は ZPOP-497）。削除されたユーザの履歴は、借用者を変えないまま返却日を空にできない（ZPOP-497） | 画面設計 13章 |

| R-21 | 貸出履歴を取り消す（D-03）：論理削除（`deleted_at`）。貸出中の行も取り消せ、取り消すとその備品は保管中に戻る（貸出状態は最新の履歴から決まる）。削除済みの備品の履歴も取り消せる。最終確認日・備品の version は変えない。貸出履歴の行だけを押さえる（備品は押さえない）（D-03。2026-12-19） | 画面設計 13章、機能一覧 5章の2 |
| R-22 | 確認用テンプレート（E-01）：管理中で保管中の備品を、管理番号の順に CSV で出す。値が `=` `+` `-` `@` で始まるときは、先頭に `'` を付ける（E-02 は外して読む） | 画面設計 14章、機能一覧 F-08 |
| R-23 | 確認日のCSV取り込み（E-02）：確認日のある行の備品の最終確認日を、その日にして version を1増やす（R-9 の「今日」ではなく、CSV の確認日を入れる）。今の最終確認日より古い行は更新しない。1行でもエラーがあれば、何も更新しない。確認日が空の行はチェックしない | 画面設計 14章、機能一覧 F-09 |
| R-24 | 備品のCSV取り込み（I-02）：今の Excel の在庫シートを CSV にしたものから、備品をまとめて登録する。種別は管理番号の頭文字で決める。管理状態・廃棄日・最終確認日は、ファイルのとおりに入れる（C-03 と違い、最終確認日に登録した日は入れない）。1行でもエラーがあれば、何も登録しない | 画面設計 21章、機能一覧 F-16・13章 |
| R-25 | 今貸出中の情報のCSV取り込み（I-03）：返却日が空の貸出を、まとめて登録する。借用者は氏名でユーザに当てる（空白を除いて比べる）。管理中で保管中の備品だけ。備品の最終確認日と version は変えない。1行でもエラーがあれば、何も登録しない。当てた借用者は、取り込みが終わるまで削除されないように押さえる（ZPOP-497） | 画面設計 21章、機能一覧 F-16・5章 |

C-01 で使うのは R-1〜R-5。C-02 で使うのは R-1〜R-3・R-11・R-12。C-03 で使うのは R-6〜R-8。C-06 で使うのは R-1〜R-3・R-9・R-10。C-05 で使うのは R-1・R-2・R-10・R-13・R-14。C-04 で使うのは R-1・R-2・R-8・R-10・R-15・R-16。C-07 で使うのは R-1・R-2・R-10・R-17。C-08 で使うのは R-1・R-2・R-10・R-18。D-01 で使うのは R-1・R-19。D-02 で使うのは R-1・R-2・R-10・R-20。D-03 で使うのは R-1・R-10・R-21。E-01 で使うのは R-1・R-2・R-22。

E-02 で使うのは R-1・R-10・R-23。I-02 で使うのは R-1・R-6・R-24。I-03 で使うのは R-1・R-2・R-25。

### 1.4 定期実行

なし

## 2. クラス・ファイル構成

パッケージの頭の `jp.co.highjunk.equipment` は省いて書く。名前の付け方は CLAUDE.md 5章の命名規則。C-01・C-02・C-03・C-04・C-05・C-06 の分を書く。

### 2.1 Server

| パッケージ | クラス・ファイル | 役割 | 使う API |
|---|---|---|---|
| api.equipment.management.search.item.controller | EquipmentManagementSearchItemController・EquipmentManagementSearchItemRestInDto | C-01 の入口と、条件の形式のチェック（sort・page） | C-01 |
| api.equipment.management.search.item.service | EquipmentManagementSearchItemService（インターフェース）・…ServiceImpl・…ServiceInDto | C-01 の業務の処理（読むだけなので `@Transactional` は付けない） | C-01 |
| api.equipment.management.search.item.model | EquipmentManagementSearchItemRestOutDto（items の1件は中の Item） | C-01 の返す値（API設計 2.5 の形） | C-01 |
| api.equipment.management.search.itemdetails.controller | EquipmentManagementSearchItemDetailsController | C-02 の入口（パスの id だけを受け取り、本文・クエリがないので RestInDto は作らない） | C-02 |
| api.equipment.management.search.itemdetails.service | EquipmentManagementSearchItemDetailsService（インターフェース）・…ServiceImpl・…ServiceInDto | C-02 の業務の処理（読むだけだが、読み取り専用の `@Transactional(readOnly = true)`）。ServiceInDto に、あるか（@EquipmentExists） | C-02 |
| api.equipment.management.search.itemdetails.model | EquipmentManagementSearchItemDetailsRestOutDto（貸出履歴の1件は中の LoanHistory） | C-02 の返す値（C-01 の1件の10項目に、ほかの項目と loans を足した、平らな形） | C-02 |
| api.equipment.management.entry.item.controller | EquipmentManagementEntryItemController・EquipmentManagementEntryItemRestInDto | C-03 の入口と、受け取る値（形式のチェック。文字の項目は common.text.TextInputs#stripToNull で直す） | C-03 |
| api.equipment.management.entry.item.service | EquipmentManagementEntryItemService（インターフェース）・…ServiceImpl・…ServiceInDto | C-03 の業務の処理（`@Transactional`）。ServiceInDto に管理番号の重なり（@EquipmentManagementNoNotDuplicated）と種別（@CategoryExists(forShare = true)） | C-03 |
| api.equipment.management.entry.item.validator | EquipmentManagementEntryItemValidator・…ValidatorDto | 購入日・保証期日の決まり（今日の日付が要るので Validator） | C-03 |
| api.equipment.management.entry.item.model | EquipmentManagementEntryItemRestOutDto | C-03 の返す値（C-01 の1件と同じ形） | C-03 |
| api.equipment.management.update.item.controller | EquipmentManagementUpdateItemController・EquipmentManagementUpdateItemRestInDto | C-04 の入口と、受け取る値（形式のチェック。文字の項目は common.text.TextInputs#stripToNull で直す。status・version がなければ 400） | C-04 |
| api.equipment.management.update.item.service | EquipmentManagementUpdateItemService（インターフェース）・…ServiceImpl・…ServiceInDto | C-04 の業務の処理（`@Transactional`）。ServiceInDto は `BaseServiceInDto` を継承し、あるか（@EquipmentExists(forUpdate = true)）・version（@EquipmentVersionMatches）・種別（@CategoryExists(forShare = true)）・貸出中の廃棄（@EquipmentNotLentWhenDisposed）を確かめる | C-04 |
| api.equipment.management.update.item.validator | EquipmentManagementUpdateItemValidator・…ValidatorDto | 購入日・保証期日・廃棄日の決まり（今日の日付が要るので Validator）。`validateError` だけを作る | C-04 |
| api.equipment.management.update.item.model | EquipmentManagementUpdateItemRestOutDto | C-04 の返す値（C-01 の1件と同じ形） | C-04 |
| api.equipment.management.update.confirmationitem.controller | EquipmentManagementUpdateConfirmationItemController | C-06 の入口（本文を受け取らないので RestInDto は作らない） | C-06 |
| api.equipment.management.update.confirmationitem.service | EquipmentManagementUpdateConfirmationItemService（インターフェース）・…ServiceImpl・…ServiceInDto | C-06 の業務の処理（`@Transactional`）。ServiceInDto に、あるか（@EquipmentExists(forUpdate = true)）・管理中か（@EquipmentManaged） | C-06 |
| api.equipment.management.update.confirmationitem.model | EquipmentManagementUpdateConfirmationItemRestOutDto | C-06 の返す値（C-01 の1件と同じ形） | C-06 |
| api.equipment.management.delete.item.controller | EquipmentManagementDeleteItemController | C-05 の入口（受け取るのは、パスの id と、真偽のクエリ `warningConfirmed` だけなので RestInDto は作らない） | C-05 |
| api.equipment.management.delete.item.service | EquipmentManagementDeleteItemService（インターフェース）・…ServiceImpl・…ServiceInDto | C-05 の業務の処理（`@Transactional`）。ServiceInDto は `BaseServiceInDto`（common.validation）を継承し、あるか（@EquipmentExists(forUpdate = true)）・貸出中でないか（@EquipmentNotLent）を確かめる。返す値がないので RestOutDto は作らない | C-05 |
| api.equipment.management.delete.item.validator | EquipmentManagementDeleteItemValidator・…ValidatorDto | 警告の判断（管理状態が「廃棄」「不明」で、warningConfirmed が false のとき、WarningException）。`validateWarning` だけを作る | C-05 |
| api.equipment.management.create.template.controller | EquipmentManagementCreateTemplateController | E-01 の入口（受け取る値がないので RestInDto・ServiceInDto は作らない。CSV のファイルを返す） | E-01 |
| api.equipment.management.create.template.service | EquipmentManagementCreateTemplateService（インターフェース）・…ServiceImpl | E-01 の業務の処理（管理中で保管中の備品を読み、CSV の中身を作る。読むだけ） | E-01 |
| api.equipment.management.create.template.model | EquipmentManagementCreateTemplateRestOutDto | E-01 のファイル名と中身 | E-01 |
| api.equipment.management.importer.confirmation.controller | EquipmentManagementImporterConfirmationController・…RestInDto | E-02 の入口（ファイルを受け取り、形式のチェックをする） | E-02 |
| api.equipment.management.importer.confirmation.service | EquipmentManagementImporterConfirmationService（インターフェース）・…ServiceImpl・…ServiceInDto | E-02 の業務の処理（`@Transactional`。読み取り・1行目の確認・更新） | E-02 |
| api.equipment.management.importer.confirmation.validator | EquipmentManagementImporterConfirmationValidator・…ValidatorDto | E-02 の行ごとのチェック | E-02 |
| api.equipment.management.importer.confirmation.model | EquipmentManagementImporterConfirmationRestOutDto | E-02 の件数 | E-02 |
| api.equipment.management.importer.item.controller | EquipmentManagementImporterItemController・…RestInDto | I-02 の入口（ファイルを受け取り、形式のチェックをする） | I-02 |
| api.equipment.management.importer.item.service | EquipmentManagementImporterItemService（インターフェース）・…ServiceImpl・…ServiceInDto | I-02 の業務の処理（`@Transactional`。読み取り・1行目の確認・登録） | I-02 |
| api.equipment.management.importer.item.validator | EquipmentManagementImporterItemValidator・…ValidatorDto | I-02 の行ごとのチェック | I-02 |
| api.equipment.management.importer.item.model | EquipmentManagementImporterItemRestOutDto | I-02 の件数 | I-02 |
| api.equipment.management.importer.itemonloan.controller | EquipmentManagementImporterItemOnLoanController・…RestInDto | I-03 の入口（ファイルを受け取り、形式のチェックをする） | I-03 |
| api.equipment.management.importer.itemonloan.service | EquipmentManagementImporterItemOnLoanService（インターフェース）・…ServiceImpl・…ServiceInDto | I-03 の業務の処理（`@Transactional`。読み取り・1行目の確認・備品を押さえる・登録） | I-03 |
| api.equipment.management.importer.itemonloan.validator | EquipmentManagementImporterItemOnLoanValidator・…ValidatorDto | I-03 の行ごとのチェック | I-03 |
| api.equipment.management.importer.itemonloan.model | EquipmentManagementImporterItemOnLoanRestOutDto | I-03 の件数 | I-03 |
| api.equipment.management.entry.itemformanager.controller | EquipmentManagementEntryItemForManagerController・EquipmentManagementEntryItemForManagerRestInDto | C-07 の入口と、受け取る値（形式のチェック。userId・lentOn が空のとき入力欄のエラー） | C-07 |
| api.equipment.management.entry.itemformanager.service | EquipmentManagementEntryItemForManagerService（インターフェース）・…ServiceImpl・…ServiceInDto | C-07 の業務の処理（`@Transactional`）。ServiceInDto は `BaseServiceInDto` を継承し、あるか（@EquipmentExists(forUpdate = true)）だけを ServiceInDtoChecker に任せる。管理中か・貸出中か・借用者・前回の返却日は、行を押さえたあとで読み、Validator で確かめる | C-07 |
| api.equipment.management.entry.itemformanager.validator | EquipmentManagementEntryItemForManagerValidator・…ValidatorDto | 管理中か・貸出中でないか・借用者がいるか・貸出日と返却予定日の決まり（今日の日付が要るので Validator）。`validateError` だけを作る | C-07 |
| api.equipment.management.entry.itemformanager.model | EquipmentManagementEntryItemForManagerRestOutDto | C-07 の返す値（作った貸出履歴の1件。C-08 と同じ形） | C-07 |
| api.equipment.management.update.itemformanager.controller | EquipmentManagementUpdateItemForManagerController・EquipmentManagementUpdateItemForManagerRestInDto | C-08 の入口と、受け取る値（形式のチェック。returnedOn が空・メモ200文字。メモは common.text.TextInputs#stripToNull で直す） | C-08 |
| api.equipment.management.update.itemformanager.service | EquipmentManagementUpdateItemForManagerService（インターフェース）・…ServiceImpl・…ServiceInDto | C-08 の業務の処理（`@Transactional`）。ServiceInDto は `BaseServiceInDto` を継承し、チェック用アノテーションは付けない。貸出履歴のIDを普通の SELECT で知り、貸出履歴を主キーで FOR UPDATE → 備品を FOR UPDATE の順に押さえる | C-08 |
| api.equipment.management.update.itemformanager.validator | EquipmentManagementUpdateItemForManagerValidator・…ValidatorDto | 返却日の決まり（今日の日付と、押さえて読んだ貸出日が要るので Validator）。`validateError` だけを作る | C-08 |
| api.equipment.management.update.itemformanager.model | EquipmentManagementUpdateItemForManagerRestOutDto | C-08 の返す値（返却を登録した貸出履歴の1件。C-07 と同じ形） | C-08 |
| api.equipment.management.search.history.controller | EquipmentManagementSearchHistoryController・EquipmentManagementSearchHistoryRestInDto | D-01 の入口と、条件の形式のチェック（page・期間。`RestInDto#of`） | D-01 |
| api.equipment.management.search.history.service | EquipmentManagementSearchHistoryService（インターフェース）・…ServiceImpl・…ServiceInDto | D-01 の業務の処理（読み取り専用の `@Transactional(readOnly = true)`）。ServiceInDto は `BaseServiceInDto` を継承し、チェック用アノテーションは付けない | D-01 |
| api.equipment.management.search.history.model | EquipmentManagementSearchHistoryRestOutDto（貸出履歴の1件は中の Item） | D-01 の返す値（API設計 2.5 の形。overdue・registeredBy・equipmentDeleted を含む） | D-01 |
| api.equipment.management.update.history.controller | EquipmentManagementUpdateHistoryController・EquipmentManagementUpdateHistoryRestInDto | D-02 の入口と、受け取る値（形式のチェック。userId・lentOn が空・メモ200文字。version がなければ 400。メモは common.text.TextInputs#stripToNull で直す） | D-02 |
| api.equipment.management.update.history.service | EquipmentManagementUpdateHistoryService（インターフェース）・…ServiceImpl・…ServiceInDto | D-02 の業務の処理（`@Transactional`）。ServiceInDto は `BaseServiceInDto` を継承し、あるか（@LoanExists(forUpdate = true)）だけを ServiceInDtoChecker に任せる。version・備品の行・借用者・ほかの履歴は ServiceImpl が、貸出履歴 → 備品の順に押さえてから読む | D-02 |
| api.equipment.management.update.history.validator | EquipmentManagementUpdateHistoryValidator・…ValidatorDto | 借用者・貸出日・返却予定日・返却日・期間の重なりの決まり（今日の日付と、同じ備品のほかの履歴が要るので Validator）。`validateError` だけを作る | D-02 |
| api.equipment.management.update.history.model | EquipmentManagementUpdateHistoryRestOutDto | D-02 の返す値（直した貸出履歴の1件。C-07・C-08 と同じ形） | D-02 |
| api.equipment.management.delete.history.controller | EquipmentManagementDeleteHistoryController | D-03 の入口（受け取るのはパスの id だけなので RestInDto は作らない） | D-03 |
| api.equipment.management.delete.history.service | EquipmentManagementDeleteHistoryService（インターフェース）・…ServiceImpl・…ServiceInDto | D-03 の業務の処理（`@Transactional`）。ServiceInDto は `BaseServiceInDto` を継承し、あるか（@LoanExists(forUpdate = true)）を確かめる。返す値がないので RestOutDto は作らない | D-03 |
| common.equipment | EquipmentSummaryAssembler・EquipmentSummary | 備品の行から一覧の1件の形を作る（種別の名前・借用者の氏名を IN でまとめて読んで突き合わせる）。C-01・C-06 で使うので common（2026-11-15 に決めた）。C-02 も、先頭の10項目に使う | C-01・C-02・C-04・C-06 |
| common.validation | EquipmentManagementNoNotDuplicated・EquipmentExists・EquipmentManaged（中身は …Check）、CategoryExists（forShare を足した）、EquipmentNotLent（中身は EquipmentNotLentCheck。C-05 で足す。備品の貸出中の貸出履歴を、LoanCriteria#countLentByEquipmentId で数える）、EquipmentVersionMatches・EquipmentNotLentWhenDisposed（中身は …Check。C-04 で足す。version が同じか、廃棄にするとき貸出中でないか）、BaseServiceInDto（すべての ServiceInDto の親。common.md 3章） | C-03・C-04・C-05・C-06・C-07 の DB との整合性のチェック（C-07 は EquipmentExists（forUpdate = true）だけ）。C-02 は、すでにある EquipmentExists（forUpdate なし）を使う | C-02・C-03・C-04・C-05・C-06・C-07 |
| common.text | TextInputs#stripToNull | 文字の項目の直し方（前後の空白を取り除き、空なら null） | C-03・C-04・C-08 |
| common.csv（E-01 で足す） | CsvWriter | 見出しと行から CSV のバイトの列を作る（BOM・CRLF・引用符・数式の無害化）。common の小さな作業で先に作る | E-01 |
| dao.criteria（E-01 で足す） | EquipmentCriteria#listManagedExcludingIds | 管理中で、渡した ID に入らない備品を、管理番号の順に読む | E-01 |
| common.csv（E-02 で足す） | CsvReader | CSV のバイトの列を、行と値に分ける。common の小さな作業で先に作る | E-02 |
| common.validation（E-02 で足す） | CsvFile・CsvFileCheck | アップロードするCSVの、選んだか・拡張子・大きさ | E-02 |
| dao.criteria（E-02 で足す） | EquipmentCriteria#listByManagementNos | 管理番号の一覧で、削除されていない備品をまとめて読む | E-02 |
| dao.criteria | EquipmentCriteria・LoanCriteria（C-05 で足す。common.md 3.22） | C-05 の DB の読み書き（ServiceImpl・チェック用アノテーションは、Mapper を直接使わず、これを呼ぶ）。EquipmentCriteria（findById・findByIdForUpdate・existsById・markDeleted）、LoanCriteria（countLentByEquipmentId）。C-04 は、さらに EquipmentCriteria#updateByIdAndVersion を足す（criteria.md 4.4）。C-01・C-02・C-03・C-06 は、別の作業で、同じ形に直す | C-05（ほかは、直す作業のとき） |
| dao.mapper・dao.entity | EquipmentMapper・LoanMapper・CategoryMapper・UserMapper と、テーブルの形・Example | MyBatis Generator が作ったもの。足す（insertSelective）、最終確認日を変える（updateByExampleSelective）、IN でまとめて読む（selectByExample）、論理削除する（C-05。updateByExampleSelective）、貸出中の数を数える（C-05。LoanMapper#countByExample）、備品を変える（C-04。updateByExample） | C-01・C-02・C-03・C-04・C-05・C-06 |
| dao.mapper.custom | EquipmentCustomMapper（countBySearch・selectBySearch・selectByIdForUpdate）、UserCustomMapper（selectIdsByNameContaining）、CategoryCustomMapper（selectByIdForShare）、LoanCustomMapper（selectLatestByEquipmentId を足す。C-02 の貸出履歴の最新5件。LIMIT が Example で書けないため） | Example では書けない SQL（LOWER と LIKE の OR、管理中だけに効かせる条件、FOR UPDATE・FOR SHARE） | C-01・C-02・C-03・C-04（selectByIdForUpdate・selectByIdForShare をそのまま使う）・C-05（selectByIdForUpdate をそのまま使う）・C-06 |
| dao.entity.custom | EquipmentSearchCondition | 備品を探す条件（EquipmentCustomMapper に渡す。テーブルの行ではない） | C-01 |
| dao.entity.custom（D-01 で足す） | LoanSearchCondition | 貸出履歴を探す条件（LoanCustomMapper に渡す。テーブルの行ではない。`equipmentIds`・`userIds`・`lentFrom`・`lentTo`・状態・`offset`・`limit`） | D-01 |
| dao.mapper.custom（D-01 で足す）・dao.criteria | LoanCustomMapper（countBySearch・selectBySearch）、EquipmentCustomMapper（selectIdsByManagementNoContaining）、UserCustomMapper（selectIdsByNameOrEmailContaining。selectIdsByIdsForShare は ZPOP-499 で足す）。Criteria：LoanCriteria（countBySearch・listBySearch）、EquipmentCriteria（listIdsByManagementNoContainingIncludingDeleted・listByIdsIncludingDeleted）、UserCriteria（listIdsByNameOrEmailContainingIncludingDeleted）。criteria.md の4章に足した | LOWER と LIKE と ESCAPE の組み合わせ、IN と期間と LIMIT の組み合わせが Example で書けないため。共有ファイル（CLAUDE.md 9章）なので、実装の前に相手に伝える | D-01 |
| （テスト）api.equipment.management.search.item | EquipmentManagementSearchItemApiTest | C-01 のテスト | C-01 |
| （テスト）api.equipment.management.search.itemdetails | EquipmentManagementSearchItemDetailsApiTest | C-02 のテスト | C-02 |
| （テスト）api.equipment.management.entry.item | EquipmentManagementEntryItemApiTest・EquipmentManagementEntryItemLockTest | C-03 のテストと、同時に種別を消されたときの守り（FOR SHARE）のテスト | C-03 |
| （テスト）api.equipment.management.update.item | EquipmentManagementUpdateItemApiTest・EquipmentManagementUpdateItemLockTest | C-04 のテストと、同時に種別を消された・同じ備品を2人が保存したときの守り（FOR SHARE・FOR UPDATE）のテスト | C-04 |
| （テスト）api.equipment.management.update.confirmationitem | EquipmentManagementUpdateConfirmationItemApiTest | C-06 のテスト | C-06 |
| （テスト）api.equipment.management.delete.item | EquipmentManagementDeleteItemApiTest | C-05 のテスト（管理中の削除、警告の2回呼び、貸出中・ない・権限など） | C-05 |
| （テスト）api.equipment.management.create.template | EquipmentManagementCreateTemplateApiTest | E-01 のテスト | E-01 |
| （テスト）api.equipment.management.importer.confirmation | EquipmentManagementImporterConfirmationApiTest・…LockTest | E-02 のテスト | E-02 |
| （テスト）api.equipment.management.importer.item | EquipmentManagementImporterItemApiTest・…LockTest | I-02 のテスト | I-02 |
| （テスト）api.equipment.management.importer.itemonloan | EquipmentManagementImporterItemOnLoanApiTest・…LockTest | I-03 のテスト | I-03 |
| （テスト）api.equipment.management.entry.itemformanager | EquipmentManagementEntryItemForManagerApiTest・EquipmentManagementEntryItemForManagerLockTest | C-07 のテストと、同じ備品を同時に貸し出す・貸出と返却・削除が同時のときの守り（FOR UPDATE）のテスト | C-07 |
| （テスト）api.equipment.management.update.itemformanager | EquipmentManagementUpdateItemForManagerApiTest・EquipmentManagementUpdateItemForManagerLockTest | C-08 のテストと、同じ貸出を同時に返す・返却と貸出・削除が同時のときの守り（貸出履歴 → 備品の FOR UPDATE）のテスト | C-08 |
| （テスト）api.equipment.management.search.history | EquipmentManagementSearchHistoryApiTest | D-01 のテスト（条件・並び・ページ分け・権限など） | D-01 |
| （テスト）api.equipment.management.update.history | EquipmentManagementUpdateHistoryApiTest・EquipmentManagementUpdateHistoryLockTest | D-02 のテストと、同じ貸出履歴を同時に直す、直しと貸出の登録が同時のときの守り（貸出履歴 → 備品の FOR UPDATE）のテスト | D-02 |
| （テスト）api.equipment.management.delete.history | EquipmentManagementDeleteHistoryApiTest・EquipmentManagementDeleteHistoryLockTest | D-03 のテストと、同じ貸出履歴を同時に取り消す・直す、取り消しと貸出の登録が同時のときの守り（貸出履歴の FOR UPDATE）のテスト | D-03 |

- XML は、自動で作ったものは src/main/resources/jp/co/highjunk/equipment/dao/mapper/、手で書くものは同じ場所の custom/ に置く。

### 2.2 Client

S-07・S-08・S-09・S-10・S-11・S-20・S-21 の分を書く。フォルダは src/features/equipment/management/、テストは tests/equipment/management/。

| ファイル | 役割 | 使う画面 |
|---|---|---|
| pages/EquipmentListPage.tsx | S-07 の画面全体 | S-07 |
| components/EquipmentSearchForm.tsx・EquipmentTable.tsx・EquipmentCard.tsx・searchConditions.ts・equipmentDisplay.ts | 探す条件、PC の表、スマートフォンのカード、探す条件の型と URL との変換、表とカードで同じにする表示の決まり | S-07 |
| api.ts・types.ts | getEquipmentList（C-01）・getCategoryOptions（K-01）・confirmEquipment（C-06）と、その型 | S-07 |
| pages/EquipmentFormPage.tsx | S-09 の画面全体（登録と編集で1つ。権限の確かめ、K-01・C-02 の読み込み） | S-09 |
| components/EquipmentForm.tsx・equipmentFormValues.ts | S-09 の入力欄とボタン、入力の値の型・入力チェック・送る値への直し方・種別の自動選択 | S-09 |
| api.ts・types.ts（S-09 の分） | getEquipment（C-02）・createEquipment（C-03）・updateEquipment（C-04）と、その型（EquipmentDetailResponse・EquipmentCreateRequest・EquipmentUpdateRequest）。CategoryOptionResponse に initial を足す | S-09 |
| pages/EquipmentDetailPage.tsx | S-08 の画面全体（URL の `:id` の確かめ、C-02 の読み込みと読み直し、ボタンの出し分け、確認した・削除・貸出の登録・返却の登録の実行） | S-08 |
| components/EquipmentInfo.tsx・LoanHistory.tsx・LoanRegisterDialog.tsx・BorrowerSelect.tsx・ReturnRegisterDialog.tsx・equipmentDetailDisplay.ts | 基本情報などの表示、貸出履歴（表とカード）、貸出の登録・返却の登録のダイアログ、借用者を選ぶ入力欄、表示の決まり | S-08 |
| api.ts・types.ts（S-08 の分） | deleteEquipment（C-05）・createEquipmentLoan（C-07）・returnEquipment（C-08）・getUserOptions（G-07）と、その型。EquipmentDetailResponse に `loans` を足す。getEquipment（C-02）・confirmEquipment（C-06）は、S-09・S-07 のものを使う | S-08 |
| （共有）routes.tsx（S-08 の分） | `/equipment/:id` の1行を足す（メニューには出さない） | S-08 |
| （共有）routes.tsx（S-09 の分） | `/equipment/new`・`/equipment/:id/edit` の2行を足す（メニューには出さない） | S-09 |
| pages/LoanHistoryPage.tsx | S-10 の画面全体（権限の確かめ、探す条件（URL）の読み書き、D-01 の読み込みと読み直し、修正・取り消しの実行） | S-10 |
| components/LoanHistorySearchForm.tsx・LoanHistoryTable.tsx・LoanEditDialog.tsx・loanHistoryConditions.ts・loanHistoryDisplay.ts | 探す条件、表、修正のダイアログ、探す条件の型と URL との変換、表の表示の決まりと修正の入力チェック。借用者を選ぶ入力欄は、S-08 の BorrowerSelect.tsx を使う | S-10 |
| api.ts・types.ts（S-10 の分） | getLoanHistory（D-01）・updateLoanHistory（D-02）・deleteLoanHistory（D-03）と、その型。getUserOptions（G-07）は、S-08 のものを使う | S-10 |
| （共有）routes.tsx・common/components/menuItems.ts（S-10 の分） | `/loans` の1行、メニュー「貸出履歴」（LOAN_HISTORY_VIEW）の1行を足す（実装の前に相手に伝える） | S-10 |
| pages/ConfirmationUpdatePage.tsx | S-11 の画面全体（権限の確かめ、テンプレートのダウンロード、ファイルの選択と入力チェック（common の checkCsvFile）、アップロード） | S-11 |
| components/ConfirmationResult.tsx | 「3. 結果」の中身（件数、または、全体の文とエラーの一覧。一覧の表は common の CsvRowErrorTable） | S-11 |
| （共有）common/components/csvFile.ts・CsvRowErrorTable.tsx | 送る前のファイルの確かめと、行のエラーの一覧の表（common.md 11.11。S-11 の中から移す。ZPOP-488） | S-11 |
| api.ts・types.ts（S-11 の分） | getConfirmationTemplate（E-01）・updateConfirmationsByCsv（E-02）と、ConfirmationUploadResponse | S-11 |
| （共有）common/api/client.ts（S-11 の分） | ファイルを受け取る `apiDownload`（common.md 11.3。common の小さな作業で足した） | S-11 |
| （共有）routes.tsx・common/components/menuItems.ts（S-11 の分） | `/equipment/confirm` の1行、メニュー「最終確認日の一括更新」（CONFIRM_CSV）の1行を足す（実装の前に相手に伝える） | S-11 |
| pages/EquipmentImportPage.tsx | S-20 の画面全体（権限の確かめ、ファイルの選択と入力チェック（common の checkCsvFile）、アップロード） | S-20 |
| components/EquipmentImportResult.tsx | 「結果」の中身（件数、または、全体の文とエラーの一覧。一覧の表は common の CsvRowErrorTable） | S-20 |
| api.ts・types.ts（S-20 の分） | createEquipmentByCsv（I-02）と、EquipmentImportResponse | S-20 |
| （共有）routes.tsx・common/components/menuItems.ts（S-20 の分） | `/equipment/import` の1行、メニュー「備品の一括登録（移行）」（EQUIPMENT_CREATE）の1行を足す（実装の前に相手に伝える） | S-20 |
| pages/LoanImportPage.tsx | S-21 の画面全体（権限の確かめ、ファイルの選択と入力チェック（common の checkCsvFile）、アップロード） | S-21 |
| components/LoanImportResult.tsx | 「結果」の中身（件数、または、全体の文とエラーの一覧。一覧の表は common の CsvRowErrorTable） | S-21 |
| api.ts・types.ts（S-21 の分） | createLoansByCsv（I-03）と、LoanImportResponse | S-21 |
| （共有）routes.tsx・common/components/menuItems.ts（S-21 の分） | `/loans/import` の1行、メニュー「今貸出中の情報の一括登録（移行）」（LOAN_MANAGE）の1行を足す（実装の前に相手に伝える） | S-21 |
| （共有）routes.tsx・common/components/menuItems.ts | `/equipment` の1行、メニュー「備品一覧」（権限項目なし。全員）の1行を足す | S-07 |
| （共有）common/components/TopPlaceholderPage.tsx | `/` を開いたとき、homePage に合わせて移す。/my-equipment に移す分は、Client #19（ZPOP-442）で入った。/equipment に移す分は、S-07 の実装 MR（Client #21。ZPOP-346）の中で、1行足した（S-07 の10章 No.3） | S-07（S-05 と共通） |

### 2.3 足す Enum（common.constant）

| Enum | 値 | 使う所 |
|---|---|---|
| EquipmentStatus | MANAGED（管理中）・DISPOSED（廃棄）・MISSING（不明） | 備品の管理状態（データ設計 5.6）。C-01 の条件と返す値。これから equipment・mine・importer で使う |
| LoanStatus | IN_STOCK（保管中）・LENT（貸出中） | 返す値の貸出状態 |
| LoanStatusFilter | ALL・IN_STOCK・LENT | C-01 の条件 loanStatus（API設計 4.8） |
| ConfirmFilter | ALL・CONFIRMED・UNCONFIRMED | C-01 の条件 confirm（API設計 4.8） |
| EquipmentSort | MANAGEMENT_NO・LAST_CONFIRMED_ON | C-01 の並び順の列（sort の managementNo・lastConfirmedOn） |
| LoanHistoryFilter | ALL・LENT・RETURNED | D-01 の条件 status（貸出履歴の状態の絞り込み） |
| LoanRegisteredBy | SELF・ADMIN | D-01 の返す値 registeredBy（登録した人が、借用者本人か総務か） |

### 2.4 使う共通部品

| 部品 | 使い方 |
|---|---|
| common.error.ApiResponse | 成功の返す値を ok で包む（E-01 は CSV を返すので包まない） |
| common.csv.CsvWriter | E-01 の CSV を作る（新しく作る。詳細は E-01 の3章） |
| common.csv.CsvReader・CsvFormatException | E-02 がアップロードされた CSV を読む（新しく作る。詳細は E-02 の2.4） |
| common.validation.CsvFile・common.error.CsvErrorException | E-02 のファイルのチェックと、行のエラー（400） |
| common.config（Clock・AppProperties） | E-02 の、未来の日付の判断の今日と、`app.csv-max-size` |
| common.error.BusinessRuleException・ApiMessages | sort・page が決まった値でないとき 400「入力内容に誤りがあります。」 |
| common.security | C-01・C-02 は `@PreAuthorize("isAuthenticated()")`（ログイン中なら全員。2026-11-28 に人が決めた）。C-03 は EQUIPMENT_CREATE、C-04 は EQUIPMENT_UPDATE、C-06 は CONFIRM_ALL、C-07・C-08・D-02・D-03 は LOAN_MANAGE、D-01 は LOAN_HISTORY_VIEW、E-01 は CONFIRM_CSV |
| common.calendar.MonthlyConfirmationRule | 今月の1日（SQL の条件）、今月確認済みか（返す値。common.md 3.11） |
| common.error.FieldErrorException | C-03・C-04・C-07・C-08 の業務チェックの誤りを、入力欄のエラー（400）で返す |
| common.error.WarningException・WarningData・ErrorMessages | C-05 の警告（Validator が WarningException を投げ、GlobalExceptionHandler が 200 と WarningData で返す）。文は errormessage.properties から、コードで取り出す（common.md の6章。2026-12-06） |
| common.security.LoginUserId・common.config（Clock） | C-03 で、作った人の内部IDと、作った日時・今日。C-02 は、保証切れの判断の今日（Clock）だけ使う。C-07・C-08 は、作った人・更新した人（ログインしている総務）と、貸出日・返却日などを確かめる今日（Clock）。D-01 は、overdue の判断の今日（Clock）。D-02 は、貸出日・返却日を確かめる今日（Clock）と、更新した人（ログインしている総務）。E-01 は、ファイル名の日付の今日（Clock） |

## 3. ほかの機能への影響

| No. | 種類 | 内容 | 相手（機能・部品） | 対応 |
|---|---|---|---|---|
| 1 | 同じルール | 「確認した」で最終確認日を今日にし、version を1増やす（R-9・R-10） | mine（B-04）、貸出・返却（B-02・B-03・C-07・C-08） | 作るときに同じようにする（version を増やすことを、それぞれの詳細設計に書く） |
| 2 | 同じルール | 貸出中の決め方（R-2） | mine（B-01〜B-03）、importer、equipment の C-01・C-02・C-06・C-07・C-08・E-01 | 変えるときは、同じように直す（CLAUDE.md 5章） |
| 3 | 同じテーブルを読む | categories・users・loans を読むだけ | category・user・loan | 対応なし |
| 4 | common・Flyway・Enum | 今月確認済みの判定は common.calendar（取り込み済み。common.md 3.11）。Enum を5つ足した（2.3）。Flyway は変更なし。C-05 で、common に、EquipmentNotLent・BaseServiceInDto・WarningException・WarningData・ErrorMessages・errormessage.properties を足す（実装のときに、1つの共通部品の MR にまとめる。2人で相談する） | ― | 足した Enum を相手に伝える（CLAUDE.md 9章）。C-05 の common の追加は、実装の前に、もう1人に伝える |
| 5 | 共有ファイル・同じ API | S-07 が、routes.tsx（`/equipment`）・menuItems.ts（備品一覧）に1行ずつ足し、common/components の TopPlaceholderPage で `/` を /equipment に移す（/my-equipment に移す分は、Client #19 で入った）。K-01（category）を、S-07 の中から呼ぶ | 共通部品・mine（S-05）・category | TopPlaceholderPage の /equipment に移す1行は、S-07 の実装 MR（Client #21）の中で足した（S-07 の10章 No.3。共有ファイルなので、もう1人に伝える。伝えたかは人が確かめる）。K-01 は読むだけで、対応なし |
| 6 | 同じ部品・同じルール | C-02 が EquipmentSummaryAssembler（C-01・C-06 と同じ）で先頭の10項目を作る（R-2・R-3）。貸出履歴の最新5件のため、LoanCustomMapper に selectLatestByEquipmentId を足す | loan（D-01 など。貸出履歴を探す別の API）、dao（LoanCustomMapper は共有） | LoanCustomMapper の足しを、もう1人に伝える（CLAUDE.md 9章。作り直しではなく、1つの手で書く SQL を足すだけ）。D-01 は別の API として作る。共有ファイルとしての進め方は、C-02 の実装 MR の中で足す（2026-12-02 に人が決めた。C-02 の12章の No.14。実装の前に、もう1人に伝える） |
| 7 | 画面 | S-08・S-09（編集）が、C-02 を使う（返す値の形は C-02 の3章） | S-08・S-09 | それぞれの画面の詳細設計を書くときに、C-02 の3章を写す（S-09・S-08 とも済。S-08 は [S-08](S-08_備品詳細.md) の3章・7章） |
| 8 | 同じルール | 貸出中の備品は削除できない（R-13）。貸出中の決め方は R-2 と同じ | mine（B-01〜B-03）、C-07・C-08 | 貸出を登録する側（B-02・C-07）は、備品の行を先に FOR UPDATE で押さえる決まりのまま。削除と貸出が同時に起きても、どちらかが待つ（C-05 の8章。C-07 の8章に、組み合わせを書いた） |
| 9 | 警告の仕組み | 「警告を返して、確かめてから実行する」仕組み（API設計 2.4.1）を、C-05 が初めて使う。今後、警告が要る API は、ServiceInDto を BaseServiceInDto の子にし、Validator に `validateWarning` を足す | 今後の API すべて | 警告が要る API を足すときに、メッセージ一覧に W コードを足す |
| 10 | 画面 | S-08 の削除は、`warningConfirmed` を付けて2回呼ぶ形（画面設計 11章の警告。C-05 の3章）。画面は、data.warning が true のとき、削除したとは扱わない | S-08 | S-08 の詳細設計（ZPOP-110）に書いた（[S-08](S-08_備品詳細.md) の5章 No.11・12、9.1） |
| 11 | 共通部品 | C-04 で、common.validation に EquipmentVersionMatches・EquipmentNotLentWhenDisposed（と、それぞれの …Check）を足す。dao.criteria の EquipmentCriteria に updateByIdAndVersion を足す | common・dao.criteria（2人で共有） | 実装の前に、もう1人に伝える（CLAUDE.md 9章。common の追加は、C-05 と同じく、小さな MR にまとめて先に入れる） |
| 12 | 同じルール | 貸出中の備品は廃棄にできない（R-15）。貸出中の決め方は R-2 と同じ。貸出を登録する側（B-02・C-07）は、備品の行を先に FOR UPDATE で押さえる決まりのまま。貸出履歴との関係では、C-04 も備品の行を先に押さえる（種別の行は、さらにその前。common.md 3.23） | mine（B-02）、C-07・C-08 | 済（C-07 の8章。C-07 は備品の行を先に FOR UPDATE で押さえる） |
| 13 | 画面 | S-09（編集）は、C-02 で読んだ version を C-04 に送り返す。保存後は S-08 に移り、S-08 が C-02 で読み直す（C-04 の data は C-01 の1件の形） | S-09・S-08 | S-09 の詳細設計（ZPOP-111）に書いた（[S-09](S-09_備品登録・編集.md) の7章・8章）。S-08 は、保存後に開く画面として `/equipment/{id}`（案のとおり）にした（[S-08](S-08_備品詳細.md) の1章・10章 No.1） |
| 14 | 共通部品 | S-09 が、common/format の `todayInJapanIso` を使う。もとは S-06 の mine/components/borrowDate.ts にあったが、2つの機能が使うので、common/format に移した（ZPOP-460。Document #123・Client #28 でマージ済み。S-06 の10章 No.11 の約束。2026-12-14 に人が決めた）。S-09 は、種別の選択肢（K-01）の型 CategoryOptionResponse に initial を足す | common・mine（S-06）・S-09 | 移す作業は済。S-09 の詳細設計の10章 No.14 |
| 15 | 同じルール・部品 | 総務の貸出登録（C-07）は、B-02 と同じ作り（備品を FOR UPDATE で押さえ、貸出履歴は押さえずに普通の SELECT で読み、貸出履歴を足し、最終確認日を今日にして version を1増やす。R-17）。C-02 が使う `LoanCriteria#listLatestByEquipmentId` を、前回の返却日を知るために使う。新しい common・dao・Flyway は足さない | mine（B-02）、C-08（返却の登録。設計済み。No.16）、S-10（貸出履歴の修正。期間が重ならない決まりを、C-07 と同じに守る） | ①S-10（D-02・D-03）・I-03 の詳細設計を書くときに、C-07・C-08 と同じ決まりにそろえ、押さえる順で輪にならないことを8章に書く。②**common.md の 3.20・3.23 は、C-07 を「貸出履歴 → 備品の順に押さえる側」と書いている**が、C-07 は貸出履歴を新しく足すだけで、3.23 の8の例外（B-02 と同じ）に当たる。common.md（共有ファイル）の文と B-03 の8章・5章の No.9 を直す小さな MR を、別に提案する（C-07 の8章）。③メッセージ一覧に、新しい文（管理中でない備品への貸出）を足す提案は、C-07 の12章 No.5。④C-08 は、貸出中のまま「不明」にした備品でも、返却を登録できる（人が決めた。2026-12-16）。C-07 は、不明の備品への貸出を 400 で止める |
| 16 | 同じルール・部品 | 総務の返却登録（C-08）は、B-03 と同じ順（貸出履歴 → 備品）で行を押さえ、返却日・メモ・version を書き、備品の最終確認日を今日にして version を1増やす（R-18）。B-03 と違い、貸出履歴のIDをアドレスで受け取らず、備品のIDから、普通の SELECT で知り、主キーで押さえ直す（mine.md 4章 No.3 の案A）。新しい common・dao・Flyway は足さない | mine（B-03）、S-10（D-02・D-03）、I-03、C-07（同じ画面の貸出側） | ①D-02・D-03・I-03 の詳細設計を書くときに、貸出履歴 → 備品の順にそろえ、C-08 と輪にならないことを8章に書く。②mine.md 4章 No.3（貸出履歴を押さえる決まりの案A・案B）は、C-08 で案Aを使う。C-08 は、common.md 3.23 の 7（最初の読みをロックにする）の例外になる（C-08 の8章）。決まったら、common.md 3.20 に案Aを、3.23 の 7 に例外を書く（共有ファイル。C-07 の common.md の直しと同じ MR にまとめる）。③S-08 は、C-07・C-08 の2つを使う（S-08 の詳細設計で書く）。C-08 は、貸出中のまま「不明」にした備品でも返却を登録できるので、S-08 は、管理状態が「不明」でも、貸出中なら「返却を登録」を出す（2026-12-16 に人が決めた。[S-08](S-08_備品詳細.md) の10章 No.3） |
| 17 | 同じ部品・同じルール | 貸出履歴の一覧（D-01）は、C-01 と同じ作り（条件・ページ分け・IN でまとめて読む）。管理番号・借用者の絞り込みと、備品の名前などの読みは、削除済みも読む（IncludingDeleted）。C-02 の最新5件・B-01 の overdue と同じ決め方・並び（R-19） | S-10（画面）、D-02・D-03（同じ画面の修正・取り消し）、common（ページ分けの形） | ①dao.mapper.custom・dao.criteria・dao.entity.custom にメソッド・型を足す（criteria.md の4章に足した）。実装の前に、相手に伝える。②ページ分けの形（items・page・size・totalCount・totalPages）を common に移すかは、4章の No.2 のとおり、別に相談する（D-01 は、C-01 と同じく、RestOutDto に持たせる） ③S-10 の詳細設計は、D-01 の3章（items の項目名）を写す |
| 18 | 同じ部品・同じルール | 貸出履歴の修正（D-02）・取り消し（D-03）は、B-03・C-08 と同じ順（貸出履歴 → 備品）で行を押さえる（D-03 は貸出履歴だけ）。D-02 は、最初の読みを貸出履歴の FOR UPDATE にする（C-08 と違い、前に普通の SELECT がない。common.md 3.23 の7のとおり）。修正・取り消しでは、備品の最終確認日・version を変えない（C-07・C-08 は変える）。貸出状態・借用者は最新の履歴から決まるので、決め直しの処理はない。貸出履歴は、（貸出日、ID）の順に並べて、となり同士が重ならない（前の返却日 ≦ 次の貸出日）。C-07 の「貸出日は前回の返却日以降」と同じ並び | mine（B-03）、C-07・C-08、I-03、S-10（画面）、G-03〜G-06（ユーザの API。未設計） | ①C-07・C-08 の貸出・返却の登録と、D-02 の直しが同時に動くときの安全は、D-02・D-03 の8章に書いた。②ユーザを削除・変更する API（G-03〜G-06）の設計のとき、ユーザの行を押さえたまま、貸出履歴・備品の行を待たないことを確かめる（D-02 の12章 No.12）。③S-10 の詳細設計は、D-01 の3章と、D-02・D-03 の2章・3章・9章を写す |
| 19 | 画面 | S-10 は、S-08 の BorrowerSelect.tsx（借用者を選ぶ入力欄）と G-07 を使う。最初に入る人は email が空なので、BorrowerSelect が使う表示の関数 `userOptionLabel` を、email が空のとき氏名だけにする小さな直しが、S-08 の部品に要る（S-10 の10章 No.10）。S-08 の10章 No.13・8章 No.3 の「すべての履歴を見る」の移り先 `/loans?managementNo=A001`（案）は、S-10 の詳細設計で、案のとおりにした（S-08 側の文は、別の小さな直しで「S-10 で決まった」にする） | S-08・S-10 | S-10 の実装のとき、S-08 の部品を直し、もう1人に伝える。S-08 の詳細設計の文の直しは、別の小さな作業（とくに確認してほしい点に書く） |
| 20 | 同じ形のファイルを作る・読む | E-01 が出す CSV（列の名前と順、BOM、先頭の「'」）を、E-02 が読む。dao には `EquipmentCriteria#listManagedExcludingIds` を足す | importer.confirmation（E-02）、dao（もう1人と共有） | 読む側は `common.csv.CsvReader`。列の名前は、E-01 と E-02 の ServiceImpl がそれぞれ持ち、E-01 の出したファイルを E-02 に入れるテストで、ずれないことを確かめる（E-02 の12章の No.12）。dao への追加は、もう1人に伝える（CLAUDE.md 9章） |
| 21 | common に足す | `common.csv.CsvWriter` を新しく作る（common.md の章も足す） | common（もう1人と共有） | 実装の前に、もう1人に相談して、その部品だけの小さな MR を先に main に入れる（CLAUDE.md 9章） |
| 22 | 画面への影響 | Client の `common/api/client.ts` は、返事を JSON として読むので、CSV のダウンロードができない | S-11、Client の common | S-11 の詳細設計（ZPOP-361）で、ダウンロード用の関数 `apiDownload` を決めた（common.md 11.3）。ファイル名は `filename*` から読み、`Accept` は `application/json`。2人で相談して、common の小さな作業で足した（2026-12-31）。Client の `.claude/rules/react.md` 4.3 の「使う関数」の行に `apiDownload` を足すかは、まだ決めていない（決まりの変更なので、別の小さな MR） |
| 23 | common に足す | E-02 で、`common.csv.CsvReader`・`@CsvFile`・GlobalExceptionHandler の大きさの上限の扱い・errormessage.properties の E00045〜E00054・application.yml の multipart の上限を足す | common（もう1人と共有。I-01〜I-03 も使う） | 実装の前に、もう1人に相談して、common だけの小さな MR を先に main に入れる（CLAUDE.md 9章） |
| 24 | 同じルール・部品 | E-02 は、B-04 と同じに、備品を ID の順に押さえて、まとめて更新する（`markConfirmedByIds`）。dao に `listByManagementNos` を足す | mine（B-04）、dao（もう1人と共有） | dao への追加は、もう1人に伝える。LockTest で確かめる |
| 25 | 同じルール | I-02 は、C-03・C-04 と同じ項目の決まり（長さ・日付の前後・廃棄日）を、行ごとに確かめる | C-03・C-04（equipment.management） | 決まりを変えるときは、I-02 も直す（CLAUDE.md 5章） |
| 26 | 待たせる処理 | I-02 は、削除されていない種別の行をすべて FOR UPDATE で押さえるので、取り込み中の C-03・C-04・K-02・K-03・K-04 は待つ（K-02 は、K-02 v2.3 で、順番の行を押さえる） | equipment.category、equipment.management | 移行で使う処理なので、待ちは短い見込み（推測）。LockTest で確かめる |
| 27 | common に足す | errormessage.properties に、S-20 の文（I-02 の13章） | common（もう1人と共有） | 実装の前に、もう1人に相談して、小さな MR を先に main に入れる（CLAUDE.md 9章） |
| 28 | 同じルール | I-03 は、貸出の決まり（管理中で保管中だけ・貸出日は今日以前で前回の返却日以降・返却予定日は貸出日以降）を、C-07 と同じように行ごとに確かめる。最終確認日は変えない（C-07 と違う） | B-02、C-07、D-02（equipment.management・mine） | 決まりを変えるときは、I-03 も直す（CLAUDE.md 5章） |
| 29 | 待たせる処理 | I-03 は、取り込む備品の行を ID の順に FOR UPDATE で押さえるので、取り込み中の、その備品の貸出・返却・変更・削除は待つ。返却した直後の備品があるときなどは、ほかの備品の貸出・返却も待つことがある（ZPOP-493。I-03 の8章） | mine、equipment.management | 移行で使う処理なので、待ちは短い見込み（推測）。LockTest で確かめる |
| 30 | common に足す | errormessage.properties に、S-21 の文（I-03 の13章） | common（もう1人と共有） | 実装の前に、もう1人に相談して、小さな MR を先に main に入れる（CLAUDE.md 9章） |
| 31 | 同じルール | ユーザの削除（G-05）と同時でも、削除されたユーザの貸出ができないように、借用者の行を共有ロック（FOR SHARE）で押さえて確かめる（C-07・I-03・D-02。B-02 も同じ。障害 ZPOP-497） | user（G-05）、mine（B-02） | 各 API の詳細設計の8章。G-05 の実装を取り込む前に、ZPOP-499 を取り込む |
| 32 | common.md の文の直し | common.md 3.23 に、貸出を足す処理と D-02 が「備品 → 借用者の users の行（FOR SHARE）」の順に押さえることを足す。11の「ユーザの行を押さえたまま、備品・貸出履歴を待つ処理は作らない」に、この共有ロックの扱い（loans の索引の隙間を待つことはあるが、輪にならない。B-02 の8章）を書き添える | common（もう1人と共有） | もう1人に相談して、その直しだけの小さな MR にする（CLAUDE.md 9章）。AI の案：ZPOP-499 の実装より先に入れる。common.md 6章の UnauthorizedException の使う所に B-02 を足すのも、同じ MR で |
| 33 | dao に足す部品 | UserCustomMapper#selectIdsByIdsForShare、UserCriteria#listIdsByIdsForShare（ZPOP-497） | 2人で共有する dao | ZPOP-499 の実装の MR で足し、もう1人に伝える |

## 4. 設計書にない判断

| No. | 判断 | 理由 | 外から見えるか | 人の確認 |
|---|---|---|---|---|
| 1 | 探す条件の型 EquipmentSearchCondition を dao.entity に置く | mapper が使ってよいのは、同じ機能の model と common だけ（CLAUDE.md 5章）。category の CategoryEquipmentCount と同じ考え方 | いいえ | まだ |
| 2 | ページ分けの返す値の形（items・page・size・totalCount・totalPages）は api.equipment.management の model に作る | 共通の形（API設計 2.5）だが、common の変更は2人の相談が要るため、今は equipment の中に作る。2つ目のページ分けの API（D-01 など）を作るときに、common に移すかを相談する | いいえ | まだ |

## 変更履歴

| 版 | 日付 | 内容 |
|---|---|---|
| v1.0 | 2026-11-11 | 初版（ZPOP-68。C-01 の分） |
| v1.1 | 2026-11-11 | C-03（ZPOP-70）の分を足した（1.1・1.3・2章） |
| v1.2 | 2026-11-11 | C-06（ZPOP-73）の分を足した（1.1・1.3 の R-9・R-10・2章・3章）。C-01 の1件の形を作る処理を common.equipment.EquipmentSummaryAssembler にまとめた |
| v2.0 | 2026-11-15 | パッケージ構成の変更で、api.equipment.management に作り直した（2026-11-15）。クラス名・パッケージ・Mapper のメソッドを新しい形（controller・service・validator・model、dao の Mapper と Example、手で書く Mapper、common の部品）に書き換えた。外から見た動きは変わらない。置き場所を equipment/management/management.md にし、2.1 のクラスの表を書き直した |
| v2.1 | 2026-11-28 | S-07（ZPOP-109）の分を足した（版・Jira、1.2 の S-07、2.2）。あわせて、備品一覧を社員全員が使うことにしたため、C-01・C-02 の権限を「ログイン」にした（1.1・2.4。C-01 の詳細設計は v2.1） |
| v2.2 | 2026-11-29 | TopPlaceholderPage の分担を直した（/my-equipment に移す分は Client #19 で入った。/equipment に移す分は、S-07 の実装 MR の中で足す。2.2・3章の No.5） |
| v2.3 | 2026-11-29 | S-07 の実装（Client #21）に合わせた：2.2 に equipmentDisplay.ts、TopPlaceholderPage の /equipment に移す分が入ったこと |
| v2.4 | 2026-12-02 | C-02（ZPOP-69。ZPOP-185）の分を足した（版・Jira、1.1 のリンク、1.3 の R-11・R-12、2.1 のクラスと dao、2.4、3章の No.6・7）。詳細は [C-02_備品1件を返す.md](C-02_備品1件を返す.md) |
| v2.5 | 2026-12-06 | C-05（ZPOP-72。ZPOP-197）の分を足した（版・Jira、1.1 のリンク、1.3 の R-13・R-14、2.1 のクラス、2.4、3章の No.4・8〜10）。詳細は [C-05_備品を削除する.md](C-05_備品を削除する.md)。警告の仕組みと、親の ServiceInDto（common.md）を使う最初の API。あわせて、コード側の「ユーザID」（users.id）を「内部ID」に書き直した（意味は変えていない。common.md 1章） |
| v2.6 | 2026-12-07 | C-05 の DB の読み書きを Criteria クラス（dao.criteria。common.md 3.22）に直したことを、2.1 に反映した。C-01・C-02・C-03・C-06 は、まだ Mapper を直接使う（別の作業で直す） |
| v2.7 | 2026-12-12 | C-04（ZPOP-71。ZPOP-193）の分を足した（版・Jira、1.1 のリンク、1.3 の R-15・R-16、2.1 のクラス・共通部品・テスト、3章の No.11〜13）。詳細は [C-04_備品を変える.md](C-04_備品を変える.md) |
| v2.8 | 2026-12-14 | S-09（ZPOP-111。ZPOP-353）の分を足した（版・Jira、1.2 の S-09、2.2、3章の No.7・13・14）。詳細は [S-09_備品登録・編集.md](S-09_備品登録・編集.md) |
| v2.9 | 2026-12-14 | 3章の No.14 を、ZPOP-460（`todayInJapanIso` を common/format に移した。マージ済み）に合わせて、「移した」に直した。S-09 v1.1 |
| v2.10 | 2026-12-16 | C-07（ZPOP-74。ZPOP-205）の分を足した（版・Jira、1.1 のリンク、1.3 の R-17、2.1 のクラス・テスト、3章の No.15）。詳細は [C-07_総務の貸出登録.md](C-07_総務の貸出登録.md) |
| v2.11 | 2026-12-16 | C-08（ZPOP-75。ZPOP-209）の分を足した（版・Jira、1.1 のリンク、1.3 の R-18、2.1 のクラス・テスト、2.4、3章の No.16）。詳細は [C-08_総務の返却登録.md](C-08_総務の返却登録.md) |
| v2.12 | 2026-12-16 | S-08（ZPOP-110。ZPOP-349）の分を足した（版・Jira、1.2 の S-08、2.2、3章の No.7・10・13）。詳細は [S-08_備品詳細.md](S-08_備品詳細.md) |
| v2.13 | 2026-12-19 | D-01（ZPOP-76。ZPOP-213）の分を足した（版・Jira、1.1 のリンク、1.3 の R-19、2.1 のクラス・dao・テスト、2.3 の Enum、2.4、3章の No.17）。詳細は [D-01_貸出履歴を探す.md](D-01_貸出履歴を探す.md) |
| v2.14 | 2026-12-19 | D-02（ZPOP-77。ZPOP-217）の分を足した（版・Jira、1.1 のリンク、1.3 の R-20、2.1 のクラス・テスト、2.4、3章の No.18）。詳細は [D-02_貸出履歴を直す.md](D-02_貸出履歴を直す.md)。D-01 を取り込んだあとの積み重ねの MR |
| v2.15 | 2026-12-19 | D-03（ZPOP-78。ZPOP-221）の分を足した（版・Jira、1.1 のリンク、1.3 の R-21、2.1 のクラス・テスト、2.4、3章の No.18 の書き足し）。詳細は [D-03_貸出履歴を取り消す.md](D-03_貸出履歴を取り消す.md)。D-02 を取り込んだあとの積み重ねの MR |
| v2.16 | 2026-12-19 | S-10（ZPOP-112。ZPOP-357）の分を足した（版・Jira、1.2 の S-10、2.2、3章の No.19）。詳細は [S-10_貸出履歴.md](S-10_貸出履歴.md) |
| v2.17 | 2026-12-25 | E-01（ZPOP-79。ZPOP-225）の分を足した（版・Jira、1.1、1.3 の R-22、2.1、2.4、3章の No.2・20〜22）。詳細は [E-01_テンプレートのダウンロード.md](E-01_テンプレートのダウンロード.md) |
| v2.18 | 2026-12-28 | E-02（ZPOP-80。ZPOP-229）の分を足した（版・Jira、1.1、1.3 の R-23、2.1、3章の No.23・24）。詳細は [E-02_確認日のCSV取り込み.md](E-02_確認日のCSV取り込み.md) |
| v2.19 | 2026-12-31 | S-11（ZPOP-113。ZPOP-361）の分を足した（版・Jira、1.2 の S-11、2.2、3章の No.22）。詳細は [S-11_最終確認日の一括更新.md](S-11_最終確認日の一括更新.md) |
| v2.20 | 2026-12-31 | `apiDownload` を common の小さな作業で作ったので、2.2 と 3章の No.22 を直した |
| v2.21 | 2027-01-01 | ZPOP-488：S-11 のファイルの確かめと、エラーの一覧の表を common/components に移すので、2.2 を直した |
| v2.22 | 2027-01-01 | I-02（ZPOP-101。ZPOP-313）の分を足した（版・Jira、1.1、1.3 の R-24、2.1、3章の No.25〜27）。詳細は [I-02_備品のCSV取り込み.md](I-02_備品のCSV取り込み.md) |
| v2.23 | 2027-01-02 | I-03（ZPOP-102。ZPOP-317）の分を足した（版・Jira、1.1、1.3 の R-25、2.1、3章の No.28〜31）。詳細は [I-03_貸出中のCSV取り込み.md](I-03_貸出中のCSV取り込み.md) |
| v2.24 | 2027-01-02 | 障害 ZPOP-493（ZPOP-494）：I-03 の取り込み中は、返却した直後の備品があるときなど、ほかの備品の貸出・返却も待つことがあると足した（3章の No.29） |
| v2.25 | 2027-01-02 | S-20（ZPOP-425。ZPOP-427）の分を足した（版・Jira、1.1、1.2、2.2）。詳細は [S-20_備品の一括登録.md](S-20_備品の一括登録.md) |
| v2.26 | 2027-01-02 | S-21（ZPOP-426。ZPOP-430）の分を足した（版・Jira、1.1、1.2、2.2）。詳細は [S-21_今貸出中の情報の一括登録.md](S-21_今貸出中の情報の一括登録.md) |
| v2.27 | 2027-01-02 | 障害 ZPOP-497（ZPOP-498）：削除されたユーザの貸出を防ぐ直し（1.3 の R-17・R-20・R-25、2章の dao、3章の No.31〜33） |
