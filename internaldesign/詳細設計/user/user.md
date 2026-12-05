# 詳細設計：ユーザ管理（api.user）

| 項目 | 内容 |
|---|---|
| 版 | v1.0 2026-12-06 |
| Jira | ZPOP-93（サブタスク：[詳細設計] ZPOP-281。G-07 の分） |
| 状態 | 作成中（G-07 の分だけ。G-01〜G-06・I-01 と、画面（S-14・S-15）は、それぞれの詳細設計の工程で足す） |
| もとにした設計書 | 機能一覧.md v1.3 の4章（F-12・F-13・F-18〜F-20）、API設計.md v1.6 の3.7、画面設計.md v1.11 の11・13章、データ設計.md v1.0 の2章・5.1 |

## 1. 概要

写したもと：機能一覧.md v1.3 の4章（F-12・F-13）

- F-12 ユーザ一覧：ユーザを探し、編集・削除する入口（総務。権限項目「ユーザを見る」）
- F-13 ユーザ登録/編集/削除：メールアドレス・氏名などを登録する（権限を選べるのは「権限を管理する」を持つ人だけ。8章）。登録すると、パスワード設定用のリンクがSlackのDMで届く（6章）。借りている備品がある人は削除できない。総務は、本人にパスワード設定用のリンクを送り直せる（登録時のリンクの期限が切れたときなど。画面設計18章）（総務。権限項目「ユーザを登録する」「ユーザを編集する」「ユーザを削除する」）

G-07 は、F-18〜F-20（貸出の登録・修正）で、借用者を選ぶ欄に出す候補を返す API（総務。権限項目「貸出・返却を管理する」）。

### 1.1 API一覧

写したもと：API設計.md v1.6 の3.7。このファイルには、詳細設計を書いた API だけを載せる（G-01〜G-06・I-01 は、それぞれの詳細設計の工程で足す）。

| ID | 操作 | URL | 内容 | 権限項目 | 画面 | パッケージ（クラス名の頭） | 詳細設計 |
|---|---|---|---|---|---|---|---|
| G-07 | GET | /api/users/options | 借用者を選ぶための候補（ID・氏名・メールアドレスだけ）を、氏名かメールアドレスで探す | LOAN_MANAGE | S-08、S-10のダイアログ | api.user.search.itemlist（UserSearchItemList） | [G-07_借用者の候補を探す.md](G-07_借用者の候補を探す.md) |

### 1.2 画面一覧

なし（G-07 は API だけ。S-14・S-15 は、画面の詳細設計の工程で足す。G-07 を使う S-08・S-10 のダイアログは、equipment.management の画面の詳細設計で書く）

### 1.3 業務のルール

写したもと：データ設計.md v1.0 の2章・5.1、画面設計.md v1.11 の11章、API設計.md v1.6 の3.7

| No. | ルール | 写したもと |
|---|---|---|
| R-1 | 論理削除。deleted_at（削除した日時）に値が入っている行は「削除済み」とみなす。一覧・検索では出さない。 | データ設計 2章（論理削除）、CLAUDE.md 5章の Java の書き方（一覧・検索で削除済みを出さない） |
| R-2 | 貸出を登録・修正するときの借用者は、登録されているユーザ（削除されていない人）から、氏名かメールアドレスで探して選ぶ。 | 画面設計 11章 |
| R-3 | メールアドレスは、保存するときに小文字にそろえる。探すときは、大文字・小文字を区別しない。 | データ設計 5.1・2章 |
| R-4 | 借用者の候補を探す G-07 は、「貸出・返却を管理する」（LOAN_MANAGE）を持つ人だけが呼べる。返すのは、ID・氏名・メールアドレスだけ。 | API設計 3.7 |

G-07 で使うのは R-1〜R-4 すべて。ほかのユーザの API（G-01〜G-06）で使うルールは、それぞれの詳細設計の工程で足す。

### 1.4 定期実行

なし

## 2. クラス・ファイル構成

パッケージの頭の `jp.co.highjunk.equipment` は省いて書く。名前の付け方は CLAUDE.md 5章の命名規則。G-07（Server）の分を書く。

### 2.1 Server

API ごとのパッケージ（api.user の下。その中を controller・service・model に分ける。業務チェックがないので validator は作らない。CLAUDE.md 4.1）

| パッケージ | クラス・ファイル | 役割 | 使う API |
|---|---|---|---|
| api.user.search.itemlist.controller | UserSearchItemListController | G-07 の入口。keyword を RestInDto で確かめ、ServiceInDto を作る | G-07 |
| 〃 | UserSearchItemListRestInDto | 画面から受け取る keyword と、形式のチェック（`of`） | G-07 |
| api.user.search.itemlist.service | UserSearchItemListService（interface）・UserSearchItemListServiceImpl | G-07 の業務の処理（`@Service`。`@Transactional` は付けない。読むだけで SQL は1回） | G-07 |
| 〃 | UserSearchItemListServiceInDto | G-07 で Service に渡す値（keyword） | G-07 |
| api.user.search.itemlist.model | UserSearchItemListRestOutDto | G-07 で返す、候補1件（id・name・email） | G-07 |
| （テスト）api.user.search.itemlist | UserSearchItemListApiTest | G-07 のテスト | G-07 |

使う dao（MyBatis Generator が作ったものは使わない。手で書くものを足す）

| パッケージ | クラス・ファイル | 使い方 | 使う API |
|---|---|---|---|
| dao.mapper.custom | UserCustomMapper（XML は src/main/resources/jp/co/highjunk/equipment/dao/mapper/custom/UserCustomMapper.xml）に `selectOptionsByKeyword` を足す | 氏名かメールアドレスで、削除されていないユーザを最大20件読む（自動で作れない理由は G-07 の7章） | G-07 |
| dao.entity.custom | UserOption（新しく作る。id・name・email） | 上の SQL の結果の形（テーブルの1行ではないため） | G-07 |

足す共通部品（common）・チェック用アノテーション：なし

### 2.2 Client

なし（G-07 は API だけ。G-07 を呼ぶ借用者の選択欄は、S-08・S-10 のダイアログの詳細設計の工程で書く）

### 2.3 足す Enum（common.constant）

なし

### 2.4 使う共通部品

| 部品 | 使い方 |
|---|---|
| common.error.ApiResponse | 成功の返す値を ok で包む（API設計 2.4 の形） |
| common.error.BusinessRuleException・ApiMessages | keyword が100文字を超えたときの 400（errors なし） |
| common.security（SecurityConfig・LoginRefreshFilter） | ログインしていなければ 401。Controller の `@PreAuthorize("hasAuthority('LOAN_MANAGE')")` が、権限がなければ 403 を返す |

## 3. ほかのまとまりへの影響

| No. | 種類 | 内容 | 相手（まとまり・部品） | 対応 |
|---|---|---|---|---|
| 1 | dao（共有）に足す | `UserCustomMapper` に `selectOptionsByKeyword` を足し、`dao.entity.custom.UserOption` を作る | dao（もう1人と共有。UserCustomMapper は A-01・A-04・A-06・A-07・C-01 が使っている） | 実装の MR で足す。足すだけで、すでにあるメソッドは変えない。実装の前に、もう1人に伝える（CLAUDE.md 9章。G-07 の12章の No.6） |
| 2 | 同じ形にそろえる | keyword の扱い（前後の空白を取り除く・小文字・LIKE の特別な文字を打ち消す）を、C-01 と同じにする | equipment.management（C-01） | C-01 は変えない。同じ処理を G-07 に書く（G-07 の12章の No.5） |
| 3 | 同じテーブルを読む | users を読む | api.auth・equipment.management など | 読むだけなので、対応なし。users の列を変えるときは、ここも見直す |
| 4 | この API を使う画面 | S-08 の貸出の登録ダイアログ、S-10 の貸出の修正ダイアログが、G-07 の返す値（G-07 の3章の形）で借用者を選ぶ。20件を超えるときは、画面は keyword で絞る作りにする | equipment.management の画面（S-08・S-10。これから作る） | 返す値の形・件数を変えるときは、使っている画面も直す |
| 5 | 同じファイルを2人が作るかもしれない | G-01〜G-06・I-01 の詳細設計も、この `user/user.md` に足す。ほかの人が先に `user.md` を作ってマージする場合もある | api.user の担当者 | 先にマージされたほうが `user.md` を作り、あとの人は取り込んで、自分の API の行と、もとにした設計書・1.1 の表・変更履歴を足す。ぶつかったら人が手で直す |
| 6 | Flyway・Enum・common | 変更なし | ― | 対応なし |

## 4. 設計書にない判断

なし（G-07 の判断は、[G-07_借用者の候補を探す.md](G-07_借用者の候補を探す.md) の12章）

## 変更履歴

| 版 | 日付 | 内容 |
|---|---|---|
| v1.0 | 2026-12-06 | 初版（ZPOP-281。G-07 の分） |
