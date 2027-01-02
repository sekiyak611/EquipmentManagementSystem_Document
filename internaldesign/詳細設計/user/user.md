# 詳細設計：ユーザ管理（api.user）

| 項目 | 内容 |
|---|---|
| 版 | v1.15 2027-01-03 |
| Jira | ZPOP-93（サブタスク：[詳細設計] ZPOP-281。G-07 の分）、ZPOP-87（サブタスク：[詳細設計] ZPOP-257。G-01 の分）、ZPOP-89（サブタスク：[詳細設計] ZPOP-265。G-03 の分）、ZPOP-88（サブタスク：[詳細設計] ZPOP-261。G-02 の分）、ZPOP-92（サブタスク：[詳細設計] ZPOP-277。G-06 の分）、ZPOP-100（サブタスク：[詳細設計] ZPOP-309。I-01 の分）、ZPOP-120（サブタスク：[詳細設計] ZPOP-389。S-18 の分）、ZPOP-91（サブタスク：[詳細設計] ZPOP-273。G-05 の分）、ZPOP-90（サブタスク：[詳細設計] ZPOP-269。G-04 の分）、ZPOP-116（サブタスク：[詳細設計] ZPOP-373。S-14 の分）、ZPOP-117（サブタスク：[詳細設計] ZPOP-377。S-15 の分） |
| 状態 | 作成中（G-07・G-01・G-02・G-03・G-04・G-05・G-06・I-01・S-14・S-15・S-18 の分） |
| もとにした設計書 | 機能一覧.md v1.4 の4章（F-12・F-13・F-18〜F-20）・6章・8章、API設計.md v1.8 の2.3・2.4・3.7、画面設計.md v1.14 の9・11・13・17・18章、データ設計.md v1.1 の2章・5.1・5.2・5.7・5.8。G-06 は、画面設計 v1.17 の9章の⑧・18章、インターフェース仕様書.md v1.5 の3章、データ設計 v1.2 の5.8。I-01 は、API設計 v1.11 の3.9・4.9、画面設計 v1.18 の21章、データ設計 v1.2 の5.1・5.2、機能一覧 v1.4 の F-16。S-18 は、画面設計 v1.19 の21章、画面一覧 v1.5 の2章・4章・7章、API設計 v1.11 の3.9・4.9。G-05 は、API設計 v1.14 の2.7・3.7、画面設計 v1.24 の17章、データ設計 v1.2 の5.9、機能一覧 v1.7 の8章。G-04 は、API設計 v1.14 の2.7・3.7、画面設計 v1.26 の18章、データ設計 v1.2 の5.1・5.8・5.9、機能一覧 v1.7 の8章。S-14 は、画面設計 v1.26 の1章・17章・22章、画面一覧 v1.5 の2章・4章・7章、画面レイアウト v1.8（案）の S-14、API設計 v1.14 の2.3〜2.5・3.7・3.8。S-15 は、画面設計 v1.26 の1章・12章・18章・22章、画面一覧 v1.5 の2章・4章・7章、画面レイアウト v1.8（案）の S-15、機能一覧 v1.7 の8章、API設計 v1.14 の2.3・2.4・2.7・3.7・3.8、メッセージ一覧 v2.14 の S-15 |

## 1. 概要

写したもと：機能一覧.md v1.3 の4章（F-12・F-13）

- F-12 ユーザ一覧：ユーザを探し、編集・削除する入口（総務。権限項目「ユーザを見る」）
- F-13 ユーザ登録/編集/削除：メールアドレス・氏名などを登録する（権限を選べるのは「権限を管理する」を持つ人だけ。8章）。登録すると、パスワード設定用のリンクがSlackのDMで届く（6章）。借りている備品がある人は削除できない。総務は、本人にパスワード設定用のリンクを送り直せる（登録時のリンクの期限が切れたときなど。画面設計18章）（総務。権限項目「ユーザを登録する」「ユーザを編集する」「ユーザを削除する」）

G-07 は、F-18〜F-20（貸出の登録・修正）で、借用者を選ぶ欄に出す候補を返す API（総務。権限項目「貸出・返却を管理する」）。

G-01 は、F-12（ユーザ一覧）で、ユーザを探して一覧にする API（総務。権限項目「ユーザを見る」）。

G-04 は、F-13 の「ユーザの編集」の API（総務。権限項目「ユーザを編集する」。権限を変えるには「権限を管理する」も）。

G-05 は、F-13 の「ユーザの削除」の API（総務。権限項目「ユーザを削除する」）。

G-06 は、F-13 の「パスワード設定用のリンクの送り直し」の API（総務。権限項目「ユーザを編集する」）。

I-01 は、F-16（移行）の、今のExcelのユーザを CSV でまとめて登録する API（総務。権限項目「ユーザを登録する」）。パスワード設定用のリンクは送らない。

### 1.1 API一覧

写したもと：API設計.md v1.8 の3.7（I-01 の行は v1.11 の3.9）。このファイルには、詳細設計を書いた API だけを載せる。

| ID | 操作 | URL | 内容 | 権限項目 | 画面 | パッケージ（クラス名の頭） | 詳細設計 |
|---|---|---|---|---|---|---|---|
| G-01 | GET | /api/users | ユーザを探す | USER_VIEW | S-14 | api.user.search.item（UserSearchItem） | [G-01_ユーザを探す.md](G-01_ユーザを探す.md) |
| G-02 | GET | /api/users/{ユーザのID} | ユーザ1人を返す（id・userCode・name・email・roleId・version） | USER_VIEW、USER_UPDATE のどちらか | S-15（編集） | api.user.search.itemdetails（UserSearchItemDetails） | [G-02_ユーザ1人を返す.md](G-02_ユーザ1人を返す.md) |
| G-03 | POST | /api/users | ユーザを登録する（ユーザID userCode・氏名・メールアドレス・権限を受け取る）。パスワード設定用のリンクをDMで送る | USER_CREATE（権限 roleId を入れるときは PERMISSION_MANAGE も） | S-15 | api.user.entry.item（UserEntryItem） | [G-03_ユーザを登録する.md](G-03_ユーザを登録する.md) |
| G-04 | PUT | /api/users/{ユーザのID} | ユーザを変える。権限（roleId）を変えるには PERMISSION_MANAGE も要る | USER_UPDATE | S-15 | api.user.update.item（UserUpdateItem） | [G-04_ユーザを変える.md](G-04_ユーザを変える.md) |
| G-05 | DELETE | /api/users/{ユーザのID} | ユーザを削除する | USER_DELETE | S-14 | api.user.delete.item（UserDeleteItem） | [G-05_ユーザを削除する.md](G-05_ユーザを削除する.md) |
| G-06 | POST | /api/users/{ユーザのID}/password-link | パスワード設定用のリンクを送り直す | USER_UPDATE | S-15 | api.user.update.itempassword（UserUpdateItemPassword） | [G-06_パスワード設定用のリンクを送り直す.md](G-06_パスワード設定用のリンクを送り直す.md) |
| G-07 | GET | /api/users/options | 借用者を選ぶための候補（ID・氏名・メールアドレスだけ）を、氏名かメールアドレスで探す | LOAN_MANAGE | S-08、S-10のダイアログ | api.user.search.itemlist（UserSearchItemList） | [G-07_借用者の候補を探す.md](G-07_借用者の候補を探す.md) |
| I-01 | POST | /api/imports/users | ユーザのCSVを取り込む | USER_CREATE | S-18 | api.user.importer.item（UserImporterItem） | [I-01_ユーザのCSV取り込み.md](I-01_ユーザのCSV取り込み.md) |

### 1.2 画面一覧

写したもと：画面一覧.md v1.5 の2章。このファイルには、詳細設計を書いた画面だけを載せる（G-07 を使う S-08・S-10 のダイアログは、equipment.management の画面の詳細設計で書く）

| ID | 名前 | URL | 使う人 | スマートフォン優先 | 詳細設計 |
|---|---|---|---|---|---|
| S-14 | ユーザ一覧 | /users | 総務（ユーザを見る） | いいえ | [S-14_ユーザ一覧.md](S-14_ユーザ一覧.md) |
| S-15 | ユーザ登録・編集 | /users/new、/users/{id}/edit | 総務（登録：ユーザを登録する、編集：ユーザを編集する） | いいえ | [S-15_ユーザ登録・編集.md](S-15_ユーザ登録・編集.md) |
| S-18 | ユーザの一括登録（移行） | /users/import | 総務（ユーザを登録する） | いいえ | [S-18_ユーザの一括登録.md](S-18_ユーザの一括登録.md) |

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
| R-8 | ユーザID（userCode）は、半角の英数字（A〜Z・a〜z・0〜9）30文字まで。大文字・小文字を区別する。削除されていないユーザと重ならない（削除済みのユーザのユーザIDは使い直せる）。登録のときだけ入力でき、登録したあとは変えられない。 | データ設計 5.1、画面設計 18章、機能一覧 F-13 |
| R-9 | メールアドレスは、削除されていないユーザと重ならない（削除済みのユーザのアドレスは使い直せる）。 | データ設計 5.1、画面設計 18章 |
| R-10 | ユーザには権限を1つだけ付ける。権限を選べるのは「権限を管理する」（PERMISSION_MANAGE）を持つ人だけ。持たない人が登録すると、一般社員（roles.is_default が true の権限）が付く。 | 機能一覧 8章の2・5・6、権限の対応表（S-15） |
| R-11 | 登録したユーザは、まだパスワードがない。登録のとき、パスワード設定用のリンク（用途 REGISTER。有効期限3日）を作り、SlackのDMで送る。 | データ設計 5.1・5.8、機能一覧 6章の10、画面設計 9章の② |
| R-12 | DMを送れなくても、登録は取り消さない。送れなかったことは、画面に知らせる（送り直しは G-06）。 | 画面設計 18章 |
| R-13 | ユーザ1人を返す G-02 は、「ユーザを見る」（USER_VIEW）か「ユーザを編集する」（USER_UPDATE）のどちらかを持つ人が呼べる（S-15 の編集を開ける人が、中の読み込みで 403 にならないように）。返すのは、id・userCode・name・email・roleId・version だけ。 | API設計 3.7（v1.5 の履歴）、画面設計 18章 |
| R-14 | パスワード設定用のリンクの送り直し（G-06）：「ユーザを編集する」（USER_UPDATE）を持つ人が、削除されていないユーザに送る。前のリンクは無効になる。今のパスワードは、本人が新しいパスワードを決めるまで変わらない。DM は、総務が送ったときの文（用途 RESEND。30分） | 画面設計 18章・9章の⑧ |
| R-15 | ユーザの一括登録（I-01）：1行でもエラーがあれば、何も登録しない。「権限を管理する」を持たない人の取り込みは、全員が一般社員。DM は送らず、パスワード設定用のリンクも作らない | 画面設計 21.1、機能一覧 F-16 |
| R-16 | 自分自身は削除できない | 画面設計 17章 |
| R-17 | 借りている備品（R-7）がある人は削除できない | 機能一覧 F-13、画面設計 17章 |
| R-18 | 削除すると「権限を管理する」（PERMISSION_MANAGE）を持つユーザが0人になるときは、削除できない | 機能一覧 8章の4、画面設計 17章 |
| R-19 | ユーザの権限を変えて、「権限を管理する」（PERMISSION_MANAGE）を持つユーザが0人になるときは、保存できない | 機能一覧 8章の4、画面設計 v1.26 の18章 |
| R-20 | 相手が、操作する人にない権限項目を持つときは、メールアドレスを変えられない。PERMISSION_MANAGE を持つ人は、だれのでも変えられる | G-04 の12章 No.6（人が決めた。設計書にない） |
| R-21 | メールアドレスを変えたら、そのユーザの使っていないパスワード設定用のリンクを無効にし、前のアドレスの「ログインしたまま」の行を消す | G-04 の12章 No.5・7 |

G-07 で使うのは R-1〜R-4。G-01 で使うのは R-1・R-3・R-5〜R-7。G-02 で使うのは R-1・R-3（保存してある小文字のメールアドレスをそのまま返す）・R-13。G-03 で使うのは R-1・R-3・R-8〜R-12。G-05 で使うのは R-1・R-7・R-16〜R-18。G-06 で使うのは R-1・R-14。I-01 で使うのは R-1・R-3・R-8〜R-10・R-15（R-11・R-12 は使わない）。G-04 で使うのは R-1・R-3・R-8〜R-10・R-19〜R-21。

### 1.4 定期実行

なし

## 2. クラス・ファイル構成

パッケージの頭の `jp.co.highjunk.equipment` は省いて書く。名前の付け方は CLAUDE.md 5章の命名規則。G-07・G-01・G-02・G-03・G-05・G-06・I-01（Server）の分を書く。I-01 は、api.user.importer.item の中を controller・service・validator・model に分ける。

### 2.1 Server

API ごとのパッケージ（api.user の下。その中を controller・service・model に分ける。G-07・G-01 は業務チェックがないので validator は作らない。validator を作るのは G-03 と I-01。CLAUDE.md 4.1）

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
| api.user.entry.item.controller | UserEntryItemController | G-03 の入口。`@PreAuthorize`（USER_CREATE。roleId が入っているときは PERMISSION_MANAGE も）。RestInDto・ログインしている人・PERMISSION_MANAGE を持つかから ServiceInDto を作る。201 で返す | G-03 |
| 〃 | UserEntryItemRestInDto | 画面から受け取る userCode・name・email・roleId と、形式のチェック・直し（空白・メールアドレスの小文字） | G-03 |
| api.user.entry.item.service | UserEntryItemService（interface）・UserEntryItemServiceImpl | G-03 の業務の処理の流れ（`@Service`。`@Transactional` は付けない。書き込みが確定してから DM を送るため） | G-03 |
| 〃 | UserEntryItemRegistrar・UserEntryItemRegistered | 重なりの確かめ（ServiceInDtoChecker）・roleId の必須の確かめ（Validator）・付ける権限の行を押さえる（FOR SHARE。ZPOP-471）・users の追加・パスワード設定用のリンクの作成（`@Transactional`。A-04 の AuthPasswordResetRequestsLinkIssuer と同じ作り）。Registered は、作った User と IssuedPasswordLink を返す入れ物 | G-03 |
| 〃 | UserEntryItemNotifier | パスワード設定用のリンクを、本人に Slack の DM（画面設計 9章の②）で送る。結果（SENT か）を返す | G-03 |
| 〃 | UserEntryItemServiceInDto | G-03 で Service に渡す値（userCode・name・email・roleId・roleManager・loginUserId） | G-03 |
| api.user.entry.item.validator | UserEntryItemValidator・UserEntryItemValidatorDto | 権限を選ぶ人は roleId が要る、のチェック（`validateError`） | G-03 |
| api.user.entry.item.model | UserEntryItemRestOutDto | G-03 で返す、登録したユーザ（id・userCode・name・dmSent） | G-03 |
| （テスト）api.user.entry.item | UserEntryItemApiTest | G-03 のテスト | G-03 |
| api.user.search.itemdetails.controller | UserSearchItemDetailsController | G-02 の入口。`@PreAuthorize("hasAnyAuthority('USER_VIEW', 'USER_UPDATE')")`。パスの id から ServiceInDto を作る | G-02 |
| api.user.search.itemdetails.service | UserSearchItemDetailsService（interface）・UserSearchItemDetailsServiceImpl | G-02 の業務の処理（`@Service`。`@Transactional(readOnly = true)`。ServiceInDto のチェックの中に入るため。SQL は、チェックの1回と、読み込みの1回） | G-02 |
| 〃 | UserSearchItemDetailsServiceInDto | G-02 で Service に渡す値（id。`@UserExists`） | G-02 |
| api.user.search.itemdetails.model | UserSearchItemDetailsRestOutDto | G-02 で返す、ユーザ1人（id・userCode・name・email・roleId・version） | G-02 |
| （テスト）api.user.search.itemdetails | UserSearchItemDetailsApiTest | G-02 のテスト | G-02 |
| api.user.update.item.controller | UserUpdateItemController・UserUpdateItemRestInDto | G-04 の入口。`@PreAuthorize`（USER_UPDATE。roleId が入っているときは PERMISSION_MANAGE も）。パスの id・RestInDto・ログインしている人から ServiceInDto を作る | G-04 |
| api.user.update.item.service | UserUpdateItemService（interface）・UserUpdateItemServiceImpl・UserUpdateItemServiceInDto | G-04 の業務の処理（`@Service`。`@Transactional(isolation = Isolation.READ_COMMITTED)`。順番の行とユーザの行を押さえて、確かめ、書き換える。メールアドレスが変われば、リンクを無効にし、「ログインしたまま」の行を消す） | G-04 |
| api.user.update.item.validator | UserUpdateItemValidator・UserUpdateItemValidatorDto | 権限を選ぶ人は roleId が要る、のチェック | G-04 |
| api.user.update.item.model | UserUpdateItemRestOutDto | G-04 で返す値（id・userCode・name・email・roleId・version） | G-04 |
| （テスト）api.user.update.item | UserUpdateItemApiTest・UserUpdateItemLockTest | G-04 のテスト | G-04 |
| api.user.delete.item.controller | UserDeleteItemController | G-05 の入口。`@PreAuthorize("hasAuthority('USER_DELETE')")`。パスの id とログインしている人から ServiceInDto を作る | G-05 |
| api.user.delete.item.service | UserDeleteItemService（interface）・UserDeleteItemServiceImpl | G-05 の業務の処理（`@Service`。`@Transactional(isolation = Isolation.READ_COMMITTED)`。順番の行とユーザの行を押さえて、確かめ、論理削除し、「ログインしたまま」の行を消す） | G-05 |
| 〃 | UserDeleteItemServiceInDto | G-05 で Service に渡す値（id（`@UserExists`）・loginUserId。クラスに `@UserDeletable`） | G-05 |
| （テスト）api.user.delete.item | UserDeleteItemApiTest・UserDeleteItemLockTest | G-05 のテスト | G-05 |
| api.user.update.itempassword.controller | UserUpdateItemPasswordController | G-06 の入口。`@PreAuthorize("hasAuthority('USER_UPDATE')")`。パスの id とログインしている人から ServiceInDto を作る | G-06 |
| api.user.update.itempassword.service | UserUpdateItemPasswordService（interface）・UserUpdateItemPasswordServiceImpl | G-06 の業務の処理の流れ（`@Service`。`@Transactional` は付けない。書き込みが確定してから DM を送るため） | G-06 |
| 〃 | UserUpdateItemPasswordNotifier | パスワード設定用のリンクを、本人に Slack の DM（画面設計 9章の⑧）で送る。結果（送れたか）を返す | G-06 |
| 〃 | UserUpdateItemPasswordLinkRegistrar・UserUpdateItemPasswordIssued | users の行を押さえて、ユーザを確かめ、リンクを作る（`@Transactional`）。Issued は、読んだ User と作った IssuedPasswordLink を返す入れ物 | G-06 |
| 〃 | UserUpdateItemPasswordServiceInDto | G-06 で Service に渡す値（id（`@UserExists`）・loginUserId） | G-06 |
| api.user.update.itempassword.model | UserUpdateItemPasswordRestOutDto | G-06 で返す値（dmSent） | G-06 |
| （テスト）api.user.update.itempassword | UserUpdateItemPasswordApiTest・UserUpdateItemPasswordLockTest | G-06 のテスト | G-06 |
| api.user.importer.item.controller | UserImporterItemController・UserImporterItemRestInDto | I-01 の入口。`@PreAuthorize("hasAuthority('USER_CREATE')")`。ファイルのチェック（`@CsvFile`） | I-01 |
| api.user.importer.item.service | UserImporterItemService（interface）・UserImporterItemServiceImpl・UserImporterItemServiceInDto | CSV を読み、権限の行を押さえ、チェックして、users に足す（`@Transactional`） | I-01 |
| api.user.importer.item.validator | UserImporterItemValidator・UserImporterItemValidatorDto | 行ごとのチェック | I-01 |
| api.user.importer.item.model | UserImporterItemRestOutDto | I-01 で返す値（createdCount） | I-01 |
| （テスト）api.user.importer.item | UserImporterItemApiTest・UserImporterItemLockTest | I-01 のテスト | I-01 |

使う dao（MyBatis Generator が作ったものは使わない。手で書くものを足す）

| パッケージ | クラス・ファイル | 使い方 | 使う API |
|---|---|---|---|
| dao.mapper.custom | UserCustomMapper（XML は src/main/resources/jp/co/highjunk/equipment/dao/mapper/custom/UserCustomMapper.xml）に `selectOptionsByKeyword` を足す | 氏名かメールアドレスで、削除されていないユーザを最大20件読む（自動で作れない理由は G-07 の7章） | G-07 |
| dao.entity.custom | UserOption（新しく作る。id・name・email） | 上の SQL の結果の形（テーブルの1行ではないため） | G-07 |
| dao.mapper.custom | UserCustomMapper に `countBySearch`・`selectBySearch` を足す | 条件に合う、削除されていないユーザの数と、このページのユーザ（最大50件）を読む（自動で作れない理由は G-01 の7章） | G-01 |
| dao.entity.custom | UserSearchCondition（新しく作る。roleId・lockedOnly・keywordPattern・limit・offset） | 上の2つの SQL に渡す探す条件の入れ物（テーブルの1行ではないため） | G-01 |
| dao.mapper | RoleMapper・LoanMapper（MyBatis Generator が作ったもの。Example の条件で読むだけ） | 権限の名前（`andIdIn`）と、借りている備品の貸出履歴（`andUserIdIn`・`andReturnedOnIsNull`・`andDeletedAtIsNull`）を、ページの分だけ1回で読む | G-01 |
| dao.criteria | UserCriteria に `existsByUserCode`・`insert`、RoleCriteria に `findDefault` を足す（criteria.md v1.10） | 重なり（ユーザID）の確かめ、users の追加、一般社員の権限（is_default）の読み込み。`UserMapper#insertSelective`・`countByExample`、`RoleMapper#selectByExample` を使う（ここまでは、手で書く Mapper を使わない。手で書く分は次の行）。**user_code が UserMapper・User に入っていること（ZPOP-449）が前提** | G-03 |
| dao.criteria・dao.mapper.custom | RoleCriteria に `findIdByIdForShare`、RoleCustomMapper に `selectIdForShare` を足す（criteria.md v1.17。ZPOP-471） | users に付ける権限の行を、足し終わるまで押さえる（FOR SHARE）。RoleCustomMapper は H-04 の実装で作るので、そのマージが前提 | G-03 |
| dao.criteria | UserCriteria に `existsById` を足す（criteria.md v1.11） | ユーザがいて削除されていないかの確かめ（`@UserExists`）。`UserMapper#countByExample` を使う（手で書く Mapper は足さない）。`findById` は今あるもの。**user_code が UserMapper・User に入っていること（ZPOP-449）が前提** | G-02 |
| dao.criteria | UserCriteria に `listByUserCodes`・`listByEmails` を足す（criteria.md v1.22） | 取り込むユーザID・メールアドレスのうち、使われているものをまとめて読む。`UserMapper#selectByExample` を使う（手で書く Mapper は足さない） | I-01 |
| dao.criteria | UserCriteria に `markDeleted`、PersistentLoginCriteria に `listByUsername`・`deleteBySeriesIn` を足す（criteria.md v1.30） | 論理削除と、削除するユーザの「ログインしたまま」の行の読み込み・削除。MyBatis Generator が作った Mapper を使う（手で書く Mapper は足さない） | G-05 |
| dao.criteria | UserCriteria に `updateProfileByIdAndVersion` を足す（criteria.md v1.32） | 氏名・メールアドレス・権限の書き換え。`UserMapper#updateByExampleSelective` を使う（手で書く Mapper は足さない） | G-04 |

足す共通部品（common）・チェック用アノテーション：G-02 は、common.validation に `UserExists`（中身は `UserExistsCheck`。`UserCriteria#existsById`。G-04〜G-06 も使う予定。G-02 の12章 No.2）を足す（G-03 の3クラスと同じ、先に出す小さな別の作業。3章 No.16）。G-03 は、common.validation に `UserCodeNotDuplicated`（中身は `UserCodeNotDuplicatedCheck`。`UserCriteria#existsByUserCode`）・`UserEmailNotDuplicated`（`UserEmailNotDuplicatedCheck`。`UserCriteria#findByEmail`）と、同時に登録されて重複禁止に当たった例外を入力欄のエラーに変える `UserChecks` を足す（G-03 の12章の No.8。G-04 の email の重なりも使う予定）。**common の追加なので、2人で相談し、その変更だけの小さな作業にして、先に main に入れる**（3章 No.12-2。G-03 の12章 No.17）。G-01・G-07 は、keyword の LIKE の特別な文字を打ち消す部品を、common.text から使う（G-01 の12章の No.5。部品は `common.text.LikeEscaper` としてマージ済み。G-07 も同じ部品を使う（G-07 の12章 No.5）。C-01 の `escapeLike` を直す範囲は、C-01 側の作業で2人が決める）。G-05 は、common.validation に `UserDeletable`（中身は `UserDeletableCheck`）と、権限を管理する人を数える `PermissionManagerCounter`（H-04 と共用）を足す（3章 No.31）。G-04 は、common.validation に `UserVersionMatches`・`UserEmailChangeAllowed`・`UserEmailNotDuplicatedExceptSelf`・`UserRoleChangeKeepsPermissionManager` を足し、`PermissionManagerCounter` を使う（3章 No.36）。それ以外はなし。G-06 は、用途 `PasswordLinkPurpose.RESEND` を足し、`PasswordLinkIssuer` の期限の選び方に加える（先に出す小さな別の作業。3章 No.20）。

### 2.2 Client

S-14・S-15・S-18 の分を書く。

| ファイル | 役割 | 使う画面 |
|---|---|---|
| src/features/user/pages/UserListPage.tsx | 画面 | S-14 |
| src/features/user/components/UserSearchForm.tsx・UserTable.tsx・searchConditions.ts | 探す条件の入力欄、一覧の表、探す条件と URL の変換 | S-14 |
| src/features/user/api.ts に `getUsers`・`getRoleOptions`・`deleteUser` を足す | G-01・H-01・G-05 の呼び出し | S-14 |
| src/features/user/types.ts に `UserListItemResponse`・`UserListResponse`・`RoleOptionResponse` を足す | API で受け渡す値の型 | S-14 |
| src/features/user/pages/UserFormPage.tsx | 画面 | S-15 |
| src/features/user/components/UserForm.tsx・userFormValues.ts | 入力欄とボタン、入力の値と入力チェック | S-15 |
| src/features/user/api.ts に `getUser`・`createUser`・`updateUser`・`createPasswordLink` を足す（`getRoleOptions` は S-14 のものを使う） | G-02・G-03・G-04・G-06 の呼び出し | S-15 |
| src/features/user/types.ts に `UserDetailResponse`・`UserCreateRequest`・`UserCreateResponse`・`UserUpdateRequest`・`PasswordLinkResponse` を足し、`RoleOptionResponse` に `isDefault` を足す | API で受け渡す値の型 | S-15 |
| src/features/user/pages/UserImportPage.tsx | 画面 | S-18 |
| src/features/user/components/UserImportResult.tsx | 「結果」の中身 | S-18 |
| src/features/user/api.ts | `createUsersByCsv`（I-01） | S-18 |
| src/features/user/types.ts | `UserImportResponse` | S-18 |

S-18 が使う共通部品のうち、`common/components/csvFile.ts` と `common/components/CsvRowErrorTable.tsx` は、ZPOP-488 で足す（common.md 11.11。3章 No.28）。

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
| common.validation（ServiceInDtoChecker・RoleExists。**足す**：UserCodeNotDuplicated・UserEmailNotDuplicated・UserChecks） | G-03 が、ServiceInDto の重なり・権限が削除済みかの確かめに使う（RoleExists はすでにある。payload を付けないので、入力欄のエラー 400 になる） |
| common.passwordlink.PasswordLinkIssuer（PasswordLinkPurpose.REGISTER） | G-03 が、パスワード設定用のリンクを作る（common.md 3.14） |
| common.slack.SlackSender | G-03 が、DM を送る（common.md 3.13。`@Transactional` の外） |
| common.constant.PermissionCode | G-03 の権限項目 USER_CREATE・PERMISSION_MANAGE（すでにある） |
| common.validation（**足す**：UserExists） | G-02 が、ServiceInDto で、ユーザがいて削除されていないかの確かめに使う（payload：NotFound で 404。G-03 の3クラスと同じ小さな別の作業で足す） |
| common.passwordlink.PasswordLinkIssuer（PasswordLinkPurpose.RESEND。**足す**） | G-06 が、パスワード設定用のリンクを作る（common.md 3.14） |
| common.slack.SlackSender | G-06 が、DM を送る（common.md 3.13。`@Transactional` の外） |
| common.validation.UserExists・ServiceInDtoChecker | G-06 が、ユーザがいて削除されていないかを確かめる（404） |
| common.csv.CsvReader・common.validation.CsvFile | I-01 が、CSV のファイルのチェックと読み込みに使う（common.md 3.25。すでにある） |
| common.text.TextInputs・common.validation.UserChecks・UserCodeNotDuplicated.MESSAGE・UserEmailNotDuplicated.MESSAGE | I-01 が、値の直しと、行のエラーの文に使う（すでにある） |
| common.validation.UserExists・ServiceInDtoChecker。**足す**：UserDeletable・PermissionManagerCounter | G-05 が、ユーザがいて削除されていないかと（404）、削除できるかを確かめる（400） |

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
| 9 | この API を使う画面 | S-14 が、G-01 の返す値（G-01 の3章の形）でユーザ一覧を出す。権限の絞り込みの選択肢は、H-01（権限の一覧）から読む | [S-14](S-14_ユーザ一覧.md)（詳細設計は書いた。これから作る）、H-01 | 返す値の形・件数を変えるときは、使っている画面も直す |
| 10 | users に列を足した | users に `user_code`（表示用のユーザID）と `user_code_active`（UNIQUE 用の生成列）を足した（データ設計 v1.1。ZPOP-447・448）。G-01 は userCode を返す。G-07 は返さない（借用者の選択欄は、氏名・メールアドレスで選ぶ） | テーブル.md・Flyway（共有。ZPOP-448）、G-03・G-02・G-04 | G-01 は、v1.3 で直した。G-03 は、v1.4 で書いた（登録で userCode を受け取り、重複を確かめる。下の No.11・12）。G-02 は、v1.5 で書いた（userCode を返す。No.18）。CSV 取込 I-01 の詳細設計の工程で書く |
| 11 | 実装の前提（先にマージする別の作業） | G-03 の実装（ZPOP-266）と G-02 の実装（ZPOP-262）は、users の `user_code`・`user_code_active` が、Flyway と MyBatis Generator の作ったもの（User・UserMapper・UserExample）に入っていることが前提。今の Server の release/main にはない（ZPOP-449。未着手）。G-01 の items の userCode も同じ前提（G-02 は No.18） | Flyway（V1）・dao（MyBatis Generator の作り直し。2人で相談。ZPOP-449）、実装タスク一覧.md | ZPOP-449 を先にマージする。実装タスク一覧.md の ZPOP-89・ZPOP-87 の「先にやるタスク」に足すかは、人が決める（G-03 の12章 No.12。G-02 の12章 No.7）。ZPOP-88 の「先にやるタスク」にも同じ（人が決める） |
| 12 | dao（共有）に足す | `UserCriteria` に `existsByUserCode`・`insert`、`RoleCriteria` に `findDefault` を足す（criteria.md v1.10） | dao.criteria（もう1人と共有） | 実装の MR で足す。足すだけで、すでにあるメソッドは変えない。実装の前に、もう1人に伝える（CLAUDE.md 9章。G-03 の12章 No.11） |
| 12-2 | common に足す（先に出す別の作業） | common.validation に `UserCodeNotDuplicated`・`UserEmailNotDuplicated`（中身の `…Check` も）・`UserChecks` を足す（2.1）。G-04 の email の重なり・同時登録の入力欄のエラーへの変え方も、同じ部品を使う予定 | common.validation（もう1人と共有） | 2人で相談し、その変更だけの小さな作業にして、**先に main に入れる**（CLAUDE.md 9章・java.md 5章）。G-03 の実装は、その作業がマージされてから始める（G-03 の12章 No.17） |
| 13 | この API を使う画面 | S-15（登録）が、G-03 の返す値（G-03 の3章の形：id・userCode・name・dmSent）で完了メッセージを出し分ける。権限を選べない人（PERMISSION_MANAGE がない人）の画面は、roleId を送らない | S-15（これから作る） | 返す値の形を変えるときは、使っている画面も直す |
| 14 | ほかの API と同じルール | 権限（roleId）を変えるには PERMISSION_MANAGE も要る（G-03 は roleId を入れたら 403。G-04 は API設計 3.7）。メールアドレスの重なり・同時登録の入力欄のエラーへの変え方は、G-04 と同じ部品（`UserChecks`）を使う | G-04（これから設計する） | G-04 の詳細設計で、G-03 と食い違わないようにする |
| 15 | 行を押さえる順番（デッドロックを許さない。common.md 3.23） | G-03 は、users に付ける権限の行を FOR SHARE で押さえてから足す（ZPOP-471）。roles を書き換える H-04・H-05 は、**roles の行を先に押さえてから、users を読む**（「その権限を使っている人がいるか」の読みなど）。順番は H-04・H-05 の8章に書いた。common.md 3.23 の表に roles の行を足すことも提案（G-03 の12章 No.19）。G-03 の8章に、組み合わせごとの理由を書いた | role（H-04・H-05）、common.md（共有） | H-04・H-05 の詳細設計で、この順に書く。common.md の表の変更は、2人で相談して、別の小さな作業で行う |
| 16 | common に足す（先に出す別の作業） | common.validation に `UserExists`（中身の `UserExistsCheck`。`UserCriteria#existsById`）を足す（2.1）。G-04〜G-06 でも使う予定 | common.validation（もう1人と共有） | G-03 の `UserCodeNotDuplicated` などの3クラス（No.12-2）と同じ、小さな別の作業にして、**先に main に入れる**（CLAUDE.md 9章・java.md 5章）。G-02 の実装は、その作業がマージされてから始める（G-02 の12章 No.2） |
| 17 | dao.criteria に足す | `UserCriteria` に `existsById` を足す（criteria.md v1.11） | dao.criteria（もう1人と共有） | 実装の MR で足す。足すだけで、すでにあるメソッドの条件は変えない（CLAUDE.md 9章）。MR を出すときに、もう1人に伝える |
| 18 | この API を使う画面・実装の前提 | S-15（編集）が、G-02 の返す値（G-02 の3章の形：id・userCode・name・email・roleId・version）を入力欄に入れ、version を G-04 に送り返す。G-02 の実装（ZPOP-262）は、users の `user_code` が User・UserMapper に入っていること（ZPOP-449）が前提 | S-15（これから作る）、G-04、ZPOP-449 | 返す値の形が変わるときは、S-15 の詳細設計と合わせる（G-02 の12章 No.1・7） |
| 19 | ZPOP-471 の直し（dao に足す・取り込む順） | `RoleCriteria#findIdByIdForShare`・`RoleCustomMapper#selectIdForShare` を足す。G-03 の直しのコードは、H-05 の実装より先に main に入れる（H-05 の8章） | dao（もう1人と共有）、api.role（H-05） | 足すことは、もう1人に伝える（CLAUDE.md 9章） |
| 20 | common を変える（先に出す別の作業） | `common.constant.PasswordLinkPurpose` に `RESEND` を足し（すでにある Enum の変更）、`PasswordLinkIssuer` の期限の選び方に加える（`reset-validity`）。common.md は、RESEND と「⑧」に合わせて、1章の Enum の表・3.13 の「①〜⑦」・3.14（用途の説明、クラス表、有効期限、テスト用の API）・3.23 の users → password_tokens の行・9章のテストの表を直す。Server は、Enum の説明と PasswordLinkIssuerApiTest（RESEND の期限）も直す | common と 詳細設計/common.md（もう1人と共有） | 実装の前に、もう1人に相談して、この作業だけの小さな MR を先に main に入れる（CLAUDE.md 9章） |
| 21 | 画面を直す | S-03 の見出しを、用途が RESEND のときも「パスワードの設定」にする（画面の型 `PasswordLinkPurpose`、テストの道具 `tests/support/passwordLink.ts`、`tests/auth/password-set.spec.ts` にも足す） | Client の features/auth（S-03） | 画面設計・S-03 の詳細設計は直した。コードは、G-06 の実装とあわせて、小さな MR で直す |
| 22 | この API を使う画面 | S-15（編集）の「パスワード設定のリンクを送る」が、`dmSent` で文を出し分ける（画面設計 18章）。押す前の確認の窓の文は、設計書にない | S-15 | S-15 の詳細設計で決めた（S-15 の10章 No.2） |
| 23 | ほかの API の作り | G-04・G-05 は、users の行を先に押さえる作りにする（G-06 の8章の組み合わせの前提）。G-04 でメールアドレスを変えてから G-06 で送ると、リンクは新しいアドレスの人に届く | G-04・G-05（これから設計する） | G-05 は、ユーザの行を先に押さえる作りにした（G-05 の8章）。G-04 は、G-04 の詳細設計で確かめる |
| 24 | common に足す（先に出す別の作業） | errormessage.properties に E00100〜E00103、ApiMessages に一括登録の行のエラーの全体の文（E00104）を足し、CsvErrorException に文を渡せるようにする（I-01 の13章） | common・resources（もう1人と共有） | 2人で相談し、その変更だけの小さな作業にして、先に main に入れる（CLAUDE.md 9章） |
| 25 | dao.criteria に足す | `UserCriteria` に `listByUserCodes`・`listByEmails` を足す（criteria.md v1.22） | dao.criteria（もう1人と共有） | 実装の MR で足す。足すだけで、もう1人に伝える |
| 26 | 行を押さえる順番 | I-01 は、すべての権限の行を FOR UPDATE で押さえる（順番の行を最初に）。そのあいだ、G-03・H-03・H-04・H-05 は待つ。H-03 は、最初に順番の行を押さえるように直す。G-03 の8章の「I-01 は権限の行を FOR UPDATE しないこと」とは違う（理由は I-01 の8章）。G-03 の8章の「G-03 と H-03 は、権限の行を使わないので待ち合わない」も古くなった（H-03 v1.3 で、順番の行を FOR SHARE で押さえる。共有ロックどうしは待たないが、間に FOR UPDATE を待つ処理があると、後ろに並ぶ） | G-03、api.role（H-03・H-04・H-05） | H-03 の設計は直した。コードは I-01 の実装の前に直す。G-03 の2つの文は、次に G-03 を直すときに合わせる |
| 27 | この API を使う画面 | S-18 は、行のエラーを、行番号と理由で出す（管理番号の列はない） | S-18 | S-18 の詳細設計（3章・9章）に書いた |
| 28 | common に足す（先に出す別の作業） | S-11 の中の「送る前のファイルの確かめ」と「エラーの一覧の表」を、`common/components` の `csvFile.ts`・`CsvRowErrorTable.tsx` に移し、S-11 もこれを使うように直す（S-18・S-20・S-21 でも使う。S-18 の2.2） | Client の common（もう1人と共有）、equipment.management（S-11）、common.md | S-18 の実装の前に、もう1人に相談して、この作業だけの小さな MR を先に main に入れる（CLAUDE.md 9章）。common.md の章と、S-11 の詳細設計の2.2も、その作業で直す |
| 29 | 2人で共有するファイルに足す | `routes.tsx` に `users/import`、`menuItems.ts` に「ユーザの一括登録（移行）」（権限一覧の後ろ）、`tests/page-map.txt` に S-18 の行を足す | Client の共有ファイル | 1行ずつ足すだけ（CLAUDE.md 9章） |
| 30 | dao.criteria に足す | `UserCriteria` に `markDeleted`、`PersistentLoginCriteria` に `listByUsername`・`deleteBySeriesIn` を足す（criteria.md v1.30） | dao.criteria（もう1人と共有） | 実装の MR で足す。足すだけで、すでにあるメソッドは変えない。もう1人に伝える |
| 31 | common に足す（先に出す別の作業） | common.validation に `UserDeletable`（中身の `UserDeletableCheck`）と `PermissionManagerCounter`（権限を管理する人の数え方。H-04 の `PermissionManagerRemainsCheck` もこれを使うように直す）を、errormessage.properties に E00062〜E00064 を足す | common.validation・resources（もう1人と共有） | 2人で相談し、その変更だけの小さな作業にして、**先に main に入れる**（CLAUDE.md 9章） |
| 32 | 貸出を足す API の直し（障害 ZPOP-497） | ユーザの削除があると、削除と同時の貸出の登録や借用者の変更（D-02）で、削除済みの人の貸出ができる。D-02 は、削除されたユーザの貸出履歴を、貸出中に戻せる | equipment.mine（B-02）、equipment.management（C-07・I-03・D-02） | ZPOP-498 の詳細設計で決めた（借用者の行を共有ロックで押さえる。各 API の8章、management.md の3章 No.31）。**G-05 の実装より先に、ZPOP-499 の直しを main に入れる** |
| 33 | この API を使う画面 | S-14 が、確認のダイアログを出してから G-05 を呼び、完了の文の氏名は一覧の行から出す。画面一覧.md の「削除の確認」の文（「本当に削除しますか」）と、画面設計 17章のダイアログの文は違う | [S-14](S-14_ユーザ一覧.md) | S-14 の詳細設計で、画面設計 17章の文に決めた（S-14 の10章 No.1。2027-01-03） |
| 34 | 行を押さえる順番（共有の表） | G-05 は、順番の行（roles）→ users → persistent_logins の順に押さえる | common.md 3.23（共有） | 表に足すのは、2人で相談してから（role.md 3章の No.15）。この作業では変えない |
| 35 | ほかの API の作り（「ログインしたまま」） | G-05 は、削除するときの今のメールアドレスの行だけを消す。G-04 がメールアドレスを変えたときに古いアドレスの行が残ると、G-05 の12章 No.4 の自動ログインが起こりうる（common.md 3.17 の判断 No.5） | G-04（これから設計する） | G-04 の詳細設計で、古いアドレスの行の扱いを決める |
| 36 | common に足す（先に出す別の作業） | common.validation に `UserVersionMatches`・`UserEmailChangeAllowed`・`UserEmailNotDuplicatedExceptSelf`・`UserRoleChangeKeepsPermissionManager`（中身の `…Check` も）を、errormessage.properties に E00069 を足す。`PermissionManagerCounter`（No.31）も使う | common.validation・resources（もう1人と共有） | 2人で相談し、その変更だけの小さな作業にして、**先に main に入れる**（CLAUDE.md 9章） |
| 37 | dao.criteria に足す | `UserCriteria` に `updateProfileByIdAndVersion` を足す（criteria.md v1.32） | dao.criteria（もう1人と共有） | 実装の MR で足す。足すだけで、もう1人に伝える |
| 38 | この API を使う画面 | S-15（編集）が、G-02 で受け取った version を G-04 に送り返し、返す値の name で「保存しました（山田太郎）」を出す。権限を選べない人の画面は、roleId を送らない。「権限を管理する」がない人が、自分にない権限項目を持つ人のメールアドレスを変えて保存すると 403 | S-15 | S-15 の詳細設計で決めた：赤の帯でサーバーの文を出し、画面はそのまま（S-15 の10章 No.14） |
| 39 | 決まったこと | No.23 の「G-04 はユーザの行を先に押さえる」と、No.35 の「古いアドレスの行の扱い」は、G-04 の8章・12章 No.7 で決めた。ほかの資料の「G-04 はこれから設計する」の書き方は、その資料を次に直すときに合わせる | G-03・G-05・G-06・H-04 の詳細設計 | 対応なし |
| 40 | common.md とログの文を直す（先に出す別の作業） | common.md の3.23の順番の表に、G-04 の順（順番の行 → users → password_tokens → persistent_logins）を、5章のチェック用アノテーションの一覧に、No.36 の4つを足す。リンクを無効にする場面が増えるので、`PasswordLinkVerifier` のログの理由「より新しいリンクがある」も合わせる | common.md・common（もう1人と共有） | No.36 と同じ相談で、どの作業で直すかを決める（CLAUDE.md 9章） |
| 41 | 2人で共有するファイルに足す（S-14） | `routes.tsx` に `users`、`menuItems.ts` に「ユーザ一覧」（権限一覧の前）、`tests/page-map.txt` に S-14 の行を足す | Client の共有ファイル | 1行ずつ足すだけ（CLAUDE.md 9章） |
| 42 | H-01 の返す値に足す（S-15） | H-01（権限の一覧）に `isDefault` を足す（H-01 の v1.1）。実装は、S-15 の実装（ZPOP-378）で Server を直す | role の H-01、S-14・S-16 | 画面の動きは変わらない。Server の `RoleSearchItemApiTest` の `fields`（返す項目が4つと確かめている）を5つに直し、H-01 を使う S-14・S-16 の画面のテストも動かす |
| 43 | S-14 の直し（S-15） | S-14 から S-15 に移るときに `state: { fromList: true }` を付ける（S-14 の v1.1） | user の S-14 | S-15 の実装で直す |
| 44 | 2人で共有するファイルに足す（S-15） | `routes.tsx` に `users/new`・`users/:id/edit`、`tests/page-map.txt` に S-15 の行を足し、S-14 の行にテストを1つ足す | Client の共有ファイル | 1行ずつ足すだけ。もう1人に伝える |
| 45 | 実装の前提（S-15） | 編集の保存は G-04 を使う。G-04 の実装（ZPOP-270）がマージされるまで、画面は作れても、本物の Server では保存を確かめられない | api.user.update.item | 実装を始める前に、G-04 の進み具合を確かめる |
| 46 | 同じ決まりの写し（S-15） | メールアドレスの形の確かめを、features/auth/validation.ts と同じ決まりで userFormValues.ts に書く | auth の画面 | common に移すのは、別の作業（2人で相談する） |

## 4. 設計書にない判断

なし（I-01 の判断は、[I-01_ユーザのCSV取り込み.md](I-01_ユーザのCSV取り込み.md) の12章、G-07 の判断は、[G-07_借用者の候補を探す.md](G-07_借用者の候補を探す.md) の12章、G-01 の判断は、[G-01_ユーザを探す.md](G-01_ユーザを探す.md) の12章、G-03 の判断は、[G-03_ユーザを登録する.md](G-03_ユーザを登録する.md) の12章、G-02 の判断は、[G-02_ユーザ1人を返す.md](G-02_ユーザ1人を返す.md) の12章、G-04 の判断は、[G-04_ユーザを変える.md](G-04_ユーザを変える.md) の12章、G-05 の判断は、[G-05_ユーザを削除する.md](G-05_ユーザを削除する.md) の12章、G-06 の判断は、[G-06_パスワード設定用のリンクを送り直す.md](G-06_パスワード設定用のリンクを送り直す.md) の12章）

## 変更履歴

| 版 | 日付 | 内容 |
|---|---|---|
| v1.0 | 2026-12-06 | 初版（ZPOP-281。G-07 の分） |
| v1.1 | 2026-12-06 | G-01 の分を足した（ZPOP-87）。1.1・1.2・1.3（R-5〜R-7）・2.1・2.2・2.4・3章（No.2・6〜9）・4章 |
| v1.2 | 2026-12-06 | G-07 が `LikeEscaper` を使う形に直した（ZPOP-281 の設計の修正。2.1の足す共通部品、2.4、3章 No.2） |
| v1.3 | 2026-12-06 | ユーザIDの追加（ZPOP-447・448）に合わせた。G-01 の items に userCode を足した（2.1）。写したもとの版を最新に直した。3章に No.10（users に列を足した影響）を足した。G-03・G-02 の詳細設計で、userCode の扱い（登録のときだけ入力、変更不可、重複チェック）を書く |
| v1.4 | 2026-12-19 | G-03 の分を足した（ZPOP-89。ZPOP-265）。1.1・1.2・1.3（R-8〜R-12）・2.1・2.2・2.4・3章（No.10 の直しと No.11〜15）・4章。もとにした設計書の版を、機能一覧 v1.4 に直した |
| v1.5 | 2026-12-19 | G-02 の分を足した（ZPOP-88。ZPOP-261）。1.1・1.2・1.3（R-13）・2.1・2.2・2.4・3章（No.10・11 の直しと No.16〜18）・4章 |
| v1.6 | 2026-12-25 | ZPOP-471（ZPOP-472）：G-03 の直しに合わせて、dao に足すものと、3章の No.15 を直した |
| v1.7 | 2026-12-25 | G-06 の分を足した（ZPOP-92。ZPOP-277）。1章・1.1・1.2・1.3（R-14）・2.1・2.2・2.4・3章（No.20〜23）・4章。v1.6 と3章の No.19 は、先に出した G-03 の直しの MR の分 |
| v1.8 | 2027-01-01 | I-01 の分を足した（ZPOP-100。ZPOP-309）。1章・1.1・1.3（R-15）・2.1・2.4・3章（No.24〜27）・4章 |
| v1.9 | 2027-01-01 | ZPOP-389：S-18（ユーザの一括登録）の画面の詳細設計を足した（1.2、2.2、3章の No.27〜29） |
| v1.10 | 2027-01-01 | ZPOP-488：2.2 に、共通の2つの部品の章（common.md 11.11）を書いた |
| v1.11 | 2027-01-02 | G-05 の分を足した（ZPOP-91。ZPOP-273）。1章・1.1・1.3（R-16〜R-18）・2.1・2.4・3章（No.23 の直しと No.30〜34）・4章 |
| v1.12 | 2027-01-02 | ZPOP-498（障害 ZPOP-497）：3章の No.32 を、決まった直し方に書き換えた |
| v1.13 | 2027-01-02 | G-04 の分を足した（ZPOP-90。ZPOP-269）。1章・1.1・1.3（R-19〜R-21）・2.1・2.4・3章（No.36〜39）・4章 |
| v1.14 | 2027-01-03 | S-14（ユーザ一覧）の画面の詳細設計を足した（ZPOP-116。ZPOP-373）。1.2、2.2、3章の No.41。S-14 の判断は S-14 の10章 |
| v1.15 | 2027-01-03 | S-15（ユーザ登録・編集）の画面の詳細設計を足した（ZPOP-117。ZPOP-377）。1.2、2.2、3章の No.42〜46。S-15 の判断は S-15 の10章 |
