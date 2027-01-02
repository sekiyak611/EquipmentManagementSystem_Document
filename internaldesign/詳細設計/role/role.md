# 詳細設計：権限管理（api.role）

| 項目 | 内容 |
|---|---|
| 版 | v1.15 2027-01-03 |
| Jira | ZPOP-94（H-01）、ZPOP-95（H-02）、ZPOP-96（H-03）、ZPOP-97（H-04）、ZPOP-98（H-05）、ZPOP-99（H-06）、ZPOP-118（S-16）、ZPOP-119（S-17） |
| 状態 | 作成中（H-01・H-02・H-03・H-04・H-05・H-06・S-16・S-17 の分だけ。ほかの API・画面は、それぞれの詳細設計の工程で足す） |
| もとにした設計書 | 機能一覧.md v1.2 の4章（F-14・F-15）・8章、API設計.md v1.5 の3.8、データ設計.md v1.0 の2章・5.2〜5.4、権限の対応表.md v1.1 の6章。H-01・S-16 の分は、API設計.md v1.8 の3.8、画面一覧.md v1.5 の2章・4章・7章、画面設計.md v1.15 の19章、データ設計.md v1.1 の2章・5章。H-03 の分は、API設計.md v1.8 の2.3・2.4・3.8、画面設計.md v1.16 の20章、データ設計.md v1.1 の2章・5.2〜5.4、機能一覧.md v1.4 の4章・8章。H-04 の分は、H-03 の分と同じものと、API設計.md v1.8 の2.7、データ設計.md v1.1 の5.1、メッセージ一覧.md v2.4 の S-17。H-05 の分は、H-04 の分と同じ。S-17 の分は、画面設計.md v1.17 の20章、画面一覧.md v1.5 の2章・4章・7章、画面レイアウト.md v1.4、API設計.md v1.10 の3.8、メッセージ一覧.md v2.5 |

## 1. 概要

写したもと：機能一覧.md v1.2 の4章（F-14・F-15）

- F-14 権限一覧：権限と、それぞれに含まれる権限項目を見る（総務。権限項目「権限を見る」）
- F-15 権限登録/編集/削除：権限項目にチェックを付けて、権限を作る・変える・消す。ルールは8章（総務。権限項目「権限を管理する」）

### 1.1 API一覧

写したもと：API設計.md v1.5 の3.8。このファイルには、詳細設計を書いた API だけを載せる。H-01・H-03・H-04・H-05 の行は API設計.md v1.8 の3.8 から写した。

| ID | 操作 | URL | 内容 | 権限項目 | 画面 | パッケージ（クラス名の頭） | 詳細設計 |
|---|---|---|---|---|---|---|---|
| H-01 | GET | /api/roles | 権限の一覧（含む権限項目・人数つき） | PERMISSION_VIEW、USER_VIEW、USER_CREATE、USER_UPDATE のどれか | S-16、S-15の選択、S-14の絞り込み | api.role.search.item（RoleSearchItem） | [H-01_権限一覧.md](H-01_権限一覧.md) |
| H-02 | GET | /api/roles/{権限のID} | 権限1つを返す | PERMISSION_VIEW、PERMISSION_MANAGE のどちらか | S-17（編集） | api.role.search.itemdetails（RoleSearchItemDetails） | [H-02_権限1つを返す.md](H-02_権限1つを返す.md) |
| H-03 | POST | /api/roles | 権限を作る | PERMISSION_MANAGE | S-17 | api.role.entry.item（RoleEntryItem） | [H-03_権限を作る.md](H-03_権限を作る.md) |
| H-04 | PUT | /api/roles/{権限のID} | 権限を変える | PERMISSION_MANAGE | S-17 | api.role.update.item（RoleUpdateItem） | [H-04_権限を変える.md](H-04_権限を変える.md) |
| H-05 | DELETE | /api/roles/{権限のID} | 権限を消す | PERMISSION_MANAGE | S-17 | api.role.delete.item（RoleDeleteItem） | [H-05_権限を消す.md](H-05_権限を消す.md) |
| H-06 | GET | /api/permissions | 権限項目の一覧（18件） | PERMISSION_VIEW、PERMISSION_MANAGE のどちらか | S-17 | api.role.search.itemlist（RoleSearchItemList） | [H-06_権限項目の一覧.md](H-06_権限項目の一覧.md) |

### 1.2 画面一覧

写したもと：画面一覧.md v1.5 の2章

| ID | 名前 | URL | 使う人 | スマートフォン優先 | 詳細設計 |
|---|---|---|---|---|---|
| S-16 | 権限一覧 | /roles | 総務（権限を見る） | いいえ | [S-16_権限一覧.md](S-16_権限一覧.md) |
| S-17 | 権限登録・編集 | /roles/new、/roles/{権限のID}/edit | 総務（権限を管理する） | いいえ | [S-17_権限登録・編集.md](S-17_権限登録・編集.md) |

### 1.3 業務のルール

写したもと：機能一覧.md v1.2 の8章、データ設計.md v1.0 の2章、API設計.md v1.5 の3.8（権限の対応表.md v1.1 の6章は、確認待ちの案なので、写したもとにしない）

| No. | ルール | 写したもと |
|---|---|---|
| R-1 | 権限項目の一覧はプログラムで決めておき、画面からは増やせない。プログラムが「この操作をしてよいか」を確かめるときに使う名前のため、項目を増やすにはプログラムの修正が要る。 | 機能一覧 8章の1 |
| R-2 | ユーザには権限を1つだけ割り当てる。 | 機能一覧 8章の2 |
| R-3 | ユーザに割り当てられている権限は削除できない。 | 機能一覧 8章の3 |
| R-4 | 「権限を管理する」を持つユーザが0人になる変更はできない（だれも権限を直せなくなるのを防ぐ）。 | 機能一覧 8章の4 |
| R-5 | ユーザの権限を選べる・変えられるのは、「権限を管理する」を持つ人だけ。「ユーザを編集する」だけの人が、自分の権限を上げられないようにするため。 | 機能一覧 8章の5 |
| R-6 | 「権限を管理する」を持たない人がユーザを登録すると、一般社員の権限が付く。そのため、一般社員の権限は削除できない。 | 機能一覧 8章の6 |
| R-7 | 権限の変更は、その権限を持つ人の次の操作から効く（ログインし直さなくてよい。60日間ログインしたままの人がいるため）。 | 機能一覧 8章の7 |
| R-8 | 論理削除。deleted_at（削除した日時）に値が入っている行は「削除済み」とみなす。 | データ設計 2章 |
| R-9 | 権限を1つ読む API（H-02）と、権限項目の一覧の API（H-06）は、PERMISSION_VIEW か PERMISSION_MANAGE のどちらかを持っていれば呼べる（S-17 を開ける人が、中の読み込みで 403 にならないように） | API設計 3.8 |
| R-10 | 権限の名前は30文字まで。ほかの権限（削除されていないもの）と重ならない。権限項目は1つ以上。 | 画面設計 v1.16 の20章 |

H-01 で使うのは R-7（毎回読み直す）・R-8、と 10章の権限（API設計 3.8。H-01 の5章 No.4）。H-02 で使うのは R-1（返すコードは18個の権限項目のどれか）・R-7（権限のデータは、毎回読み直す。H-02 は覚えておかない）・R-8・R-9。H-06 で使うのは R-1（返すのは最初に入れた18件）・R-9。H-03 で使うのは R-1（選べるのは18個の権限項目）・R-8（削除済みの権限の名前は使い直せる）・R-10。H-04 で使うのは R-1・R-4（0人になる変更はできない）・R-7（次の操作から効く）・R-8・R-10。H-05 で使うのは R-3（使っている人がいる権限は消せない）・R-4・R-6（一般社員の権限は消せない）・R-8。

### 1.4 定期実行

なし

## 2. クラス・ファイル構成

パッケージの頭の `jp.co.highjunk.equipment` は省いて書く。名前の付け方は CLAUDE.md 5章の命名規則。H-01・H-02・H-03・H-04・H-05・H-06（Server）の分を書く。

### 2.1 Server

API ごとのパッケージ（api.role の下。その中を controller・service・model に分ける。業務チェックがないので validator は作らない。受け取る本文がない API（H-01・H-02・H-05・H-06）は RestInDto を作らない。CLAUDE.md 4.1）

| パッケージ | クラス・ファイル | 役割 | 使う API |
|---|---|---|---|
| api.role.search.item.controller | RoleSearchItemController | H-01 の入口 | H-01 |
| api.role.search.item.service | RoleSearchItemService（interface）・RoleSearchItemServiceImpl | H-01 の業務の処理（`@Service`。`@Transactional(readOnly = true)` を付ける。受け取る値がないので ServiceInDto は作らない） | H-01 |
| api.role.search.item.model | RoleSearchItemRestOutDto（id・name・isDefault・permissions・userCount。中に入れ子のクラス PermissionItem：code・name） | H-01 で返す、権限1件 | H-01 |
| （テスト）api.role.search.item | RoleSearchItemApiTest | H-01 のテスト | H-01 |
| api.role.search.itemdetails.controller | RoleSearchItemDetailsController | H-02 の入口。パスの id から ServiceInDto を作る | H-02 |
| api.role.search.itemdetails.service | RoleSearchItemDetailsService（interface）・RoleSearchItemDetailsServiceImpl | H-02 の業務の処理（`@Service`。`@Transactional(readOnly = true)` を付ける） | H-02 |
| 〃 | RoleSearchItemDetailsServiceInDto | H-02 で Service に渡す値（id）と、権限があるかのチェック | H-02 |
| api.role.search.itemdetails.model | RoleSearchItemDetailsRestOutDto | H-02 で返す、権限1つ | H-02 |
| （テスト）api.role.search.itemdetails | RoleSearchItemDetailsApiTest | H-02 のテスト | H-02 |
| api.role.entry.item.controller | RoleEntryItemController・RoleEntryItemRestInDto | H-03 の入口。受け取った値を直して形式を確かめ、ServiceInDto を作る | H-03 |
| api.role.entry.item.service | RoleEntryItemService（interface）・RoleEntryItemServiceImpl | H-03 の業務の処理（`@Service`。`@Transactional` を付ける） | H-03 |
| 〃 | RoleEntryItemServiceInDto | H-03 で Service に渡す値と、名前が重ならないかのチェック | H-03 |
| api.role.entry.item.model | RoleEntryItemRestOutDto（中に入れ子のクラス PermissionItem：code・name） | H-03 で返す、作った権限 | H-03 |
| （テスト）api.role.entry.item | RoleEntryItemApiTest | H-03 のテスト | H-03 |
| api.role.update.item.controller | RoleUpdateItemController・RoleUpdateItemRestInDto | H-04 の入口。受け取った値を直して形式を確かめ、ServiceInDto を作る | H-04 |
| api.role.update.item.service | RoleUpdateItemService（interface）・RoleUpdateItemServiceImpl | H-04 の業務の処理（`@Service`。`@Transactional`（READ_COMMITTED）を付ける） | H-04 |
| 〃 | RoleUpdateItemServiceInDto | H-04 で Service に渡す値と、ある・version・名前・0人にならないかのチェック | H-04 |
| api.role.update.item.model | RoleUpdateItemRestOutDto | H-04 で返す、変えた権限 | H-04 |
| （テスト）api.role.update.item | RoleUpdateItemApiTest・RoleUpdateItemLockTest | H-04 のテスト | H-04 |
| api.role.delete.item.controller | RoleDeleteItemController | H-05 の入口。パスの id から ServiceInDto を作る | H-05 |
| api.role.delete.item.service | RoleDeleteItemService（interface）・RoleDeleteItemServiceImpl | H-05 の業務の処理（`@Service`。`@Transactional`（READ_COMMITTED）を付ける） | H-05 |
| 〃 | RoleDeleteItemServiceInDto | H-05 で Service に渡す値（id）と、ある・一般社員でない・使っている人がいないかのチェック | H-05 |
| （テスト）api.role.delete.item | RoleDeleteItemApiTest・RoleDeleteItemLockTest | H-05 のテスト | H-05 |
| api.role.search.itemlist.controller | RoleSearchItemListController | H-06 の入口 | H-06 |
| api.role.search.itemlist.service | RoleSearchItemListService（interface）・RoleSearchItemListServiceImpl | H-06 の業務の処理（`@Service`。受け取る値がないので ServiceInDto は作らない。`@Transactional` は付けない） | H-06 |
| api.role.search.itemlist.model | RoleSearchItemListRestOutDto | H-06 で返す、権限項目1件（code・name・group） | H-06 |
| （テスト）api.role.search.itemlist | RoleSearchItemListApiTest | H-06 のテスト | H-06 |

使う dao（作らない。MyBatis Generator が作ったもの）

| パッケージ | クラス・ファイル | 使い方 | 使う API |
|---|---|---|---|
| dao.mapper | RoleMapper（XML は src/main/resources/jp/co/highjunk/equipment/dao/mapper/） | roles を読む | H-01、H-02 |
| dao.mapper | RolePermissionMapper | role_permissions を読む | H-01、H-02 |
| dao.mapper | PermissionMapper | permissions を読む（H-01・H-02 は名前・並び順のため。H-06 は一覧そのもの）。ServiceImpl は直接使わず、PermissionCriteria の中で使う | H-01、H-02、H-06 |
| dao.criteria | PermissionCriteria | ServiceImpl が、権限項目を読むために呼ぶ。H-02 は `listByCodesOrdered`（コードで絞って並び順で）、H-06 は `listAllOrdered`（全件を並び順で。ZPOP-306 で足した。criteria.md 4.6） | H-01、H-02、H-06 |
| dao.entity | Role、RoleExample、RolePermission、RolePermissionExample、Permission、PermissionExample | テーブルの1行の形と、取得の条件 | H-01、H-02、H-06 |

H-05 で dao に足すもの（手で書くもの。実装の前に、もう1人に伝える。3章の No.16）

| パッケージ | クラス・ファイル | 役割 | 使う API |
|---|---|---|---|
| dao.criteria | RoleCriteria（足す：`markDeleted`）、UserCriteria（足す：`countByRoleId`） | RoleDeleteItemServiceImpl と、チェック用アノテーションが呼ぶ（criteria.md）。H-04 の実装で足す RoleCustomMapper・`findIdByIdForUpdate`・`findById` も使うので、H-04 の実装のマージが前提 | H-05 |

H-04 で dao に足すもの（手で書くもの。実装の前に、もう1人に伝える。3章の No.14）

| パッケージ | クラス・ファイル | 役割 | 使う API |
|---|---|---|---|
| dao.criteria | RoleCriteria（足す：`findById`・`findIdByIdForUpdate`・`updateByIdAndVersion`）、RolePermissionCriteria（足す：`listRoleIdsByPermissionCode`・`deleteByRoleIdAndCodes`） | RoleUpdateItemServiceImpl と、チェック用アノテーションが呼ぶ（criteria.md） | H-04 |
| dao.mapper.custom | RoleCustomMapper（新しく作る：`selectIdForUpdate`。XML は src/main/resources/jp/co/highjunk/equipment/dao/mapper/custom/） | 権限の行を押さえる（FOR UPDATE は、MyBatis Generator の Mapper では書けないため） | H-04 |

H-03 で dao に足すもの（手で書くもの。実装の前に、もう1人に伝える。3章の No.11）

| パッケージ | クラス・ファイル | 役割 | 使う API |
|---|---|---|---|
| dao.criteria | RoleCriteria（足す：`existsByName`・`insert`）、RolePermissionCriteria（足す：`insertAll`）、PermissionCriteria（使う：`listByCodesOrdered`） | RoleEntryItemServiceImpl と、チェック用アノテーションが呼ぶ（criteria.md） | H-03。2027-01-01 から、RoleCriteria の `findDefault`・`findIdByIdForShare` も使う |
| dao.mapper.custom | RolePermissionCustomMapper（新しく作る：`insertList`。XML は src/main/resources/jp/co/highjunk/equipment/dao/mapper/custom/） | 権限項目をまとめて足す（複数行の INSERT は、MyBatis Generator の Mapper では書けないため） | H-03 |

H-01 で dao に足すもの（手で書くもの。実装の前に、もう1人に伝える。3章の No.6）

| パッケージ | クラス・ファイル | 役割 | 使う API |
|---|---|---|---|
| dao.criteria | RoleCriteria（足す：`listAllOrdered`）、RolePermissionCriteria（足す：`listByRoleIds`）、UserCriteria（足す：`countGroupByRoleId`）、PermissionCriteria（使う：`listAllOrdered`） | RoleSearchItemServiceImpl が呼ぶ（criteria.md） | H-01 |
| dao.mapper.custom | UserCustomMapper（足す：`countGroupByRoleId`。XML は src/main/resources/jp/co/highjunk/equipment/dao/mapper/custom/） | 権限ごとの人数を数える（GROUP BY は Example で書けないため） | H-01 |
| dao.entity.custom | RoleUserCount（足す：roleId・userCount） | 上の結果の1行の形 | H-01 |

足す共通部品（common。足すことは 2026-11-28 に人が決めた。実装の前に、もう1人に伝えて、その部品だけの小さな MR を先に main に入れる。詳細設計 common.md 5章の「今あるチェック用アノテーション」の一覧にも1行足す。CLAUDE.md 9章）

| パッケージ | クラス | 役割 | 使う API |
|---|---|---|---|
| common.validation | RoleExists（中身は RoleExistsCheck） | 削除されていない権限があるか（H-02 は、行を押さえない） | H-02（H-03〜H-05・G-03・G-04 でも使う予定） |

H-03 で足す共通部品（common。足すことは 2026-12-25 に人が決めた。RoleExists と同じ手順で、その部品だけの小さな MR を先に main に入れる。CLAUDE.md 9章）

| パッケージ | クラス | 役割 | 使う API |
|---|---|---|---|
| common.validation | RoleNameNotDuplicated（中身は RoleNameNotDuplicatedCheck）、RoleChecks（重複禁止 uk_roles_name_active の例外を、入力欄 name のエラーに変える） | 削除されていない権限と、名前が重ならないか（`CategoryNameNotDuplicated`・`CategoryChecks` と同じ作り。詳細設計 common.md 5章の一覧にも足す） | H-03（H-04 でも使う予定） |

### 2.2 Client

S-16・S-17 の分を書く。

| ファイル | 役割 | 使う画面 |
|---|---|---|
| src/features/role/pages/RoleListPage.tsx | 画面 | S-16 |
| src/features/role/components/RoleTable.tsx | 一覧の表 | S-16 |
| src/features/role/api.ts | API の呼び出し（getRoles） | S-16 |
| src/features/role/types.ts | API で受け渡す値の型（RoleResponse・RolePermissionResponse） | S-16 |
| src/routes.tsx（1行足す） | URL と画面の対応 | S-16 |
| src/common/components/menuItems.ts（1行足す） | メニュー「権限一覧」 | S-16 |
| tests/role/role-list.spec.ts | 画面のテスト | S-16 |
| tests/page-map.txt（1行足す） | 画面とテストの対応表（CLAUDE.md 6章） | S-16 |
| src/features/role/pages/RoleFormPage.tsx | 画面（登録・編集） | S-17 |
| src/features/role/components/RoleForm.tsx・PermissionCheckboxGroups.tsx・roleFormValues.ts | 入力欄、権限項目のチェック、入力の値の扱い | S-17 |
| src/features/role/api.ts（足す：getPermissions・getRole・createRole・updateRole・deleteRole） | API の呼び出し | S-17 |
| src/features/role/types.ts（足す：PermissionResponse・RoleDetailResponse・RoleCreateRequest・RoleUpdateRequest） | API で受け渡す値の型 | S-17 |
| src/routes.tsx（2行足す） | URL と画面の対応 | S-17 |
| tests/role/role-form.spec.ts | 画面のテスト | S-17 |
| tests/page-map.txt（S-17 の行を足し、role-form.spec.ts と role-list.spec.ts を並べる。S-16 の行にも role-form.spec.ts を足す） | 画面とテストの対応表 | S-17 |

### 2.3 足す Enum（common.constant）

なし（PermissionCode は、すでにある。変えない）

### 2.4 使う共通部品

| 部品 | 使い方 |
|---|---|
| common.error.ApiResponse | 成功の返す値を ok で包む（API設計 2.4 の形） |
| common.security（SecurityConfig・LoginRefreshFilter） | ログインしていなければ 401 を返す。Controller の `@PreAuthorize("hasAnyAuthority('PERMISSION_VIEW', 'PERMISSION_MANAGE')")` が、権限がなければ 403 を返す。H-01 は `@PreAuthorize("hasAnyAuthority('PERMISSION_VIEW', 'USER_VIEW', 'USER_CREATE', 'USER_UPDATE')")` |
| common.validation（ServiceInDtoChecker・ServiceCheckOrder・ServiceErrorType） | ServiceInDto のチェックと、守れないときの 404 への変え方 |
| common.error.NotFoundException | ServiceInDtoChecker が、payload：NotFound の誤りから作る |
| common.validation.BaseServiceInDto・common.text.TextInputs・common.error.FieldErrorException | H-03 で、ServiceInDto の親、名前の前後の空白の取り除き、入力欄のエラーに使う |
| common.constant.PermissionCode | H-03 で、送られた権限項目のコードを確かめる（変えない） |
| common.validation（RoleExists・BaseServiceInDto）、common.error（ErrorMessages・BusinessRuleException・NotFoundException） | H-05 で、権限がある確かめと、人数入りの文、404・400 にするのに使う（変えない） |
| common.validation（RoleExists・RoleNameNotDuplicated・RoleChecks・BaseServiceInDto）、common.error（ConflictException・BusinessRuleException・NotFoundException・FieldErrorException） | H-04 で、権限がある・名前の重なりの確かめと、404・409・400 にするのに使う（変えない） |

H-04 で足す共通部品（common。足すことは 2026-12-25 に人が決めた。その部品だけの小さな MR を先に main に入れる。詳細設計 common.md 5章の一覧にも足す。CLAUDE.md 9章）

| パッケージ | クラス | 役割 | 使う API |
|---|---|---|---|
| common.validation | RoleVersionMatches（中身は RoleVersionMatchesCheck） | 送られた version が、今の権限の version と同じか（`CategoryVersionMatches` と同じ作り） | H-04 |
| common.validation | PermissionManagerRemains（中身は PermissionManagerRemainsCheck） | 「権限を管理する」を持つ人が0人にならないか。人の数え方は、部品 `PermissionManagerCounter`（G-05 と共用）。errormessage.properties に E00074・E00075 も足す | H-04 |

H-05 で足す共通部品（common。足すことは 2026-12-25 にもう1人と相談済み。その部品だけの小さな MR を先に main に入れる。詳細設計 common.md 5章の一覧にも足す。CLAUDE.md 9章）

| パッケージ | クラス | 役割 | 使う API |
|---|---|---|---|
| common.validation | RoleNotDefault（中身は RoleNotDefaultCheck） | 一般社員の権限でないか。errormessage.properties に E00072・E00073 も足す | H-05 |
| common.validation | RoleNotInUse（中身は RoleNotInUseCheck） | その権限を使っている、削除されていないユーザがいないか（いれば、人数入りの文） | H-05 |

## 3. ほかのまとまりへの影響

| No. | 種類 | 内容 | 相手（まとまり・部品） | 対応 |
|---|---|---|---|---|
| 1 | common に足す | common.validation に `@RoleExists`（RoleExistsCheck）を足す | common（もう1人と共有） | 実装の前に、もう1人に伝え、その部品だけの小さな MR を先に main に入れる。詳細設計 common.md 5章の一覧にも1行足し、同じ MR に入れる（CLAUDE.md 9章）。H-03〜H-05・G-03・G-04 も同じ部品を使う |
| 2 | 同じテーブルを読む | role_permissions・roles・permissions を、ログイン中の人の権限項目を作る処理が読んでいる | common.security（LoginUserInfoAssembler。A-03） | 読むだけなので、対応なし。権限項目の持ち方（テーブルの形）を変えるときは、ここも直す |
| 3 | 同じ形にそろえる | 権限項目のコードの並び順（permissions.sort_order）を、H-01（含む権限項目）・H-06（権限項目の一覧）と同じにする | api.role（H-01・H-06） | H-06 は、同じ順にそろえた（H-06 の5章 No.1）。H-01 も、同じ順にそろえた（H-01 の5章 No.2） |
| 4 | この API を使う画面 | S-17（編集）が、H-02 の返す値（H-02 の3章の形）と H-06 の返す値（H-06 の3章の形。code・name・group）をつないで、チェックを付ける。「説明」は name で足りる扱い（H-06 の12章の No.1） | role の画面（S-17） | 返す値の形を変えるときは、使っている画面も直す |
| 5 | Flyway・Enum | 変更なし | ― | 対応なし |
| 6 | dao に足す | UserCustomMapper#countGroupByRoleId と dao.entity.custom.RoleUserCount を足す。UserCriteria（ユーザの担当と共有）にメソッドを1つ足す | dao・dao.criteria（もう1人と共有） | 実装の前に、もう1人に伝える（CLAUDE.md 9章） |
| 7 | この API を使う画面 | S-16・S-14・S-15 が、H-01 の返す値（H-01 の3章の形）を使う | role の S-16、user の S-14・S-15 | 返す値の形を変えるときは、使っている画面も直す |
| 8 | 2人で共有するファイル | routes.tsx と menuItems.ts に1行ずつ足す。menuItems.ts を変えるので、GitHub Actions は tests/common・tests/auth も動かす | routes.tsx・menuItems.ts（もう1人と共有） | 1行足すだけにする（CLAUDE.md 9章） |
| 9 | 同じ数え方 | 割り当てている人数（削除されていないユーザ）は、H-05 の「使っている人がいるため削除できません（N人）」と同じ数え方にする | api.role（H-05） | H-05 の詳細設計で、UserCriteria#countByRoleId を同じ条件にした |
| 10 | common に足す | common.validation に `@RoleNameNotDuplicated` と RoleChecks を足す。errormessage.properties に E00058 を足す（RestInDto の文は、アノテーションに直接書く） | common（もう1人と共有） | 実装の前に、もう1人に伝え、その部品だけの小さな MR を先に main に入れる。詳細設計 common.md 5章の一覧にも足す（CLAUDE.md 9章） |
| 11 | dao に足す | RolePermissionCustomMapper を新しく作る。RoleCriteria・RolePermissionCriteria にメソッドを足す | dao・dao.criteria（もう1人と共有） | 実装の前に、もう1人に伝える（CLAUDE.md 9章） |
| 12 | 権限を書き換える処理との関係 | H-03 は、最初に順番の行（一般社員の権限の行）を FOR SHARE で押さえてから、新しい行を足す（2027-01-01 から。I-01 のため）。H-04・H-05・I-01 とは1つずつ動く | api.role（H-04・H-05）、api.user（I-01） | H-03 の8章。コードは、I-01 の実装の前に直す（実機では未確認） |
| 13 | common に足す | common.validation に `@RoleVersionMatches`・`@PermissionManagerRemains` を足す。errormessage.properties に E00074・E00075 を足す | common（もう1人と共有） | 足すことは 2026-12-25 に人が決めた（もう1人と相談済み）。その部品だけの小さな MR を先に main に入れる。詳細設計 common.md 5章の一覧にも足す（CLAUDE.md 9章） |
| 14 | dao に足す | RoleCustomMapper を新しく作る。RoleCriteria・RolePermissionCriteria にメソッドを足す | dao・dao.criteria（もう1人と共有） | 実装の前に、もう1人に伝える（CLAUDE.md 9章） |
| 15 | 同じ行を最初に押さえる | 「権限を管理できる人」の数に関わる処理は、最初に一般社員の権限の行を FOR UPDATE で押さえ、READ_COMMITTED で数える。その行より前に、数える・確かめる SELECT を出さない（H-04 の8章） | api.role（H-05）、api.user（G-04・G-05。もう1人の担当を含む） | H-05 は、H-05 の8章で同じにした。G-04・G-05 の詳細設計の8章で同じにする。G-04 は、ユーザの権限を変えるときは必ず（「権限を管理する」に関わらない付け替えも含めて）最初にこの行を押さえ、付ける権限が削除されていないことを確かめる（H-05 の8章）。G-04 は、G-03 との組み合わせも確かめる（H-04 の8章）。common.md 3.23 に足すのは、2人で相談してから。数える処理を common にまとめるかも、そのときに決める |
| 16 | dao に足す | RoleCriteria に `markDeleted`、UserCriteria（ユーザの担当と共有）に `countByRoleId` を足す | dao.criteria（もう1人と共有） | 2026-12-25 にもう1人と相談済み。`countByRoleId` は共通部品の小さな MR で先に入れ、`markDeleted` は実装の MR で足す（CLAUDE.md 9章） |
| 17 | common に足す | common.validation に `@RoleNotDefault`・`@RoleNotInUse` を足し、errormessage.properties に E00072・E00073 を足す | common（もう1人と共有） | 足すことは 2026-12-25 にもう1人と相談済み。その部品だけの小さな MR を先に main に入れる。詳細設計 common.md 5章の一覧にも足す（CLAUDE.md 9章） |
| 18 | 直しが要る | G-03 は、users に付ける権限の行（指定された権限でも一般社員の権限でも）を FOR SHARE で読んでから、users に足す形に直す。直さないと、削除と同時の登録で、削除済みの権限を持つユーザができる。I-01 は、最初に順番の行を押さえ、そのあとで使うほかの権限の行を押さえる（H-05 の8章） | api.user（G-03。もう1人が作った機能）、api.importer（I-01） | 直すことは 2026-12-25 に人が決め、もう1人に相談した（こちらで直す）。障害 ZPOP-471 として、詳細設計の修正の MR（ZPOP-472）とコードの直しを出し、H-05 の実装より先に main に入れる |
| 19 | S-16 のテストとの関係 | tests/role/role-list.spec.ts は、S-16 から /roles/new・/roles/{id}/edit に移って戻ることを確かめている。S-17 を足すと、移った先が「ページが見つかりません。」ではなく S-17 になり、H-02・H-06 が呼ばれる | role の S-16（テスト） | page-map.txt の S-17 の行に role-list.spec.ts も並べ、S-16 の行には role-form.spec.ts を足して（保存・削除のあとに S-16 に移るため）、MR のチェックで確かめる。落ちたら、S-16 の確かめる中身は変えずに直す |
| 20 | 保存のあとに、ログイン中の人を読み直す | S-17 は、common/auth の getMe・setMe を使う（common は変えない） | common.auth | 対応なし |

## 4. 設計書にない判断

なし（H-01 の判断は、[H-01_権限一覧.md](H-01_権限一覧.md) の12章。H-02 の判断は、[H-02_権限1つを返す.md](H-02_権限1つを返す.md) の12章。H-03 の判断は、[H-03_権限を作る.md](H-03_権限を作る.md) の12章。H-04 の判断は、[H-04_権限を変える.md](H-04_権限を変える.md) の12章。H-05 の判断は、[H-05_権限を消す.md](H-05_権限を消す.md) の12章。H-06 の判断は、[H-06_権限項目の一覧.md](H-06_権限項目の一覧.md) の12章）

## 変更履歴

| 版 | 日付 | 内容 |
|---|---|---|
| v1.0 | 2026-11-28 | 初版（ZPOP-95。H-02 の分） |
| v1.1 | 2026-11-28 | H-06 の分を足した（ZPOP-99。版・Jira・状態、1.1・1.2・1.3、2章の頭の文・2.1・2.2、3章、4章） |
| v1.2 | 2026-12-13 | ZPOP-306：H-06 の実装で、使う dao の表（2.1）に、dao.criteria の PermissionCriteria の行を足した（H-02 の分も含む）。ほかの Mapper の行（RoleMapper・RolePermissionMapper）は、直していない |
| v1.3 | 2026-12-23 | H-01 の分を足した（ZPOP-285。版・Jira・状態、1.1・1.3の下の文、2.1、3章の No.6〜8、4章） |
| v1.4 | 2026-12-23 | S-16 の分を足した（ZPOP-381。版・Jira・状態、1.2、2.2、3章の No.8。前の No.8 は No.9 にした） |
| v1.5 | 2026-12-25 | H-03 の分を足した（ZPOP-293。版・Jira・状態、1.1、1.3、2.1、2.4、3章の No.10〜12、4章） |
| v1.6 | 2026-12-25 | H-03 の実装の前の、common の小さな作業：2.1 の「H-03 で足す共通部品」の「足すことは、まだ人が決めていない」を、決めた日に直した |
| v1.7 | 2026-12-25 | H-04 の分を足した（ZPOP-297。版・Jira・状態、1.1、1.3、2.1、3章の No.12〜15、4章） |
| v1.8 | 2026-12-25 | H-04 の実装の前の、common の小さな作業：2.1 と 3章の No.13 の「足すことは、まだ人が決めていない」を、決めた日に直した |
| v1.9 | 2026-12-25 | H-05 の分を足した（ZPOP-301。版・Jira・状態、1.1、1.3、2.1、3章の No.9・12・15〜18、4章） |
| v1.10 | 2026-12-25 | ZPOP-472：3章の No.18 の、G-03 の直しの進め方を直した |
| v1.11 | 2026-12-25 | H-05 の実装の前の、common の小さな作業：2.1 と 3章の No.16・17 を、もう1人と相談済みに直した |
| v1.12 | 2026-12-31 | S-17 の分を足した（ZPOP-385。版・Jira・状態、1.2、2.2、3章の No.4・19・20） |
| v1.13 | 2027-01-01 | ZPOP-309：H-03 が最初に順番の行を押さえるようにした（2.4・3章の No.12） |
| v1.14 | 2027-01-02 | ZPOP-274：2.4 の PermissionManagerRemains の行に、数える部品 `PermissionManagerCounter` を足した（作りの動きは変えていない） |
| v1.15 | 2027-01-03 | ZPOP-377：H-01 の返す項目に `isDefault` を足した（2.1。S-15 が使う） |
