# 詳細設計：ユーザ管理（api.user）

| 項目 | 内容 |
|---|---|
| 版 | v1.3 2026-12-06 |
| Jira | ZPOP-93（サブタスク：[詳細設計] ZPOP-281。G-07 の分）、ZPOP-87（サブタスク：[詳細設計] ZPOP-257。G-01 の分） |
| 状態 | 作成中（G-07・G-01 の分だけ。G-02〜G-06・I-01 と、画面（S-14・S-15）は、それぞれの詳細設計の工程で足す） |
| もとにした設計書 | 機能一覧.md v1.3 の4章（F-12・F-13・F-18〜F-20）、API設計.md v1.7 の3.7、画面設計.md v1.12 の11・13・17章、データ設計.md v1.1 の2章・5.1・5.2・5.7 |

## 1. 概要

写したもと：機能一覧.md v1.3 の4章（F-12・F-13）

- F-12 ユーザ一覧：ユーザを探し、編集・削除する入口（総務。権限項目「ユーザを見る」）
- F-13 ユーザ登録/編集/削除：メールアドレス・氏名などを登録する（権限を選べるのは「権限を管理する」を持つ人だけ。8章）。登録すると、パスワード設定用のリンクがSlackのDMで届く（6章）。借りている備品がある人は削除できない。総務は、本人にパスワード設定用のリンクを送り直せる（登録時のリンクの期限が切れたときなど。画面設計18章）（総務。権限項目「ユーザを登録する」「ユーザを編集する」「ユーザを削除する」）

G-07 は、F-18〜F-20（貸出の登録・修正）で、借用者を選ぶ欄に出す候補を返す API（総務。権限項目「貸出・返却を管理する」）。

G-01 は、F-12（ユーザ一覧）で、ユーザを探して一覧にする API（総務。権限項目「ユーザを見る」）。

### 1.1 API一覧

写したもと：API設計.md v1.7 の3.7。このファイルには、詳細設計を書いた API だけを載せる（G-02〜G-06・I-01 は、それぞれの詳細設計の工程で足す）。

| ID | 操作 | URL | 内容 | 権限項目 | 画面 | パッケージ（クラス名の頭） | 詳細設計 |
|---|---|---|---|---|---|---|---|
| G-01 | GET | /api/users | ユーザを探す | USER_VIEW | S-14 | api.user.search.item（UserSearchItem） | [G-01_ユーザを探す.md](G-01_ユーザを探す.md) |
| G-07 | GET | /api/users/options | 借用者を選ぶための候補（ID・氏名・メールアドレスだけ）を、氏名かメールアドレスで探す | LOAN_MANAGE | S-08、S-10のダイアログ | api.user.search.itemlist（UserSearchItemList） | [G-07_借用者の候補を探す.md](G-07_借用者の候補を探す.md) |

### 1.2 画面一覧

なし（G-07・G-01 は API だけ。S-14・S-15 は、画面の詳細設計の工程で足す。G-07 を使う S-08・S-10 のダイアログは、equipment.management の画面の詳細設計で書く）

### 1.3 業務のルール

写したもと：データ設計.md v1.1 の2章・5.1・5.7、画面設計.md v1.12 の2.1・11・17章、API設計.md v1.7 の3.7

| No. | ルール | 写したもと |
|---|---|---|
| R-1 | 論理削除。deleted_at（削除した日時）に値が入っている行は「削除済み」とみなす。一覧・検索では出さない。 | データ設計 2章（論理削除）、CLAUDE.md 5章の Java の書き方（一覧・検索で削除済みを出さない） |
| R-2 | 貸出を登録・修正するときの借用者は、登録されているユーザ（削除されていない人）から、氏名かメールアドレスで探して選ぶ。 | 画面設計 11章 |
| R-3 | メールアドレスは、保存するときに小文字にそろえる。探すときは、大文字・小文字を区別しない。 | データ設計 5.1・2章 |
| R-4 | 借用者の候補を探す G-07 は、「貸出・返却を管理する」（LOAN_MANAGE）を持つ人だけが呼べる。返すのは、ID・氏名・メールアドレスだけ。 | API設計 3.7 |
| R-5 | ユーザを探す G-01 は、「ユーザを見る」（USER_VIEW）を持つ人だけが呼べる。氏名・メールアドレス・権限・「ロック中だけ」で探し、氏名の順に50件ずつ返す。 | API設計 3.7、画面設計 17章 |
| R-6 | ロックは、時間がたっても自動では解けない。ロック中＝users.locked_at に日時が入っている。 | 画面設計 2.1 の1・2、データ設計 5.1 |
| R-7 | 借りている備品＝返却日が空で、取り消されていない貸出履歴。ユーザ一覧には、その数を出す。 | データ設計 5.7、画面設計 17章 |

G-07 で使うのは R-1〜R-4。G-01 で使うのは R-1・R-3・R-5〜R-7。ほかのユーザの API（G-02〜G-06）で使うルールは、それぞれの詳細設計の工程で足す。

### 1.4 定期実行

なし

## 2. クラス・ファイル構成

パッケージの頭の `jp.co.highjunk.equipment` は省いて書く。名前の付け方は CLAUDE.md 5章の命名規則。G-07・G-01（Server）の分を書く。

### 2.1 Server

API ごとのパッケージ（api.user の下。その中を controller・service・model に分ける。業務チェックがないので validator は作らない。CLAUDE.md 4.1）

| パッケージ | クラス・ファイル | 役割 | 使う API |
|---|---|---|---|
| api.user.search.item.controller | UserSearchItemController | G-01 の入口。`@PreAuthorize("hasAuthority('USER_VIEW')")`。keyword・roleId・locked・page を RestInDto で確かめ、ServiceInDto を作る | G-01 |
| 〃 | UserSearchItemRestInDto | 画面から受け取る keyword・roleId・locked・page と、形式のチェック（`of`） | G-01 |
| api.user.search.item.service | UserSearchItemService（interface）・UserSearchItemServiceImpl | G-01 の業務の処理（`@Service`。`@Transactional` は付けない。読むだけ。SQL は、ユーザの数・ユーザ・権限・貸出履歴の4回） | G-01 |
| 〃 | UserSearchItemServiceInDto | G-01 で Service に渡す値（keyword・roleId・lockedOnly・page） | G-01 |
| api.user.search.item.model | UserSearchItemRestOutDto | G-01 で返す、ページ分けの形（items・page・size・totalCount・totalPages）と、ユーザ1件（Item：id・userCode・name・email・roleName・loanCount・locked） | G-01 |
| （テスト）api.user.search.item | UserSearchItemApiTest | G-01 のテスト | G-01 |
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
| dao.mapper.custom | UserCustomMapper に `countBySearch`・`selectBySearch` を足す | 条件に合う、削除されていないユーザの数と、このページのユーザ（最大50件）を読む（自動で作れない理由は G-01 の7章） | G-01 |
| dao.entity.custom | UserSearchCondition（新しく作る。roleId・lockedOnly・keywordPattern・limit・offset） | 上の2つの SQL に渡す探す条件の入れ物（テーブルの1行ではないため） | G-01 |
| dao.mapper | RoleMapper・LoanMapper（MyBatis Generator が作ったもの。Example の条件で読むだけ） | 権限の名前（`andIdIn`）と、借りている備品の貸出履歴（`andUserIdIn`・`andReturnedOnIsNull`・`andDeletedAtIsNull`）を、ページの分だけ1回で読む | G-01 |

足す共通部品（common）・チェック用アノテーション：G-01・G-07 は、keyword の LIKE の特別な文字を打ち消す部品を、common.text から使う（G-01 の12章の No.5。部品は `common.text.LikeEscaper` としてマージ済み。G-07 も同じ部品を使う（G-07 の12章 No.5）。C-01 の `escapeLike` を直す範囲は、C-01 側の作業で2人が決める）。それ以外はなし

### 2.2 Client

なし（G-07・G-01 は API だけ。G-07 を呼ぶ借用者の選択欄は、S-08・S-10 のダイアログの詳細設計の工程で、G-01 を呼ぶ S-14 は、画面の詳細設計の工程で書く）

### 2.3 足す Enum（common.constant）

なし

### 2.4 使う共通部品

| 部品 | 使い方 |
|---|---|
| common.error.ApiResponse | 成功の返す値を ok で包む（API設計 2.4 の形） |
| common.error.BusinessRuleException・ApiMessages | keyword が100文字を超えたとき、page が 1 より小さいときの 400（errors なし） |
| common.security（SecurityConfig・LoginRefreshFilter） | ログインしていなければ 401。Controller の `@PreAuthorize`（G-07 は `hasAuthority('LOAN_MANAGE')`、G-01 は `hasAuthority('USER_VIEW')`）が、権限がなければ 403 を返す |
| common.constant.PermissionCode | USER_VIEW（G-01 の権限項目。すでにある） |
| common.text.LikeEscaper（LIKE の特別な文字を打ち消す部品。マージ済み） | G-01・G-07 が、keyword の `%`・`_`・`!` をふつうの文字にするために使う（G-07 の12章 No.5、G-01 の12章 No.5） |

## 3. ほかのまとまりへの影響

| No. | 種類 | 内容 | 相手（まとまり・部品） | 対応 |
|---|---|---|---|---|
| 1 | dao（共有）に足す | `UserCustomMapper` に `selectOptionsByKeyword` を足し、`dao.entity.custom.UserOption` を作る | dao（もう1人と共有。UserCustomMapper は A-01・A-04・A-06・A-07・C-01 が使っている） | 実装の MR で足す。足すだけで、すでにあるメソッドは変えない。実装の前に、もう1人に伝える（CLAUDE.md 9章。G-07 の12章の No.6） |
| 2 | 同じ形にそろえる | keyword の扱い（前後の空白を取り除く・小文字・LIKE の特別な文字を打ち消す）を、C-01 と同じにする | equipment.management（C-01） | C-01 は、この作業では変えない（`escapeLike` を直す範囲は、C-01 側の作業で決める）。G-07・G-01 は書き写さず、common.text の `LikeEscaper` を使う（G-07 の12章の No.5。下の No.7） |
| 3 | 同じテーブルを読む | users を読む | api.auth・equipment.management など | 読むだけなので、対応なし。users の列を変えるときは、ここも見直す |
| 4 | この API を使う画面 | S-08 の貸出の登録ダイアログ、S-10 の貸出の修正ダイアログが、G-07 の返す値（G-07 の3章の形）で借用者を選ぶ。20件を超えるときは、画面は keyword で絞る作りにする | equipment.management の画面（S-08・S-10。これから作る） | 返す値の形・件数を変えるときは、使っている画面も直す |
| 5 | 同じファイルを2人が作るかもしれない | G-02〜G-06・I-01 の詳細設計も、この `user/user.md` に足す。ほかの人が先に `user.md` を作ってマージする場合もある | api.user の担当者 | 先にマージされたほうが `user.md` を作り、あとの人は取り込んで、自分の API の行と、もとにした設計書・1.1 の表・変更履歴を足す。ぶつかったら人が手で直す |
| 6 | Flyway・Enum | 変更なし | ― | 対応なし |
| 7 | common に足す（先に出す別の作業） | LIKE の特別な文字（`%`・`_`・`!`）を打ち消す部品を、common.text に足す。C-01・G-07・G-01 の3つの API が使うため（java.md 5章「2つ以上の API で使う処理は common に1つだけ」）。詳細設計 common.md にも、その部品の章を足す | common（Server・Client の共通部品）と 詳細設計/common.md。C-01（`escapeLike`）、G-07（12章 No.5） | 2人で相談し、その変更だけの小さな作業にして、**先に main に入れる**（CLAUDE.md 9章）。G-01 の実装は、その作業がマージされてから始める。部品の名前・形、C-01・G-07 を直す範囲は、その作業で決める（G-01 の12章 No.5） |
| 8 | dao（共有）に足す | `UserCustomMapper` に `countBySearch`・`selectBySearch` を足し、`dao.entity.custom.UserSearchCondition` を作る | dao（もう1人と共有。UserCustomMapper は A-01・A-04・A-06・A-07・C-01 が使っている。G-07 も同じファイルに `selectOptionsByKeyword` を足す） | 実装の MR で足す。足すだけで、すでにあるメソッドは変えない。実装の前に、もう1人に伝える（CLAUDE.md 9章。G-01 の12章の No.6） |
| 9 | この API を使う画面 | S-14 が、G-01 の返す値（G-01 の3章の形）でユーザ一覧を出す。権限の絞り込みの選択肢は、H-01（権限の一覧）から読む | S-14（これから作る）、H-01 | 返す値の形・件数を変えるときは、使っている画面も直す |
| 10 | users に列を足した | users に `user_code`（表示用のユーザID）と `user_code_active`（UNIQUE 用の生成列）を足した（データ設計 v1.1。ZPOP-447・448）。G-01 は userCode を返す。G-07 は返さない（借用者の選択欄は、氏名・メールアドレスで選ぶ） | テーブル.md・Flyway（共有。ZPOP-448）、G-03・G-02・G-04 | G-01 は、この版で直した。G-03（登録で userCode を受け取り、重複を確かめる）・G-02（userCode は変えられない）・CSV 取込 I-01 の詳細設計の工程で書く |

## 4. 設計書にない判断

なし（G-07 の判断は、[G-07_借用者の候補を探す.md](G-07_借用者の候補を探す.md) の12章、G-01 の判断は、[G-01_ユーザを探す.md](G-01_ユーザを探す.md) の12章）

## 変更履歴

| 版 | 日付 | 内容 |
|---|---|---|
| v1.0 | 2026-12-06 | 初版（ZPOP-281。G-07 の分） |
| v1.1 | 2026-12-06 | G-01 の分を足した（ZPOP-87）。1.1・1.2・1.3（R-5〜R-7）・2.1・2.2・2.4・3章（No.2・6〜9）・4章 |
| v1.2 | 2026-12-06 | G-07 が `LikeEscaper` を使う形に直した（ZPOP-281 の設計の修正。2.1の足す共通部品、2.4、3章 No.2） |
| v1.3 | 2026-12-06 | ユーザIDの追加（ZPOP-447・448）に合わせた。G-01 の items に userCode を足した（2.1）。写したもとの版を最新に直した。3章に No.10（users に列を足した影響）を足した。G-03・G-02 の詳細設計で、userCode の扱い（登録のときだけ入力、変更不可、重複チェック）を書く |
