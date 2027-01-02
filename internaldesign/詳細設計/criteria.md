# 詳細設計：DB の読み書き（Criteria クラス。dao.criteria）

| 項目 | 内容 |
|---|---|
| 版 | v1.33 2027-01-02 |
| Jira | ZPOP-451（子：ZPOP-452 詳細設計、ZPOP-453 実装、ZPOP-454 単体テスト） |
| 状態 | 作成中 |
| もとにした設計書 | common.md v1.37 の3.22（決まり）と10章 No.29〜31、CLAUDE.md 4.1・5章（`.claude/rules/java.md`）。この資料は、設計書の「何を作るか」を変えない（API の返す値・メッセージ・状態コードは変えない） |
| もとにしたコード | 4章のメソッドの条件・使う所は、Server の release/main 4ddc0fd と、ZPOP-198 の実装（Server #59 の f8ef9da。EquipmentCriteria・LoanCriteria）から写した（2026-12-07）。コードは設計書より下の優先順位（CLAUDE.md 2章）。食い違ったら、人に質問する |

## 1. この資料について

2026-12-07 に決めた「DB の読み書きは、`dao.criteria` の Criteria クラスに書く。ServiceImpl などは、Mapper と Example を直接使わない」（common.md 3.22）に、**今ある API とチェックを合わせる**ための設計。C-05（備品を削除する）は、ZPOP-198（Server #59）で直し済み（EquipmentCriteria・LoanCriteria）。

この資料は、common.md や API ごとの詳細設計のような「1つの機能の設計」ではなく、**すべての Criteria クラスのメソッドの一覧**（3・4章）と、**直す44クラスの対応表**（5章）。Criteria クラスのメソッドの正本は、この資料。Criteria クラスを足す・直すときは、この資料も直す（common.md 3.22 の「足したら相手に伝える」に加えて）。

直すのは、**1つの MR にまとめる**（2026-12-07 に人が決めた）。実装は ZPOP-453、テストは ZPOP-454。

### 1.1 直す数

3.22 には「ServiceImpl 19・チェック用アノテーションの中身 14・common の部品 13・Validator 1」と書いたが、実際のコードを数えると、次のとおり（`dao.mapper`・`dao.entity` の Example を使っている、`dao` の外のクラス）。3.22 の数字は、この資料のとおりに直す。

| 分け方 | 数 | 中身 |
|---|---|---|
| api のクラス | 20 | ServiceImpl 18、ServiceImpl から呼ぶ部品 2（`AuthPasswordResetRequestsLinkIssuer`・`AuthPasswordTokensUsePasswordSetter`）。Validator は、Mapper を使っていない（0件） |
| common.validation のチェック | 12 | …Check 12 |
| common のほかの部品 | 12 | common.calendar 1、common.equipment 2、common.passwordlink 3、common.security 6 |
| 合計 | **44** | |
| 恒久の例外 | 1 | `common.config.MyBatisConfig`（`@MapperScan`。Mapper の置き場所を指定する設定。直し終わっても外さない） |

## 2. 直し方の決まり

どの Criteria クラスにも、どのクラスの直しにも共通。**動きを変えない**のが目的なので、次のことを守る。

| No. | 決まり |
|---|---|
| 1 | **SQL の条件・並び・行の押さえ方（FOR UPDATE・FOR SHARE）・呼ぶ順番を変えない**。Mapper のメソッドと Example の条件を、そのまま Criteria クラスの中に移す。削除済みの行を読む・読まないも、今のとおり（削除済みも読むものは、名前に `IncludingDeleted` を付ける） |
| 2 | **`@Transactional` は、呼ぶ側に今あるとおり**（ServiceImpl・LinkIssuer・LoginFailureRecorder など）。Criteria クラスには付けない。付いていない所（読むだけの ServiceImpl など）に、足さない |
| 3 | **Criteria クラスは、業務の例外（NotFoundException・ConflictException など）を投げない**。0件・null を返し、投げるかどうかは、呼ぶ側が今のとおり決める。`DuplicateKeyException` などの DB の例外は、そのまま上へ通し、呼ぶ側が今のとおり受ける（K-02・K-03・C-03） |
| 4 | **今の日時は、Criteria クラスの中で取らない**。呼ぶ側が Clock から取り、引数で渡す（`now`） |
| 5 | **書き換えで入れる version は、新しい値を、呼ぶ側が足して渡す**（C-05 の `markDeleted` と同じ。Criteria クラスは足さない）。例外が2つ：①`markConfirmedByIds` は、今の SQL の中で version を＋1する（今のとおり。引数に version はない）。②users の `incrementFailedLoginCount`・`updatePassword`・`changePassword`・`lockAccount`・`resetFailedLoginCount` は、今も version を増やさないので、増やさない |
| 6 | **返すのは、テーブルの行（dao.entity）・dao.entity.custom の形・数・真偽・件数**。画面へ返す形にはしない。条件が多いときの引数は、すでにある `EquipmentSearchCondition`・`UserSearchCondition` を使う |
| 7 | **並び（ORDER BY）の文字は、Criteria クラスの中に持つ**（今の ServiceImpl の定数を移す）。並び方を呼ぶ側が決めるもの（C-01 の sort など）は、Condition に入れて渡す（今のとおり） |
| 8 | メールアドレスを小文字にそろえる・LIKE の特別な文字を打ち消す、などの**文字の直しは、呼ぶ側のまま**（Criteria クラスに移さない。今の動きと、テストの書き方を変えないため） |
| 9 | 空のリストを `IN` に渡すと SQL が壊れる所は、**Criteria クラスの中で、空なら SQL を出さず、空のリスト（件数なら 0）を返す**。今は呼ぶ側が空を渡さないよう分けているが、その分け方は、そのまま残してよい（残しても、二重になるだけで、動きは変わらない）。ただし、手で書く SQL がすでに `1 = 0` で 0件にしているもの（`listByIdsForUpdate`・`markConfirmedByIds`）は、今のままにする（SQL は出る）。C-01 の `EquipmentSearchCondition` は、`lentEquipmentIds` が空（null ではない）のときだけ、`countBySearch` は 0、`listBySearch` は空を返す（今は、ServiceImpl が先に返している） |
| 10 | Criteria クラスは、`@Component`・`@RequiredArgsConstructor`。1つのクラスの中に、1つのテーブルの Mapper と、それに対応する手で書く Mapper（`…CustomMapper`）だけを持つ。**ほかのテーブルの Criteria クラスを呼ばない**（突き合わせは、JOIN を使わない決まりのとおり、呼ぶ側の Java で行う） |

## 3. Criteria クラスの一覧

| クラス | テーブル（deleted_at） | 中で使う Mapper | 備考 |
|---|---|---|---|
| UserCriteria | users（あり） | UserMapper、UserCustomMapper | |
| PasswordTokenCriteria | password_tokens（なし） | PasswordTokenMapper | |
| CategoryCriteria | categories（あり） | CategoryMapper、CategoryCustomMapper | |
| EquipmentCriteria | equipment（あり） | EquipmentMapper、EquipmentCustomMapper | **C-05 で作成済み**（4つ）。ここで足す |
| LoanCriteria | loans（あり） | LoanMapper、LoanCustomMapper | **C-05 で作成済み**（1つ）。ここで足す |
| RoleCriteria | roles（あり） | RoleMapper、RoleCustomMapper | |
| PermissionCriteria | permissions（なし） | PermissionMapper | |
| RolePermissionCriteria | role_permissions（なし） | RolePermissionMapper、RolePermissionCustomMapper | |
| HolidayCriteria | holidays（なし） | HolidayMapper | |
| PersistentLoginCriteria | persistent_logins（なし） | PersistentLoginMapper | |
| HealthCriteria | なし（テーブルを使わない） | HealthCustomMapper | 「テーブルごとに1つ」の例外（4.1 の HealthCustomMapper と同じ。人の確認あり。9章 No.2） |
| ReminderRunCriteria | reminder_runs（なし） | ReminderRunMapper | ZPOP-127 で作る（4.8） |
| ReminderLogCriteria | reminder_logs（なし） | ReminderLogMapper、ReminderLogCustomMapper | ZPOP-127 で作る（4.8）。ZPOP-82 で探すメソッドを足す |
| ReminderLogItemCriteria | reminder_log_items（なし） | ReminderLogItemMapper | ZPOP-127 で作る（4.8） |

`deleted_at` がある表は、読む・書き換えるときに、削除されていない行（`deleted_at IS NULL`）だけを対象にする（名前に `IncludingDeleted` があるものを除く。common.md 3.22）。

**この決まりの例外**（今の SQL が `deleted_at` を条件にしていないので、動きを変えないために、そのまま。9章 No.3・7）

| メソッド | 今の動き | 名前 |
|---|---|---|
| UserCriteria#listIdsByNameContainingIncludingDeleted | 削除済みのユーザも読む（借用者の氏名で探す。C-01 の7章 No.2） | `IncludingDeleted` を付ける |
| UserCriteria#findIdByIdForUpdateIncludingDeleted | 削除済みの行も押さえる（A-04・A-06・G-06。同じ人への依頼を1つずつ処理するため） | `IncludingDeleted` を付ける |
| UserCriteria#lockAccount | `id` と `locked_at IS NULL` だけで書き換える（`deleted_at` を条件にしない） | 付けない（書き換える行は、直前の `incrementFailedLoginCount` が `deleted_at IS NULL` で選んだ行） |
| UserCriteria#resetFailedLoginCount | `id` だけで書き換える（ログインに成功した、削除されていない人だけに呼ぶ） | 付けない |

## 4. メソッドの一覧

表の「中で呼ぶ Mapper と条件」は、**今のコードがやっていることを、そのまま書いた**もの（動きを変えない。2章 No.1）。「使う所」は、今 Mapper を直接使っているクラス（5章で、クラスごとに引く）。**この資料と、各 API の7章の表が食い違うときは、この資料が正しい**（7章の表は、Mapper を軸に書いた古い形のため）。

### 4.1 UserCriteria（users）

| メソッド | 中で呼ぶ Mapper と条件 | 返す値 | 使う所 |
|---|---|---|---|
| `findByEmail(String email)` | UserMapper#selectByExample：`andEmailEqualTo(email).andDeletedAtIsNull()`。先頭の1件。メールは、呼ぶ側が小文字にしてから渡す（2章 No.8） | User。なければ null | A-01 ServiceImpl、A-04 ServiceImpl、RememberMeUserDetailsService、PasswordLinkTestSupportService、UserEmailNotDuplicatedCheck（G-03）、G-04 |
| `findById(long id)` | UserMapper#selectByExample：`andIdEqualTo(id).andDeletedAtIsNull()` | User。なければ（削除済みも）null | A-03 ServiceImpl、LoginUserRefresherImpl、A-07 ServiceImpl、PasswordLinkVerifier、LoginFailureRecorder、LoginRememberMe、G-02 ServiceImpl、G-06、G-05、G-04 |
| `listByIdsIncludingDeleted(Collection<Long> ids)` | UserMapper#selectByExample：`andIdIn(ids)`。**削除済みのユーザも読む**（貸出履歴の借用者の氏名に、削除済みのユーザも出すため。C-02 の7章） | List&lt;User&gt;。ids が空なら、SQL を出さず空（2章 No.9） | EquipmentSummaryAssembler、C-02 ServiceImpl・ReminderTargetCollector（ZPOP-127）・E-04 ServiceImpl |
| `findIdByIdForUpdateIncludingDeleted(long id)` | UserCustomMapper#selectIdForUpdate：`SELECT id FROM users WHERE id = ? FOR UPDATE`（削除済みも押さえる。今のとおり）。ロックは、呼んだ側のトランザクションが終わるまで続く | Long。なければ null | A-04 の AuthPasswordResetRequestsLinkIssuer、A-06 の AuthPasswordTokensUsePasswordSetter（v1.2 で足す）、G-06、G-05、G-04 |
| `listIdsByIdsForShare(Collection<Long> ids)` | UserCustomMapper#selectIdsByIdsForShare（手で書く）：`SELECT id FROM users WHERE id IN (…) AND deleted_at IS NULL ORDER BY id FOR SHARE`（**ZPOP-499 で足す**。借用者の行を、貸出を書き終わるまで押さえる。ロックは、呼んだ側のトランザクションが終わるまで持つ） | List&lt;Long&gt;（削除されていない人の ID）。空を渡すと SQL を出さず空 | B-02・C-07・I-03・D-02 の ServiceImpl |
| `incrementFailedLoginCount(long id, LocalDateTime now)` | UserCustomMapper#incrementFailedLoginCount（`failed_login_count + 1`、`updated_at`。`locked_at IS NULL AND deleted_at IS NULL`） | 書き換えた件数 | LoginFailureRecorder |
| `lockAccount(long id, LocalDateTime now)` | UserMapper#updateByExampleSelective：`locked_at = now`、`updated_at = now`。条件 `andIdEqualTo(id).andLockedAtIsNull()` | 件数（0なら、同時にロックされた） | LoginFailureRecorder |
| `resetFailedLoginCount(long id, LocalDateTime now)` | UserMapper#updateByExampleSelective：`failed_login_count = 0`、`updated_at = now`。条件 `andIdEqualTo(id)`（今は deleted_at を条件にしていない。そのまま） | 件数 | LoginFailureRecorder |
| `updatePassword(long id, String passwordHash, LocalDateTime sessionValidAfter, LocalDateTime now)` | UserCustomMapper#updatePassword（A-06） | 件数 | A-06 の AuthPasswordTokensUsePasswordSetter |
| `changePassword(long id, String expectedHash, String passwordHash, LocalDateTime sessionValidAfter, LocalDateTime now)` | UserCustomMapper#changePassword（A-07。読んだあとに変わっていたら書き換えない） | 件数 | A-07 ServiceImpl |
| `countBySearch(UserSearchCondition condition)` | UserCustomMapper#countBySearch（G-01） | long | G-01 ServiceImpl |
| `listBySearch(UserSearchCondition condition)` | UserCustomMapper#selectBySearch（G-01） | List&lt;User&gt; | G-01 ServiceImpl |
| `listIdsByNameContainingIncludingDeleted(String keywordPattern)` | UserCustomMapper#selectIdsByNameContaining（C-01。借用者の氏名で探す） | List&lt;Long&gt; | C-01 ServiceImpl・E-04 ServiceImpl |
| `listIdsByNameOrEmailContainingIncludingDeleted(String keywordPattern)` | UserCustomMapper#selectIdsByNameOrEmailContaining（**D-01 で足す**。`LOWER(name) LIKE ? ESCAPE '!' OR LOWER(email) LIKE ? ESCAPE '!'`。削除済みも読む。keywordPattern は、呼ぶ側が小文字にして、`%`・`_`・`!` を `!` で逃がし、前後に `%` を付けたもの。`listIdsByNameContainingIncludingDeleted` と同じ） | List&lt;Long&gt; | D-01 ServiceImpl |
| `listOptionsByKeyword(String keywordPattern, int limit)` | UserCustomMapper#selectOptionsByKeyword（G-07） | List&lt;UserOption&gt; | G-07 ServiceImpl |
| `existsByUserCode(String userCode)` | UserMapper#countByExample：`andUserCodeEqualTo(userCode).andDeletedAtIsNull()` が 1 以上（**G-03 で足す**。ユーザID。大文字・小文字は照合順序で区別する） | boolean | UserCodeNotDuplicatedCheck（G-03） |
| `listByUserCodes(Collection<String> userCodes)` | UserMapper#selectByExample：`andUserCodeIn(userCodes).andDeletedAtIsNull()`（**I-01 で足す**。取り込むユーザIDのうち、使われているものをまとめて調べる） | List&lt;User&gt;。userCodes が空なら、SQL を出さず空 | I-01 ServiceImpl |
| `listByEmails(Collection<String> emails)` | UserMapper#selectByExample：`andEmailIn(emails).andDeletedAtIsNull()`（**I-01 で足す**。メールは、呼ぶ側が小文字にしてから渡す） | List&lt;User&gt;。emails が空なら、SQL を出さず空 | I-01 ServiceImpl |
| `listAll()` | UserMapper#selectByExample：`andDeletedAtIsNull()`（**I-03 で足す**。氏名を、空白を除いて照らし合わせるため、全員を読む） | List&lt;User&gt; | I-03 ServiceImpl |
| `existsById(long id)` | UserMapper#countByExample：`andIdEqualTo(id).andDeletedAtIsNull()` が 1 以上（**G-02 で足す**。`RoleCriteria#existsById` と同じ作り） | boolean | UserExistsCheck（G-02）、G-06、G-05、G-04 |
| `countGroupByRoleId()` | UserCustomMapper#countGroupByRoleId（**H-01 で足す**。`SELECT role_id, COUNT(*) AS user_count FROM users WHERE deleted_at IS NULL GROUP BY role_id`） | List&lt;RoleUserCount&gt;（人のいる権限の分だけ） | H-01 ServiceImpl、PermissionManagerCounter（H-04・G-05・G-04 が使う） |
| `countByRoleId(long roleId)` | UserMapper#countByExample：`andRoleIdEqualTo(roleId).andDeletedAtIsNull()`（**H-05 で足す**。`countGroupByRoleId` と同じ人を数える） | long | RoleNotInUseCheck（H-05） |
| `insert(User row)` | UserMapper#insertSelective（**G-03 で足す**。password_hash・locked_at などは入れず空、failed_login_count と version はデータベースの初期値 0。`user_code_active`・`email_active` は生成列なので入れない。重複禁止 `uk_users_user_code_active`・`uk_users_email_active` に当たると、DuplicateKeyException はそのまま通す） | 件数（`row` に id が入る） | G-03 の UserEntryItemRegistrar、I-01 ServiceImpl |
| `markDeleted(long id, Long updatedBy, int version, LocalDateTime now)` | UserMapper#updateByExampleSelective：`deleted_at`・`updated_at` = now、`updated_by`、`version`（呼ぶ側が1を足して渡す）。条件 `andIdEqualTo(id).andDeletedAtIsNull()`（**G-05 で足す**。`RoleCriteria#markDeleted` と同じ作り） | 件数 | G-05 ServiceImpl |
| `updateProfileByIdAndVersion(long id, int version, User row)` | UserMapper#updateByExampleSelective：`row` の null でない列だけ（name・email・role_id・version・updated_at・updated_by。version は呼ぶ側が1を足して渡す）。条件 `andIdEqualTo(id).andVersionEqualTo(version).andDeletedAtIsNull()`（**G-04 で足す**。パスワード・ロックの列は書き換えない） | 件数（0 なら、呼ぶ側が ConflictException） | G-04 ServiceImpl |

### 4.2 PasswordTokenCriteria（password_tokens）

| メソッド | 中で呼ぶ Mapper と条件 | 返す値 | 使う所 |
|---|---|---|---|
| `insert(PasswordToken row)` | PasswordTokenMapper#insert | 件数 | PasswordLinkIssuer |
| `revokeActiveByUserId(long userId, LocalDateTime now)` | 2段階（ZPOP-467。3.14 の3・3.23 の12）。① PasswordTokenMapper#selectByExample：`andUserIdEqualTo(userId).andUsedAtIsNull().andRevokedAtIsNull()`（**ロックをかけない普通の読み**。id を集める）。② 1つもなければ、書き換えをせず 0 を返す。③ あれば PasswordTokenMapper#updateByExampleSelective：`revoked_at = now`。条件 `andIdIn(ids).andUsedAtIsNull().andRevokedAtIsNull()`（主キーを指定して書き換える）。用途が違っても無効にする（3.14） | 件数（②のときは 0） | PasswordLinkIssuer、G-04 |
| `existsCreatedAfter(long userId, String purpose, LocalDateTime threshold)` | PasswordTokenMapper#countByExample：`andUserIdEqualTo(userId).andPurposeEqualTo(purpose).andCreatedAtGreaterThan(threshold)` が 1 以上 | boolean | AuthPasswordResetRequestsLinkIssuer（A-04 の5分に1回の決まり） |
| `findByTokenHash(String tokenHash)` | PasswordTokenMapper#selectByExample：`andTokenHashEqualTo(tokenHash)`。先頭の1件（token_hash は一意） | PasswordToken。なければ null | PasswordLinkVerifier |
| `markUsed(long id, LocalDateTime now)` | PasswordTokenMapper#updateByExampleSelective：`used_at = now`。条件 `andIdEqualTo(id).andUsedAtIsNull().andRevokedAtIsNull().andExpiresAtGreaterThan(now)`。同時に2回使われても、成功するのは1つだけ | 件数（1でなければ、呼ぶ側が BusinessRuleException） | AuthPasswordTokensUsePasswordSetter |
| `deleteAll()` | PasswordTokenMapper#deleteByExample（条件なし）。**テスト用の部品だけが使う**（`/api/test-support` は、本番・開発では動かない。3.14） | 件数 | PasswordLinkTestSupportService |

### 4.3 CategoryCriteria（categories）

| メソッド | 中で呼ぶ Mapper と条件 | 返す値 | 使う所 |
|---|---|---|---|
| `findById(long id)` | CategoryMapper#selectByExample：`andIdEqualTo(id).andDeletedAtIsNull()` | Category。なければ null | K-03 ServiceImpl（なければ 409）、K-04 ServiceImpl、C-03 ServiceImpl（種別の名前）、CategoryVersionMatchesCheck |
| `findByIdForUpdate(long id)` | CategoryCustomMapper#selectByIdForUpdate（`deleted_at IS NULL`、FOR UPDATE） | Category。なければ null | `@CategoryExists(forUpdate)`、I-02 ServiceImpl |
| `findByIdForShare(long id)` | CategoryCustomMapper#selectByIdForShare（`deleted_at IS NULL`、FOR SHARE） | Category。なければ null | `@CategoryExists(forShare)`、C-04 の ServiceImpl（ロックの準備。common.md 3.23 の3）、K-02 ServiceImpl（v2.3。順番の行） |
| `existsById(long id)` | CategoryMapper#countByExample：`andIdEqualTo(id).andDeletedAtIsNull()` が 1 以上 | boolean | `@CategoryExists`（押さえないとき） |
| `existsByName(String name, Long excludeId)` | CategoryMapper#countByExample：`andNameEqualTo(name).andDeletedAtIsNull()`。`excludeId` が null でなければ `andIdNotEqualTo(excludeId)` を足す（自分を除く）。1 以上 | boolean | CategoryNameNotDuplicatedCheck |
| `existsByInitial(String initial, Long excludeId)` | 同じ形：`andInitialEqualTo(initial).andDeletedAtIsNull()`（＋自分を除く） | boolean | CategoryInitialNotDuplicatedCheck |
| `listAllOrdered()` | CategoryMapper#selectByExample：`andDeletedAtIsNull()`、並び `` `initial` IS NULL, `initial`, `name` ``（頭文字の無いものを最後。今の ORDER_BY を移す） | List&lt;Category&gt; | K-01・K-02（v2.3）・I-02 ServiceImpl |
| `listAllOrderedById()` | CategoryMapper#selectByExample：`andDeletedAtIsNull()`、並び `id`（**I-02 で足す**。順番の行を押さえたあとの読み直し。`listAllOrdered` と同じ読みにすると、MyBatis が覚えた結果を返すため） | List&lt;Category&gt; | I-02 ServiceImpl |
| `listByIdsIncludingDeleted(Collection<Long> ids)` | CategoryMapper#selectByExample：`andIdIn(ids)`（削除済みも読む。備品が指していれば、消した種別の名前も出すため。C-01 の7章。今のとおり） | List&lt;Category&gt;。空なら SQL を出さず空 | EquipmentSummaryAssembler、B-05 ServiceImpl、E-01 ServiceImpl・ReminderTargetCollector（ZPOP-127） |
| `insert(Category row)` | CategoryMapper#insertSelective（version は入れず、テーブルの初期値 0。null の列は入れない）。DuplicateKeyException はそのまま通す（2章 No.3） | 件数（`row` に id が入る） | K-02 ServiceImpl |
| `updateByIdAndVersion(long id, int version, Category row)` | CategoryMapper#updateByExample（生成列以外の全部の列。`row` は、読んだ行の、変える列だけを書き換えたもの）。条件 `andIdEqualTo(id).andVersionEqualTo(version).andDeletedAtIsNull()`（楽観ロック）。DuplicateKeyException はそのまま通す | 件数（0 なら、呼ぶ側が 409） | K-03 ServiceImpl |
| `markDeleted(long id, Long updatedBy, int version, LocalDateTime now)` | CategoryMapper#updateByExampleSelective：`deleted_at`・`updated_at` = now、`updated_by`、`version`（新しい値）。条件 `andIdEqualTo(id).andDeletedAtIsNull()` | 件数（0 なら、呼ぶ側が NotFoundException） | K-04 ServiceImpl |

### 4.4 EquipmentCriteria（equipment）

C-05 で作成済みの4つ（`findById`・`findByIdForUpdate`・`existsById`・`markDeleted`。common.md 3.22）の定義は、そのまま。ここで足すもの：

| メソッド | 中で呼ぶ Mapper と条件 | 返す値 | 使う所 |
|---|---|---|---|
| `existsByManagementNo(String managementNo)` | EquipmentMapper#countByExample：`andManagementNoEqualTo(managementNo).andDeletedAtIsNull()` が 1 以上 | boolean | EquipmentManagementNoNotDuplicatedCheck（C-03） |
| `insert(Equipment row)` | EquipmentMapper#insertSelective（version は入れず初期値 0）。DuplicateKeyException はそのまま通す | 件数（`row` に id が入る） | C-03・I-02 ServiceImpl |
| `updateByIdAndVersion(long id, int version, Equipment row)` | EquipmentMapper#updateByExample（生成列 management_no_active 以外の全部の列。`row` は、読んだ行の、変える列だけを書き換えたもの）。条件 `andIdEqualTo(id).andVersionEqualTo(version).andDeletedAtIsNull()`（楽観ロック）。DuplicateKeyException はそのまま通す。version は、呼ぶ側が足した新しい値を `row` に入れる（2章 No.5）。**C-04 の実装 MR で足す**（まだコードにない。CategoryCriteria#updateByIdAndVersion と同じ作り。`row` には id も入れておく（生成された SQL が `id = #{row.id}` を SET に含むため。読んだ行を使えば入っている）。C-04 は管理番号を変えない（同じ値を書くだけ）ので、DuplicateKeyException は起きない） | 件数（0 なら、呼ぶ側が 409） | C-04 ServiceImpl |
| `countByCategoryId(long categoryId)` | EquipmentMapper#countByExample：`andCategoryIdEqualTo(categoryId).andDeletedAtIsNull()`（押さえない普通の読み方） | long | K-03 ServiceImpl、CategoryNotInUseCheck（K-04 v2.3 で、`countByCategoryIdForShare` から直す） |
| `countByCategoryIdForShare(long categoryId)` | EquipmentCustomMapper#countByCategoryIdForShare（`deleted_at IS NULL`、FOR SHARE） | long | CategoryNotInUseCheck（K-04）。**K-04 を普通の読み方に直すとき（K-04 v2.3。common.md 3.23 の4）、使わなくなる**。直しはServer の MR #63（Draft）（K-04 は `countByCategoryId` を使い、このメソッドと `EquipmentCustomMapper#countByCategoryIdForShare` を消す） |
| `countGroupByCategoryId()` | EquipmentCustomMapper#countGroupByCategoryId | List&lt;CategoryEquipmentCount&gt; | K-01 ServiceImpl |
| `listManagedByIds(Collection<Long> ids)` | EquipmentMapper#selectByExample：`andIdIn(ids).andStatusEqualTo("MANAGED").andDeletedAtIsNull()`（管理中の備品だけ） | List&lt;Equipment&gt;。空なら SQL を出さず空 | MyLoanListAssembler・ReminderTargetCollector（ZPOP-127） |
| `listManagedExcludingIds(Collection<Long> excludedIds)` | EquipmentMapper#selectByExample：`andStatusEqualTo("MANAGED").andDeletedAtIsNull()`。`excludedIds` が空でなければ `andIdNotIn(excludedIds)` を足す。並び順は `management_no ASC, id ASC`（**E-01 で足す**） | List&lt;Equipment&gt; | E-01 の ServiceImpl |
| `listByManagementNos(Collection<String> managementNos)` | EquipmentMapper#selectByExample：`andManagementNoIn(managementNos).andDeletedAtIsNull()`。空なら SQL を出さず、空のリストを返す | List&lt;Equipment&gt; | E-02・I-02・I-03 ServiceImpl |
| `listByIdsForUpdate(List<Long> ids)` | EquipmentCustomMapper#selectByIdsForUpdate（主キーの順に、まとめて FOR UPDATE。B-04 の8章。**このまとまりの最初の読みにする**） | List&lt;Equipment&gt; | B-04・E-02 ServiceImpl・ReminderRecorder（ZPOP-127）・I-03 ServiceImpl |
| `markConfirmed(long id, LocalDate lastConfirmedOn, int version, Long updatedBy, LocalDateTime now)` | EquipmentMapper#updateByExampleSelective：`last_confirmed_on`、`version`（新しい値）、`updated_at` = now、`updated_by`。条件 `andIdEqualTo(id).andDeletedAtIsNull()` | 件数 | C-06 ServiceImpl、B-03 ServiceImpl |
| `markConfirmedByIds(List<Long> ids, LocalDate lastConfirmedOn, LocalDateTime now, long updatedBy)` | EquipmentCustomMapper#updateLastConfirmedOnByIds（まとめて。version を＋1する） | 件数 | B-04・E-02 ServiceImpl |
| `countBySearch(EquipmentSearchCondition condition)` | EquipmentCustomMapper#countBySearch（C-01）。`condition` の `lentEquipmentIds` が空（null ではない）なら、SQL を出さず 0（2章 No.9） | long | C-01 ServiceImpl |
| `listBySearch(EquipmentSearchCondition condition)` | EquipmentCustomMapper#selectBySearch（C-01）。`lentEquipmentIds` が空（null ではない）なら、SQL を出さず空 | List&lt;Equipment&gt; | C-01 ServiceImpl |
| `countAvailableBySearch(AvailableEquipmentSearchCondition condition)` | EquipmentCustomMapper#countAvailableBySearch（B-05）。管理中（`status = 'MANAGED'`）で削除されておらず、貸出中のIDを除き、種別・キーワードで絞った備品の数。`lentEquipmentIds` が null・空なら、貸出中を除く条件は付けない（C-01 の `countBySearch` とは逆。空でも SQL を出す） | long | B-05 ServiceImpl |
| `listAvailableBySearch(AvailableEquipmentSearchCondition condition)` | EquipmentCustomMapper#selectAvailableBySearch（B-05）。同じ条件で、管理番号の順（`management_no ASC, id ASC`）に、`offset` 件を飛ばして `limit` 件。読む列は、id・management_no・category_id・maker・model・size・resolution・height_adjustable・pivot だけ（ほかの列は null） | List&lt;Equipment&gt; | B-05 ServiceImpl |
| `listIdsByManagementNoContainingIncludingDeleted(String keywordPattern)` | EquipmentCustomMapper#selectIdsByManagementNoContaining（**D-01 で足す**。`LOWER(management_no) LIKE ? ESCAPE '!'`。削除済みの備品も読む。keywordPattern の作り方は `UserCriteria#listIdsByNameOrEmailContainingIncludingDeleted` と同じ） | List&lt;Long&gt; | D-01 ServiceImpl |
| `listByIdsIncludingDeleted(Collection<Long> ids)` | EquipmentMapper#selectByExample：`andIdIn(ids)`（**D-01 で足す**。削除済みの備品も読む。履歴の備品の管理番号などを出すため。`CategoryCriteria#listByIdsIncludingDeleted` と同じ形） | List&lt;Equipment&gt;。ids が空なら、SQL を出さず空 | D-01 ServiceImpl（D-02 ServiceImpl も使う）・E-04 ServiceImpl |

`findById` は、C-02・C-04・C-06・B-03・C-05 の ServiceImpl と、EquipmentManagedCheck・（C-04 で足す）EquipmentVersionMatchesCheck が使う。C-04 は、ほかに `findByIdForUpdate`・`CategoryCriteria#findByIdForShare`・`LoanCriteria#countLentByEquipmentId`・`listLentByEquipmentId` を、いまあるまま使う（今 `selectByPrimaryKey`・`selectByExample` で読んでいる所。削除済みは、どれも「ない」として扱っているので、`deleted_at IS NULL` で同じ）。

### 4.5 LoanCriteria（loans）

C-05 で作成済みの1つ（`countLentByEquipmentId`）は、そのまま。ここで足すもの（`insert` は、B-02 の実装（ZPOP-166）で足した）：

| メソッド | 中で呼ぶ Mapper と条件 | 返す値 | 使う所 |
|---|---|---|---|
| `findById(long id)` | LoanMapper#selectByExample：`andIdEqualTo(id).andDeletedAtIsNull()` | Loan。なければ null | B-03 ServiceImpl（行を押さえたあとの最新の値） |
| `findByIdForUpdate(long id)` | LoanCustomMapper#selectByIdForUpdate（`deleted_at IS NULL`、FOR UPDATE） | Loan。なければ null | `@LoanExists(forUpdate)`、LoanBorrowedBySelfCheck、LoanEquipmentManagedCheck、LoanNotReturnedCheck、D-02・D-03 の ServiceImpl（2回目の読み。普通の `findById` にしない） |
| `existsById(long id)` | LoanMapper#countByExample：`andIdEqualTo(id).andDeletedAtIsNull()` が 1 以上 | boolean | `@LoanExists`（押さえないとき） |
| `listLent()` | LoanMapper#selectByExample：`andReturnedOnIsNull().andDeletedAtIsNull()`（貸出中の全部） | List&lt;Loan&gt; | C-01・B-05・E-01 ServiceImpl・ReminderTargetCollector（ZPOP-127） |
| `listLentByEquipmentId(long equipmentId)` | 同：`andEquipmentIdEqualTo(equipmentId).andReturnedOnIsNull().andDeletedAtIsNull()`（0〜1件） | List&lt;Loan&gt; | C-02 ServiceImpl、C-06 ServiceImpl |
| `listLentByEquipmentIds(Collection<Long> equipmentIds)` | 同：`andEquipmentIdIn(equipmentIds)…`。ロックはかけない普通の読み方（B-04 の8章：備品を押さえたあとに読む） | List&lt;Loan&gt;。空なら SQL を出さず空 | B-04 ServiceImpl |
| `listLentByUserId(long userId)` | 同：`andUserIdEqualTo(userId)…` | List&lt;Loan&gt; | MyLoanListAssembler、G-05 |
| `listLentByUserIds(Collection<Long> userIds)` | 同：`andUserIdIn(userIds)…` | List&lt;Loan&gt;。空なら SQL を出さず空 | G-01 ServiceImpl |
| `listLatestByEquipmentId(long equipmentId, int limit)` | LoanCustomMapper#selectLatestByEquipmentId（新しい順。C-02 の7章） | List&lt;Loan&gt; | C-02 ServiceImpl |
| `markReturned(long id, LocalDate returnedOn, String memo, int version, Long updatedBy, LocalDateTime now)` | LoanMapper#updateByExampleSelective：`returned_on`、`memo`（null なら変えない）、`version`（新しい値）、`updated_at`、`updated_by`。条件 `andIdEqualTo(id).andDeletedAtIsNull()` | 件数 | B-03 ServiceImpl |
| `insert(Loan row)` | LoanMapper#insertSelective（version は入れず初期値 0。`active_equipment_id` は生成列なので入れない）。重複禁止 `uk_loans_active_equipment_id` に当たると、DuplicateKeyException はそのまま通す | 件数（`row` に id が入る） | B-02 ServiceImpl・I-03 ServiceImpl |
| `countBySearch(LoanSearchCondition condition)` | LoanCustomMapper#countBySearch（**D-01 で足す**。`deleted_at IS NULL`、`equipment_id IN`・`user_id IN`（条件があるときだけ）、`lent_on` の期間、状態（貸出中＝`returned_on IS NULL`、返却済み＝`IS NOT NULL`））。`condition` の `equipmentIds`・`userIds` が空（null ではない）なら、SQL を出さず 0 | long | D-01 ServiceImpl |
| `listBySearch(LoanSearchCondition condition)` | LoanCustomMapper#selectBySearch（**D-01 で足す**。同じ条件＋ `ORDER BY lent_on DESC, id DESC`＋ `LIMIT ? OFFSET ?`）。`equipmentIds`・`userIds` が空（null ではない）なら、SQL を出さず空 | List&lt;Loan&gt; | D-01 ServiceImpl |
| `listByEquipmentId(long equipmentId)` | LoanMapper#selectByExample（**D-02 で足す**）：`andEquipmentIdEqualTo(equipmentId).andDeletedAtIsNull()`、`orderByClause`＝`lent_on ASC, id ASC`。ロックはかけない普通の読み方（D-02 の8章：貸出履歴・備品を押さえたあとに読む） | List&lt;Loan&gt;（取り消されていない、その備品のすべての履歴） | D-02 ServiceImpl |
| `listByEquipmentIds(Collection<Long> equipmentIds)` | LoanMapper#selectByExample（**I-03 で足す**）：`andEquipmentIdIn(equipmentIds).andDeletedAtIsNull()`。ロックはかけない普通の読み方（I-03 の8章：備品を押さえたあとに読む） | List&lt;Loan&gt;。equipmentIds が空なら、SQL を出さず空 | I-03 ServiceImpl |
| `updateByIdAndVersion(long id, int version, Loan row)` | LoanMapper#updateByExample（**D-02 で足す**。生成列 `active_equipment_id` 以外の全部の列。`row` は、読んだ行の、変える列だけを書き換えたもの。空にする変更もできる）。条件 `andIdEqualTo(id).andVersionEqualTo(version).andDeletedAtIsNull()`（楽観ロック）。DuplicateKeyException はそのまま通す。version は、呼ぶ側が足した新しい値を `row` に入れる（`EquipmentCriteria#updateByIdAndVersion` と同じ作り） | 件数（0 なら、呼ぶ側が 409） | D-02 ServiceImpl |
| `markDeleted(long id, Long updatedBy, int version, LocalDateTime now)` | LoanMapper#updateByExampleSelective（**D-03 で足す**）：`deleted_at`・`updated_at` = now、`updated_by`、`version`（新しい値）。条件 `andIdEqualTo(id).andDeletedAtIsNull()`（`CategoryCriteria#markDeleted` と同じ作り） | 件数（0 なら、呼ぶ側が NotFoundException） | D-03 ServiceImpl |

### 4.6 RoleCriteria（roles）・PermissionCriteria（permissions）・RolePermissionCriteria（role_permissions）

| メソッド | 中で呼ぶ Mapper と条件 | 返す値 | 使う所 |
|---|---|---|---|
| `RoleCriteria#listAllOrdered()` | RoleMapper#selectByExample：`andDeletedAtIsNull()`、並び `id`（**H-01 で足す**） | List&lt;Role&gt; | H-01 ServiceImpl、I-01 ServiceImpl |
| `RoleCriteria#existsByName(String name, Long excludeId)` | RoleMapper#countByExample：`andNameEqualTo(name).andDeletedAtIsNull()`。`excludeId` が null でなければ `andIdNotEqualTo(excludeId)` を足す（自分を除く）。1 以上（**H-03 で足す**。`CategoryCriteria#existsByName` と同じ形） | boolean | RoleNameNotDuplicatedCheck（H-03）、H-04 |
| `RoleCriteria#insert(Role row)` | RoleMapper#insertSelective（version は入れず、テーブルの初期値 0。null の列は入れない）。DuplicateKeyException はそのまま通す（**H-03 で足す**） | 件数（`row` に id が入る） | H-03 ServiceImpl |
| `RoleCriteria#findByIdIncludingDeleted(long id)` | RoleMapper#selectByPrimaryKey（**削除済みも読む。今のとおり**） | Role。なければ null | H-02 ServiceImpl、LoginUserInfoAssembler |
| `RoleCriteria#existsById(long id)` | RoleMapper#countByExample：`andIdEqualTo(id).andDeletedAtIsNull()` が 1 以上 | boolean | RoleExistsCheck、H-04・H-05 の `@RoleExists`、G-04 |
| `RoleCriteria#findDefault()` | RoleMapper#selectByExample：`andIsDefaultEqualTo(true).andDeletedAtIsNull()`。先頭の1件（**G-03 で足す**。is_default が true になれるのは1行だけ） | Role。なければ null | G-03 の UserEntryItemRegistrar、H-04・H-05 ServiceImpl、H-03 ServiceImpl、I-01 ServiceImpl、G-05、G-04 |
| `RoleCriteria#findById(long id)` | RoleMapper#selectByExample：`andIdEqualTo(id).andDeletedAtIsNull()`（**H-04 で足す**。`CategoryCriteria#findById` と同じ形） | Role。なければ null | RoleVersionMatchesCheck、RoleNotDefaultCheck（H-05）、H-04・H-05 ServiceImpl |
| `RoleCriteria#findIdByIdForUpdate(long id)` | RoleCustomMapper#selectIdForUpdate：`SELECT id FROM roles WHERE id = ? AND deleted_at IS NULL FOR UPDATE`（**H-04 で足す**。一般社員の権限の行を、順番の行として押さえるのに使う。H-05 は、消す権限の行にも使う） | Long。なければ null | H-04・H-05 ServiceImpl、I-01 ServiceImpl（すべての権限の行を押さえる）、G-05、G-04 |
| `RoleCriteria#findIdByIdForShare(long id)` | RoleCustomMapper#selectIdForShare：`SELECT id FROM roles WHERE id = ? AND deleted_at IS NULL FOR SHARE`（**ZPOP-471 で足す**。ユーザに付ける権限の行を、足し終わるまで押さえる） | Long。なければ null | G-03 の UserEntryItemRegistrar、H-03 ServiceImpl（順番の行） |
| `RoleCriteria#updateByIdAndVersion(long id, int version, Role row)` | RoleMapper#updateByExample（生成列 name_active 以外の全部の列。`row` は、読んだ行の、変える列だけを書き換えたもの）。条件 `andIdEqualTo(id).andVersionEqualTo(version).andDeletedAtIsNull()`。DuplicateKeyException はそのまま通す（**H-04 で足す**） | 件数（0 なら、呼ぶ側が 409） | H-04 ServiceImpl |
| `RoleCriteria#markDeleted(long id, Long updatedBy, int version, LocalDateTime now)` | RoleMapper#updateByExampleSelective：`deleted_at`・`updated_at` = now、`updated_by`、`version`（新しい値）。条件 `andIdEqualTo(id).andDeletedAtIsNull()`（**H-05 で足す**。`CategoryCriteria#markDeleted` と同じ形） | 件数（0 なら、呼ぶ側が NotFoundException） | H-05 ServiceImpl |
| `RoleCriteria#listByIdsIncludingDeleted(Collection<Long> ids)` | RoleMapper#selectByExample：`andIdIn(ids)`（削除済みも読む。G-01 の7章 No.3） | List&lt;Role&gt;。空なら SQL を出さず空 | G-01 ServiceImpl |
| `PermissionCriteria#listByCodesOrdered(Collection<String> codes)` | PermissionMapper#selectByExample：`andCodeIn(codes)`、並び `sort_order`（権限項目の並び順。今の ORDER_BY を移す） | List&lt;Permission&gt;。空なら SQL を出さず空 | H-02 ServiceImpl、H-03 ServiceImpl、LoginUserInfoAssembler、H-04 ServiceImpl |
| `PermissionCriteria#listAllOrdered()` | PermissionMapper#selectByExample：条件なし（permissions に deleted_at はない）、並び `sort_order`（`listByCodesOrdered` と同じ ORDER_BY の文字を使う） | List&lt;Permission&gt;（18件） | H-06 ServiceImpl（RoleSearchItemListServiceImpl。新しい API なので、5章の「直す44クラス」には入れない）、H-01 ServiceImpl |
| `RolePermissionCriteria#listPermissionCodesByRoleId(long roleId)` | RolePermissionMapper#selectByExample：`andRoleIdEqualTo(roleId)`。コードだけを取り出す | List&lt;String&gt; | H-02 ServiceImpl、LoginUserInfoAssembler、LoginUserRefresherImpl、H-04 ServiceImpl・PermissionManagerRemainsCheck、G-05、G-04 |
| `RolePermissionCriteria#listByRoleIds(Collection<Long> roleIds)` | RolePermissionMapper#selectByExample：`andRoleIdIn(roleIds)`（**H-01 で足す**） | List&lt;RolePermission&gt;。空なら SQL を出さず空 | H-01 ServiceImpl |
| `RolePermissionCriteria#insertAll(List<RolePermission> rows)` | RolePermissionCustomMapper#insertList（**H-03 で足す**。手で書く、複数行の INSERT。1行ずつ SQL を出さないため）。空なら SQL を出さず 0 | 件数 | H-03 ServiceImpl、H-04 ServiceImpl |
| `RolePermissionCriteria#listRoleIdsByPermissionCode(String code)` | RolePermissionMapper#selectByExample：`andPermissionCodeEqualTo(code)`。role_id だけを取り出す（**H-04 で足す**） | List&lt;Long&gt; | PermissionManagerCounter（H-04・G-05・G-04 が使う） |
| `RolePermissionCriteria#deleteByRoleIdAndCodes(long roleId, Collection<String> codes)` | RolePermissionMapper#deleteByExample：`andRoleIdEqualTo(roleId).andPermissionCodeIn(codes)`（**H-04 で足す**。主キーを指定して消す）。codes が空なら SQL を出さず 0 | 件数 | H-04 ServiceImpl |

### 4.7 HolidayCriteria・PersistentLoginCriteria・HealthCriteria

| メソッド | 中で呼ぶ Mapper と条件 | 返す値 | 使う所 |
|---|---|---|---|
| `HolidayCriteria#existsByDate(LocalDate date)` | HolidayMapper#selectByPrimaryKey(date) が null でない | boolean | HolidayCalendar |
| `PersistentLoginCriteria#insert(PersistentLogin row)` | PersistentLoginMapper#insert | 件数 | RememberMeTokenRepository |
| `PersistentLoginCriteria#updateBySeries(PersistentLogin row)` | PersistentLoginMapper#updateByPrimaryKeySelective（series が主キー。`token`・`last_used`） | 件数 | RememberMeTokenRepository |
| `PersistentLoginCriteria#findBySeries(String series)` | PersistentLoginMapper#selectByPrimaryKey | PersistentLogin。なければ null | RememberMeTokenRepository |
| `PersistentLoginCriteria#deleteByUsername(String username)` | PersistentLoginMapper#deleteByExample：`andUsernameEqualTo(username)` | 件数 | RememberMeTokenRepository（その人の「ログインしたまま」を全部消す） |
| `PersistentLoginCriteria#deleteBySeries(String series)` | PersistentLoginMapper#deleteByPrimaryKey | 件数 | RememberMeTokenRepository（この端末の分だけ） |
| `PersistentLoginCriteria#listByUsername(String username)` | PersistentLoginMapper#selectByExample：`andUsernameEqualTo(username)`（**G-05 で足す**。消す前に、番号（series）を調べる） | List&lt;PersistentLogin&gt; | G-05 ServiceImpl、G-04 |
| `PersistentLoginCriteria#deleteBySeriesIn(Collection<String> series)` | PersistentLoginMapper#deleteByExample：`andSeriesIn(series)`（**G-05 で足す**。主キーを指定して消す。common.md 3.23 の12） | 件数。series が空なら、SQL を出さず 0 | G-05 ServiceImpl、G-04 |
| `HealthCriteria#ping()` | HealthCustomMapper#selectOne（`SELECT 1`）。DataAccessException は、そのまま通す（呼ぶ側が ServiceUnavailableException にする） | int | A-08 ServiceImpl |

### 4.8 ReminderRunCriteria・ReminderLogCriteria・ReminderLogItemCriteria（催促の記録）

ZPOP-127（Slack催促の定期実行。batch/reminder/reminder.md）で足すメソッド。`findLatest` は、ZPOP-81（E-03。equipment/reminder/E-03_直近の催促の結果.md）で足す。`countBySearch`・`listBySearch`・`listByLogIds` は、ZPOP-82（E-04。equipment/reminder/E-04_催促の宛先ごとの記録を探す.md）で足す。

| メソッド | 中で呼ぶ Mapper と条件 | 返す値 | 使う所 |
|---|---|---|---|
| `ReminderRunCriteria#findByTargetMonth(String targetMonth)` | ReminderRunMapper#selectByExample：`andTargetMonthEqualTo(targetMonth)` | ReminderRun。なければ null | ReminderRecorder |
| `ReminderRunCriteria#findLatest()` | ReminderRunMapper#selectByExample：条件なし。orderByClause は `target_month DESC`。先頭の1件（reminder_runs は1か月に多くて1行） | ReminderRun。なければ null | E-03 ServiceImpl |
| `ReminderRunCriteria#findById(long id)` | ReminderRunMapper#selectByPrimaryKey | ReminderRun。なければ null | ReminderRecorder |
| `ReminderRunCriteria#insert(ReminderRun row)` | ReminderRunMapper#insert（id は自動で入る） | 件数 | ReminderRecorder |
| `ReminderRunCriteria#update(ReminderRun row)` | ReminderRunMapper#updateByPrimaryKey | 件数 | ReminderRecorder |
| `ReminderRunCriteria#updateForRetry(ReminderRun row, LocalDateTime startedBefore)` | ReminderRunMapper#updateByExample（finished_at を空にできるように、全部の列を書く）：`andIdEqualTo(row.getId()).andSuccessCountEqualTo(0).andFailureCountGreaterThan(0).andStartedAtLessThan(startedBefore)`（startedBefore は今日の0:00） | 件数（0なら、送り直しの条件に合わない） | ReminderRecorder |
| `ReminderLogCriteria#findById(long id)` | ReminderLogMapper#selectByPrimaryKey | ReminderLog。なければ null | ReminderRecorder |
| `ReminderLogCriteria#insert(ReminderLog row)` | ReminderLogMapper#insert（id は自動で入る） | 件数 | ReminderRecorder |
| `ReminderLogCriteria#update(ReminderLog row)` | ReminderLogMapper#updateByPrimaryKey（failure_reason を空にできるように、全部の列を書く） | 件数 | ReminderRecorder |
| `ReminderLogItemCriteria#insert(ReminderLogItem row)` | ReminderLogItemMapper#insert | 件数 | ReminderRecorder |
| `ReminderLogCriteria#countBySearch(ReminderLogSearchCondition condition)` | ReminderLogCustomMapper#countBySearch（**E-04 で足す**。`user_id IN`（条件があるときだけ）、`sent_at` の範囲、`result`）。`userIds` が空（null ではない）なら、SQL を出さず 0（2章 No.9） | long | E-04 ServiceImpl |
| `ReminderLogCriteria#listBySearch(ReminderLogSearchCondition condition)` | ReminderLogCustomMapper#selectBySearch（**E-04 で足す**。同じ条件＋ `ORDER BY sent_at DESC, id DESC`＋ `LIMIT ? OFFSET ?`）。`userIds` が空（null ではない）なら、SQL を出さず空 | List&lt;ReminderLog&gt;（id・user_id・sent_at・result・failure_reason だけ） | E-04 ServiceImpl |
| `ReminderLogItemCriteria#listByLogIds(Collection<Long> logIds)` | ReminderLogItemMapper#selectByExample：`andLogIdIn(logIds)`（**E-04 で足す**） | List&lt;ReminderLogItem&gt;。空なら SQL を出さず空 | E-04 ServiceImpl |

## 5. 直す44クラスの対応表

「呼ぶ Criteria のメソッド」は、4章のメソッド。**直したあとの ServiceImpl などには、`dao.mapper`・`dao.entity` の Example の import が残らない**（`dao.entity` の Category・Equipment などの「行の形」は、そのまま使う）。

### 5.1 api の20クラス

| クラス | 呼ぶ Criteria のメソッド | 詳細設計 |
|---|---|---|
| AuthLoginServiceImpl | UserCriteria#findByEmail | A-01 |
| AuthMeServiceImpl | UserCriteria#findById（null なら 401。今の「いなければ 401」と同じ） | A-03 |
| AuthPasswordResetRequestsServiceImpl | UserCriteria#findByEmail | A-04 |
| AuthPasswordResetRequestsLinkIssuer | UserCriteria#findIdByIdForUpdateIncludingDeleted（先に行を押さえる）→ PasswordTokenCriteria#existsCreatedAfter | A-04 |
| AuthPasswordTokensUsePasswordSetter | UserCriteria#findIdByIdForUpdateIncludingDeleted（先に行を押さえる。A-06 v1.2 で足す。直しはServer の MR #63（Draft））→ PasswordTokenCriteria#markUsed → UserCriteria#updatePassword | A-06 |
| AuthUpdatePasswordServiceImpl | UserCriteria#findById（null なら 401。今の「null または削除済みなら 401」と同じ）、UserCriteria#changePassword | A-07 |
| EquipmentCategorySearchItemServiceImpl | CategoryCriteria#listAllOrdered、EquipmentCriteria#countGroupByCategoryId | K-01 |
| EquipmentCategoryEntryItemServiceImpl | CategoryCriteria#listAllOrdered → #findByIdForShare（順番の行。K-02 v2.3。ZPOP-491）→ #insert（DuplicateKeyException は今のとおり受ける） | K-02 |
| EquipmentCategoryUpdateItemServiceImpl | CategoryCriteria#findById（null なら 409）→ CategoryCriteria#updateByIdAndVersion（0件なら 409）→ EquipmentCriteria#countByCategoryId | K-03 |
| EquipmentCategoryDeleteItemServiceImpl | CategoryCriteria#findById → CategoryCriteria#markDeleted（version に1を足して渡す。0件なら NotFoundException） | K-04 |
| EquipmentManagementEntryItemServiceImpl | EquipmentCriteria#insert（DuplicateKeyException は今のとおり受ける）→ CategoryCriteria#findById（FOR SHARE で押さえたあとの読み） | C-03 |
| EquipmentManagementSearchItemServiceImpl | LoanCriteria#listLent、UserCriteria#listIdsByNameContainingIncludingDeleted、EquipmentCriteria#countBySearch・listBySearch | C-01 |
| EquipmentManagementSearchItemDetailsServiceImpl | EquipmentCriteria#findById（null なら NotFoundException）、LoanCriteria#listLentByEquipmentId・listLatestByEquipmentId、UserCriteria#listByIdsIncludingDeleted | C-02 |
| EquipmentManagementSearchHistoryServiceImpl | UserCriteria#listIdsByNameOrEmailContainingIncludingDeleted、EquipmentCriteria#listIdsByManagementNoContainingIncludingDeleted・listByIdsIncludingDeleted、LoanCriteria#countBySearch・listBySearch、UserCriteria#listByIdsIncludingDeleted、CategoryCriteria#listByIdsIncludingDeleted（**D-01。新しい API なので、「直す44クラス」の数は変えない**） | D-01 |
| EquipmentManagementUpdateHistoryServiceImpl | LoanCriteria#findByIdForUpdate（`@LoanExists` と、押さえた行をもう一度読む）→ EquipmentCriteria#findByIdForUpdate → LoanCriteria#listByEquipmentId・UserCriteria#findById（普通の SELECT）→ LoanCriteria#updateByIdAndVersion → EquipmentCriteria#listByIdsIncludingDeleted・UserCriteria#listByIdsIncludingDeleted（**D-02。新しい API なので、「直す44クラス」の数は変えない**）。UserCriteria#listIdsByIdsForShare（ZPOP-497） | D-02 |
| EquipmentManagementDeleteHistoryServiceImpl | LoanCriteria#findByIdForUpdate（`@LoanExists` と、押さえた行をもう一度読む）→ LoanCriteria#markDeleted（version に1を足して渡す）（**D-03。新しい API なので、「直す44クラス」の数は変えない**） | D-03 |
| EquipmentManagementUpdateConfirmationItemServiceImpl | EquipmentCriteria#findById、EquipmentCriteria#markConfirmed（version に1を足して渡す）、LoanCriteria#listLentByEquipmentId | C-06 |
| EquipmentMineUpdateItemServiceImpl | EquipmentCriteria#listByIdsForUpdate（**最初の読み**。順番を変えない）→ LoanCriteria#listLentByEquipmentIds → EquipmentCriteria#markConfirmedByIds | B-04 |
| EquipmentMineUpdateReturnItemServiceImpl | LoanCriteria#findById、EquipmentCriteria#findById、LoanCriteria#markReturned、EquipmentCriteria#markConfirmed（今の順番） | B-03 |
| EquipmentManagementCreateTemplateServiceImpl | LoanCriteria#listLent、EquipmentCriteria#listManagedExcludingIds、CategoryCriteria#listByIdsIncludingDeleted（**E-01。新しい API なので、5章の「直すクラス」の数は変えていない**） | E-01 |
| EquipmentManagementImporterConfirmationServiceImpl | EquipmentCriteria#listByManagementNos → #listByIdsForUpdate → #markConfirmedByIds（**E-02。新しい API なので、5章の「直すクラス」の数は変えていない**） | E-02 |
| EquipmentManagementImporterItemServiceImpl | CategoryCriteria#listAllOrdered → #findByIdForUpdate（順番の行）→ #listAllOrderedById → #findByIdForUpdate（ID の順）→ EquipmentCriteria#listByManagementNos → #insert（**I-02。新しい API なので、5章の「直すクラス」の数は変えていない**） | I-02 |
| EquipmentManagementImporterItemOnLoanServiceImpl | EquipmentCriteria#listByManagementNos → #listByIdsForUpdate → LoanCriteria#listByEquipmentIds・UserCriteria#listAll → LoanCriteria#insert（**I-03。新しい API なので、5章の「直すクラス」の数は変えていない**）。UserCriteria#listIdsByIdsForShare（ZPOP-497） | I-03 |
| HealthServiceImpl | HealthCriteria#ping | A-08 |
| RoleSearchItemServiceImpl | RoleCriteria#listAllOrdered、RolePermissionCriteria#listByRoleIds、PermissionCriteria#listAllOrdered、UserCriteria#countGroupByRoleId（**H-01。新しい API なので、「直す44クラス」の数は変えない**） | H-01 |
| RoleSearchItemDetailsServiceImpl | RoleCriteria#findByIdIncludingDeleted、RolePermissionCriteria#listPermissionCodesByRoleId、PermissionCriteria#listByCodesOrdered | H-02 |
| RoleEntryItemServiceImpl | RoleCriteria#findDefault・findIdByIdForShare（順番の行）・existsByName（`@RoleNameNotDuplicated` の中）・insert、RolePermissionCriteria#insertAll、PermissionCriteria#listByCodesOrdered（**H-03。新しい API なので、「直す44クラス」の数は変えない**） | H-03 |
| RoleUpdateItemServiceImpl | RoleCriteria#findDefault・findIdByIdForUpdate・existsById（`@RoleExists` の中）・findById・existsByName（`@RoleNameNotDuplicated` の中）・updateByIdAndVersion、RolePermissionCriteria#listPermissionCodesByRoleId・listRoleIdsByPermissionCode・deleteByRoleIdAndCodes・insertAll、UserCriteria#countGroupByRoleId（`PermissionManagerCounter` の中）、PermissionCriteria#listByCodesOrdered（**H-04。新しい API なので、「直す44クラス」の数は変えない**） | H-04 |
| RoleDeleteItemServiceImpl | RoleCriteria#findDefault・findIdByIdForUpdate・existsById（`@RoleExists` の中）・findById（`@RoleNotDefault` の中でも）・markDeleted、UserCriteria#countByRoleId（`@RoleNotInUse` の中）（**H-05。新しい API なので、「直す44クラス」の数は変えない**） | H-05 |
| UserDeleteItemServiceImpl | RoleCriteria#findDefault・findIdByIdForUpdate、UserCriteria#findIdByIdForUpdateIncludingDeleted・existsById（`@UserExists` の中）・findById（`@UserDeletable` の中でも）・countGroupByRoleId（`PermissionManagerCounter` の中）・markDeleted、LoanCriteria#listLentByUserId（同）、RolePermissionCriteria#listPermissionCodesByRoleId・listRoleIdsByPermissionCode（同）、PersistentLoginCriteria#listByUsername・deleteBySeriesIn（**G-05。新しい API なので、「直すクラス」の数は変えていない**） | G-05 |
| UserUpdateItemServiceImpl | RoleCriteria#findDefault・findIdByIdForUpdate・existsById（`@RoleExists` の中）、UserCriteria#findIdByIdForUpdateIncludingDeleted・existsById（`@UserExists` の中）・findById・findByEmail・countGroupByRoleId（`PermissionManagerCounter` の中）・updateProfileByIdAndVersion、RolePermissionCriteria#listPermissionCodesByRoleId・listRoleIdsByPermissionCode、PasswordTokenCriteria#revokeActiveByUserId、PersistentLoginCriteria#listByUsername・deleteBySeriesIn（**G-04。新しい API なので、「直すクラス」の数は変えていない**） | G-04 |
| UserSearchItemServiceImpl | UserCriteria#countBySearch・listBySearch、RoleCriteria#listByIdsIncludingDeleted、LoanCriteria#listLentByUserIds | G-01 |
| UserSearchItemListServiceImpl | UserCriteria#listOptionsByKeyword | G-07 |
| UserEntryItemRegistrar | UserCriteria#existsByUserCode・findByEmail（チェック用アノテーションの中）、RoleCriteria#existsById（同）、RoleCriteria#findDefault・findIdByIdForShare、UserCriteria#insert（**G-03。新しい API なので、「直す44クラス」の数は変えない**） | G-03 |
| UserImporterItemServiceImpl | RoleCriteria#findDefault → findIdByIdForUpdate（一般社員の権限）→ listAllOrdered → findIdByIdForUpdate（残りの権限を ID の順）→ UserCriteria#listByUserCodes・listByEmails → insert（**I-01。新しい API なので、「直すクラス」の数は変えていない**） | I-01 |
| UserUpdateItemPasswordLinkRegistrar | UserCriteria#findIdByIdForUpdateIncludingDeleted（先に行を押さえる）→ existsById（`@UserExists`）→ findById（**G-06。新しい API なので、「直すクラス」の数は変えていない**。PasswordTokenCriteria は PasswordLinkIssuer の中で呼ぶ） | G-06 |
| UserSearchItemDetailsServiceImpl | UserCriteria#findById（`@UserExists` の UserExistsCheck が、先に `UserCriteria#existsById` を呼ぶ。**G-02。新しい API なので、「直す44クラス」の数は変えない**） | G-02 |

### 5.2 common.validation の12クラス

| クラス | 呼ぶ Criteria のメソッド |
|---|---|
| CategoryExistsCheck | CategoryCriteria#findByIdForUpdate・findByIdForShare・existsById（今の3つの読み方を、そのまま） |
| CategoryInitialNotDuplicatedCheck | CategoryCriteria#existsByInitial（`target.getId()` を `excludeId` に渡す） |
| CategoryNameNotDuplicatedCheck | CategoryCriteria#existsByName |
| CategoryNotInUseCheck | EquipmentCriteria#countByCategoryIdForShare（K-04 v2.3 で、`EquipmentCriteria#countByCategoryId` に直す。直しはServer の MR #63（Draft）） |
| CategoryVersionMatchesCheck | CategoryCriteria#findById（null なら、今のとおり「守れている」＝true） |
| EquipmentManagedCheck | EquipmentCriteria#findById（null なら true） |
| EquipmentManagementNoNotDuplicatedCheck | EquipmentCriteria#existsByManagementNo |
| LoanBorrowedBySelfCheck | LoanCriteria#findByIdForUpdate |
| LoanEquipmentManagedCheck | LoanCriteria#findByIdForUpdate → EquipmentCriteria#findByIdForUpdate（今の順番） |
| LoanExistsCheck | LoanCriteria#findByIdForUpdate・existsById |
| LoanNotReturnedCheck | LoanCriteria#findByIdForUpdate |
| RoleExistsCheck | RoleCriteria#existsById |

C-05 で直した EquipmentExistsCheck・EquipmentNotLentCheck は、対象外（直し済み）。

### 5.3 common のほかの12クラス

| クラス | 呼ぶ Criteria のメソッド | 詳細設計（common.md） |
|---|---|---|
| HolidayCalendar | HolidayCriteria#existsByDate | 3.18 |
| EquipmentSummaryAssembler | CategoryCriteria#listByIdsIncludingDeleted、UserCriteria#listByIdsIncludingDeleted | 3.12 |
| MyLoanListAssembler | LoanCriteria#listLentByUserId、EquipmentCriteria#listManagedByIds | 3.19 |
| PasswordLinkIssuer | PasswordTokenCriteria#revokeActiveByUserId → PasswordTokenCriteria#insert（今の順番） | 3.14 |
| PasswordLinkTestSupportService | UserCriteria#findByEmail、PasswordTokenCriteria#deleteAll | 3.14 |
| PasswordLinkVerifier | PasswordTokenCriteria#findByTokenHash、UserCriteria#findById（null なら「削除されたユーザ」で使えない） | 3.14 |
| LoginFailureRecorder | UserCriteria#incrementFailedLoginCount → findById → lockAccount、resetFailedLoginCount（今の順番） | 3.16 |
| LoginRememberMe | UserCriteria#findById | 3.17 |
| LoginUserInfoAssembler | RoleCriteria#findByIdIncludingDeleted、RolePermissionCriteria#listPermissionCodesByRoleId、PermissionCriteria#listByCodesOrdered | 3.10 |
| LoginUserRefresherImpl | UserCriteria#findById、RolePermissionCriteria#listPermissionCodesByRoleId | 3.10 |
| RememberMeTokenRepository | PersistentLoginCriteria#insert・updateBySeries・findBySeries・deleteByUsername・deleteBySeries | 3.17 |
| RememberMeUserDetailsService | UserCriteria#findByEmail | 3.17 |

## 6. 実装の進め方と確かめ（ZPOP-453）

1. 4章の Criteria クラス（C-05 の2つに足すものを含め、11クラス）を作る。
2. 5章の順に、クラスを直す。1つ直すたびに、そのクラスの今のテストを動かす（`--tests`）。
3. `ArchitectureTest` の例外の一覧（`MAPPER_DIRECT_USERS`）から、直したクラスを外す。**最後に、一覧が `common.config.MyBatisConfig` だけになる**。
4. **新しいテストは、この MR に入れない**（ZPOP-454）。ただし、**今あるテストは1つも変えない・消さない**。動きを変えない直しなので、今のテストがそのまま通るはず。通らなければ、コードを直す（テストを直さない。CLAUDE.md 6章）。
5. 直したあとの確かめ：Server の全件が成功。`grep -rlE "dao\.mapper|dao\.entity\.[A-Za-z]*Example" src/main --include=*.java` が、`dao/` の中と `MyBatisConfig` だけ。
6. Client のテストは、API の返す値・メッセージ・状態コード・エラーの形に差分がなければ、動かさない（CLAUDE.md 6章。理由を MR の「未実施」に書く）。

**とくに注意する、順番の決まり**（変えると、デッドロックや読み違いになる）

| 場所 | 決まり |
|---|---|
| B-04（EquipmentMineUpdateItemServiceImpl） | 備品を `listByIdsForUpdate` で押さえるのが、このまとまりの最初の読み。普通の SELECT を前に挟まない（障害 ZPOP-434。B-04 の8章） |
| K-04 | 種別を `findByIdForUpdate` で押さえてから、備品の数を普通の読み方（`countByCategoryId`。K-04 v2.3 で直す。今のコードは `countByCategoryIdForShare` で、直しはServer の MR #63（Draft））で数える（K-04 の8章。common.md 3.23 の4） |
| C-03 | 種別を `findByIdForShare` で押さえてから、備品を `insert` する（C-03 の8章。数えない） |
| C-04 | 種別（送られた categoryId。同じでも）を `findByIdForShare` で押さえる（この transaction の最初の読み）→ 備品を `findByIdForUpdate` → 備品を `updateByIdAndVersion`（C-04 の8章。common.md 3.23） |
| C-05・A-04・A-07・LoginFailureRecorder・PasswordLinkIssuer | 今の呼ぶ順番のまま（5章の矢印）。ユーザの行 → パスワード設定用のリンクの行の順（common.md 3.23 の1） |
| D-02（EquipmentManagementUpdateHistoryServiceImpl） | 貸出履歴を `findByIdForUpdate` で押さえるのが、この transaction の最初の読み（`@LoanExists(forUpdate = true)`）。2回目の読みも `findByIdForUpdate`（普通の `findById` にしない。読みの基準の時点が早まり、あとで押さえた備品の最新の履歴が見えなくなる）→ 備品を `findByIdForUpdate` → 普通の SELECT（`listByEquipmentId`・`UserCriteria#findById`）→ `updateByIdAndVersion`（D-02 の8章。common.md 3.23 の7） |
| D-03（EquipmentManagementDeleteHistoryServiceImpl） | 貸出履歴を `findByIdForUpdate` で押さえるのが、最初の読み（`@LoanExists(forUpdate = true)`）。2回目も `findByIdForUpdate` → `markDeleted`。備品は押さえない（D-03 の8章） |

**ZPOP-454（単体テスト）で確かめる観点**（この設計から引き出したもの。Criteria クラスは、API のテストで確かめる。common.md 3.22）

| No. | 観点 | 確かめ方 |
|---|---|---|
| 1 | 動きが変わっていない（今ある API のテストが、変えずに全部通る） | 今のテスト（API・チェック・common の部品）。この MR（ZPOP-453）で確かめる |
| 2 | 削除済みの扱い：読まないもの（`deleted_at IS NULL`）は、削除済みの行が見つからない。`IncludingDeleted` のものは、削除済みも読む（3章の表） | 削除済みの行を作って、API・チェックを呼ぶ。足りないものを、Criteria クラスの単体テストで足す |
| 3 | 空のリスト（2章 No.9）：SQL を出さず、空・0 を返す | `listByIdsIncludingDeleted` などに空を渡す単体テスト |
| 4 | 0件のときの戻り値：`markUsed`・`lockAccount`・`updateByIdAndVersion`・`markDeleted` が、0 を返し、例外にしないこと（例外にするのは呼ぶ側） | 同時に使われた（A-06）・先に変えられた（K-03・409）などの、今の API のテスト |
| 5 | DB の例外（`DuplicateKeyException`）が、Criteria クラスでそのまま通ること | K-02・K-03・C-03 の、同時に同じ名前・管理番号を足すテスト |
| 6 | 行の押さえ方（FOR UPDATE・FOR SHARE）と順番 | 今の競合のテスト（K-04・B-03・B-04 の `Race`）が通ること |
| 7 | `ArchitectureTest`：例外の一覧が `MyBatisConfig` だけ | `onlyCriteriaUsesMapper`（ZPOP-198 で足した） |

## 7. ArchitectureTest

- 今の `MAPPER_DIRECT_USERS`（ZPOP-198 で足した）から、この MR で直すクラス（44）を、すべて外す。残るのは `common.config.MyBatisConfig` だけ（恒久の例外）。
- 例外の一覧は、**空に近づく一方にする**（増やさない）。新しい例外が要るときは、人に確かめる（CLAUDE.md 2章）。

## 8. 詳細設計・決まりの直し

| 直す所 | いつ | 内容 |
|---|---|---|
| common.md 3.22 | **この MR（設計）** | 「すでにある API・部品」の数を1.1のとおりに直し、この資料へのリンクを足す。7章の読み替えの文を、この資料の読み替えに直す |
| common.md 10章 | この MR | No.32〜34 を足す（9章） |
| 各 API の詳細設計の7章（A-01〜A-07・A-08・K-01〜K-04・C-01・C-02・C-03・C-06・B-03・B-04・G-01・G-07・H-02） | この MR | 7章の最初に、「Mapper のメソッドの列は、Criteria クラスの中で呼ぶもの。Criteria クラスのメソッドは criteria.md が正本」の注を足す（表は書き直さない。9章 No.1） |
| 詳細設計/README.md | この MR | 2章の構成図に criteria.md を足す |
| まだ実装がない API の詳細設計（B-01）の7章 | この MR（注）と、それぞれの実装の工程 | 注を足す（読み替えは同じ）。実装のときは、Criteria クラスで書く（4章のメソッドを使い、足りなければ足して、この資料も直す）。そのとき、7章の表を、Criteria クラスのメソッドの形に直してよい。H-06 は、実装した（ZPOP-306。v1.4）ので、`listAllOrdered` を足し、7章の表を Criteria の形に直した。B-02 も、実装した（ZPOP-166。v1.5）ので、`LoanCriteria#insert` を足し、7章の表を Criteria の形に直した。B-05 も、実装した（ZPOP-178。v1.6）ので、`EquipmentCriteria#countAvailableBySearch`・`listAvailableBySearch` を足し、7章の表を Criteria の形に直した |
| common.md の3.10〜3.20 に残る Mapper の名前（LoginUserRefresher・passwordlink・HolidayCalendar・チェック用アノテーションなど） | この MR | 3.22 に「同じ読み替え」を1行足した。書き直さない（実装のあと、コードと突き合わせるときに、必要な所だけ直す） |
| `.claude/rules/java.md` | 実装の MR（ZPOP-453） | ①「今ある API は、別の作業で直す（直すまで、ArchitectureTest の例外の一覧に入れている）」を、「すべて Criteria クラス経由。例外は MyBatisConfig だけ」に直す。②名前の付け方（5章）の動詞に、`mark…`（`markDeleted`・`markConfirmed`・`markReturned`・`markUsed`）・`lock…`・`increment…`・`reset…`・`change…`・`revoke…`・`delete…` を足し、`HealthCriteria`（テーブルなしの例外）を足す。③AI の案（common.md 10章 No.31）は、人の確認が済んだら「決めた」に直す |

**2人で相談が必要な変更**（CLAUDE.md 9章。まとめて変えてよいことは、人が決めた（2026-12-07）。9章 No.10）

| 変更 | 相談が要る理由（CLAUDE.md 9章） | 数 |
|---|---|---|
| common の部品（common.validation・common.security・common.passwordlink・common.calendar・common.equipment） | common は2人の共有。変えるときは2人で相談する | 24クラス |
| dao.criteria の新しいクラスとメソッド | 機能の作業の中で足してよい（相手に伝える）が、一度に11クラスを足す | 新規9（User・PasswordToken・Category・Role・Permission・RolePermission・Holiday・PersistentLogin・Health）。Equipment・Loan は足す |
| 担当が相手の API のパッケージ | 自分の担当でない API は変えない | api の20クラス（担当は、実装タスク一覧.md と Jira で確かめる） |
| `.claude/rules/java.md`、`ArchitectureTest` | 決まりと同じ扱い。2人で相談する | 2つ |
| ArchitectureTest | 実装の MR | 7章のとおり |
| 実装のあと | 実装の MR | detailed-design の5章のとおり、コードとこの資料を突き合わせ、食い違いがあれば直す |

## 9. 設計書にない判断

「外から見えるか」が「はい」のものはない（API の返す値・メッセージ・状態コードは変えない）。

| No. | 判断 | 理由 | 外から見えるか | 人の確認 |
|---|---|---|---|---|
| 1 | 各 API の詳細設計の7章の表は、**書き直さず**、先頭に読み替えの注を足す。Criteria クラスのメソッドの正本は、この資料にする | 7章の表は「Mapper のメソッド」を軸に、使う所・条件・列を細かく書いていて、書き直すと、同じ内容が2か所（7章とこの資料）に分かれ、食い違いやすい。Criteria クラスは、複数の API が同じメソッドを使うので、1か所にまとめるほうが「同じ条件を書き写さない」決まりに合う。common.md 3.22 は「7章を Criteria クラスのメソッドの表に直す」と書いたが、この形に変えるのを提案する | いいえ | 済（2026-12-07。「それで良い」） |
| 2 | テーブルを使わない A-08 の `HealthCustomMapper` に、`HealthCriteria` を作る（「テーブルごとに1つ」の例外） | 5章の決まり（ServiceImpl は Mapper を直接使わない）に、例外を作らないため。4.1 の `HealthCustomMapper` も、同じ理由でテーブルがなくても作っている | いいえ | 済（2026-12-07。「つくってよいです」） |
| 3 | `findById` は、**削除済みを「ない」として扱う**。今 `selectByPrimaryKey` で読んでいる所は、`findById` に変える。次の2通りで、今の動きは変わらない：①今、読んだあとに `deleted_at` を自分で見て「ない」と扱っている所（A-07・PasswordLinkVerifier・CategoryVersionMatchesCheck・EquipmentManagedCheck）は、`findById` の null と同じ動きになる。②今、行を FOR UPDATE・FOR SHARE で押さえてから読んでいる所（K-03・K-04・C-03・C-06・B-03）は、押さえた行は削除されていないので、同じ行が読める。削除済みも読む所だけ、名前に `IncludingDeleted` を付ける（Role の2つ、users・categories の名前の一覧用の2つ、3章の例外の表の2つ） | メソッドを減らし、`IncludingDeleted` を、本当に削除済みを読む所だけに限るため。今の動きは変わらない | いいえ | 済（2026-12-07。「このままでよい」） |
| 4 | `LoginRememberMe`・`LoginFailureRecorder` が今 `selectByPrimaryKey` で読んでいるのを、`findById`（削除済みを除く）に変える | 動きは変わらない（LoginFailureRecorder は、`incrementFailedLoginCount` が削除済みの行を数えないので、削除済みのユーザには届かない。LoginRememberMe は、ログインしたばかりの削除されていないユーザだけに呼ぶ）。strict に「動きを変えない」なら IncludingDeleted を足す案もある | いいえ | 済（2026-12-07。「このままでよい」（No.3 と同じ答え）） |
| 5 | 1つの MR にまとめるときの確かめは、「今あるテストが、1つも変えずに全部通ること」と、ArchitectureTest の例外の一覧が空に近づくこと。**新しい Criteria のメソッド単体のテストは、この MR に入れない**（ZPOP-454） | 工程の分け方（CLAUDE.md 11章）。実装の MR にテストを入れない | いいえ | 済（2026-12-07。「よい」（ZPOP-454 で65件を書いて、マージ済み）） |
| 6 | 0件の分け方（空のリストを `IN` に渡さない）は、Criteria クラスの中でも守る。呼ぶ側の今の分け方は、消さずに残してよい | 今のコードの直し量を小さくし、動きを変えないため。二重になるだけで、害はない | いいえ | 済（2026-12-07。「残してよい」） |
| 7 | 3章の例外の表のとおり、`listIdsByNameContainingIncludingDeleted`・`findIdByIdForUpdateIncludingDeleted` は名前に `IncludingDeleted` を付け、`lockAccount`・`resetFailedLoginCount`（今の SQL が `deleted_at` を条件にしない書き換え）は、動きを変えないため、付けずに表で説明する | 3.22 の決まり（`deleted_at` の条件をいつも付ける。例外は名前に `IncludingDeleted`）と、今の SQL を、両方守るため。書き換えのメソッドに `IncludingDeleted` を付けると、読みにくい | いいえ | 済（2026-12-07。「このままでよい」） |
| 8 | 3.22 にない動詞を使う：`mark…`（`markConfirmed`・`markReturned`・`markUsed`）、`lockAccount`、`incrementFailedLoginCount`、`resetFailedLoginCount`、`updatePassword`・`changePassword`（今の手で書く Mapper の名前に合わせた）、`revokeActiveByUserId`、`deleteAll`・`deleteByUsername`・`deleteBySeries`、`ping`。意味の近い `markDeleted`（3.22）に合わせ、書き換える動きが分かる名前にした。java.md の名前の表に足す（8章） | 3.22 の動詞（find・list・exists・count・insert・update・markDeleted）では、これらの動きを正確に表せないため。名前の決まり自体が、AI の案（common.md 10章 No.31） | いいえ | 済（2026-12-07。「当てはまらないものはそちらで名前を決めてしまっていいです」） |
| 9 | `PasswordTokenCriteria#deleteAll()`（条件なしの全件削除）は、テスト用の部品（`PasswordLinkTestSupportService`）だけが呼ぶ。今と同じく、その部品が `app.test-support.enabled` のときだけ動く守りに任せ、**呼べる所を ArchitectureTest で縛ることはしない** | 今の動きを変えないため。メソッドが本番のクラスにも載っていても問題ない、と人が判断した | いいえ | 済（2026-12-07。「本番用に残っていても問題なさそう」） |
| 10 | 1つの MR で、common 24・dao.criteria 新規 9・担当が相手かもしれない api 20 を変える（8章の「2人で相談が必要な変更」）。人が決めた：1つの MR にまとめること、そのために common・dao.criteria・担当が相手かもしれない api をまとめて変えること（2026-12-07。「変えてよいです」） | CLAUDE.md 9章 | いいえ | 済（2026-12-07） |

## 変更履歴

| 版 | 日付 | 内容 |
|---|---|---|
| v1.0 | 2026-12-07 | 初版（ZPOP-452）。Criteria クラス11個とメソッドの一覧、直す44クラスの対応表を書いた。独立レビュー（design-review）の指摘を直した：削除済みの扱いの例外の表（3章）、version と空のリストの例外（2章）、2人で相談が必要な変更（8章）、ZPOP-454 の観点（6章）、判断 No.3・7〜10 |
| v1.1 | 2026-12-07 | 人の確認が済んだものを「済」にした：判断 No.1（7章を書き直さず criteria.md を正本にする）、No.9（deleteAll を縛らない）、No.10（common・dao.criteria・api をまとめて変える）、No.8（3.22 にない動詞の名前）、No.2（HealthCriteria を作る）。No.3〜7 は、まだ（MR の「とくに確認してほしい点」に書く） |
| v1.2 | 2026-12-07 | 人の確認が済んだものを「済」にした：判断 No.3・4（`findById` は削除済みを「ない」として扱う。`LoginRememberMe`・`LoginFailureRecorder` もそのまま）、No.5（新しいテストは実装の MR に入れず、単体テストで書く。ZPOP-454 で65件を書いた）、No.6（空のリストの確認が、呼ぶ側と二重でも残してよい）、No.7（`lockAccount`・`resetFailedLoginCount` に `IncludingDeleted` を付けない）。この資料の判断 No.1〜10 は、これで全部「済」（common.md 10章 No.30・31 の人の確認は、別） |
| v1.3 | 2026-12-12 | C-04（ZPOP-71。ZPOP-193）で、EquipmentCriteria に updateByIdAndVersion を足した（4.4）。A-06 の順番（ユーザの行を先に）・K-04 の備品を数える読み（普通の読み方）を、デッドロックを許さない決まり（common.md 3.23）に合わせて直した（5章・6章。コードの直しはServer の MR #63（Draft））。ほかは変えていない |
| v1.4 | 2026-12-13 | H-06（ZPOP-99。ZPOP-306）の実装で、PermissionCriteria に `listAllOrdered()` を足した（4.6）。H-06 は新しい API なので、5章の「直す44クラス」の数は変えていない。8章の表の、まだ実装がない API の行から H-06 を外した（実装したため）。ほかは変えていない |
| v1.5 | 2026-12-13 | B-02（ZPOP-64。ZPOP-166）の実装で、LoanCriteria に `insert(Loan row)` を足した（4.5）。B-02 は新しい API なので、5章の「直す44クラス」の数は変えていない。8章の表の、まだ実装がない API の行から B-02 を外した（実装したため）。ほかは変えていない |
| v1.6 | 2026-12-13 | B-05（ZPOP-67。ZPOP-178）の実装で、EquipmentCriteria に `countAvailableBySearch`・`listAvailableBySearch` を足した（4.4）。B-05 は新しい API なので、5章の「直す44クラス」の数は変えていない。8章の表の、まだ実装がない API の行から B-05 を外した（実装したため）。ほかは変えていない |
| v1.7 | 2026-12-19 | D-01（ZPOP-76。ZPOP-213）の詳細設計で、UserCriteria に `listIdsByNameOrEmailContainingIncludingDeleted`、EquipmentCriteria に `listIdsByManagementNoContainingIncludingDeleted`・`listByIdsIncludingDeleted`、LoanCriteria に `countBySearch`・`listBySearch` を足した（4.1・4.4・4.5。5.1 の行も）。D-01 は新しい API なので、5章の「直す44クラス」の数は変えていない |
| v1.8 | 2026-12-19 | D-02（ZPOP-77。ZPOP-217）の詳細設計で、LoanCriteria に `listByEquipmentId`・`updateByIdAndVersion` を足した（4.5。5.1 の行も）。D-02 は新しい API なので、5章の「直す44クラス」の数は変えていない |
| v1.9 | 2026-12-19 | D-03（ZPOP-78。ZPOP-221）の詳細設計で、LoanCriteria に `markDeleted` を足した（4.5。5.1・5章の注意の表の行も）。D-03 は新しい API なので、5章の「直す44クラス」の数は変えていない |
| v1.10 | 2026-12-19 | G-03（ZPOP-89。ZPOP-265）の詳細設計で、UserCriteria に `existsByUserCode`・`insert`、RoleCriteria に `findDefault` を足し、`findByEmail` の使う所に G-03 を足した（4.1・4.6。5.1 の行も）。G-03 は新しい API なので、5章の「直す44クラス」の数は変えていない |
| v1.11 | 2026-12-19 | G-02（ZPOP-88。ZPOP-261）の詳細設計で、UserCriteria に `existsById` を足し、`findById` の使う所に G-02 を足した（4.1。5.1 の行も）。G-02 は新しい API なので、5章の「直す44クラス」の数は変えていない |
| v1.12 | 2026-12-20 | ZPOP-467（障害：G-03 の LockTest でデッドロック）：4.2 の PasswordTokenCriteria#revokeActiveByUserId を、2段階（ロックをかけない普通の読みで id を集め、あるときだけ主キー指定で書き換える）に直した。名前・引数・返す値の型は変えない。使う所（PasswordLinkIssuer）も変えない |
| v1.13 | 2026-12-23 | H-01（ZPOP-94。ZPOP-285）の詳細設計で、UserCriteria に `countGroupByRoleId`、RoleCriteria に `listAllOrdered`、RolePermissionCriteria に `listByRoleIds` を足した（4.1・4.6。5.1 の行も）。H-01 は新しい API なので、5章の「直す44クラス」の数は変えていない |
| v1.14 | 2026-12-25 | H-03（ZPOP-96。ZPOP-293）の詳細設計で、RoleCriteria に `existsByName`・`insert`、RolePermissionCriteria に `insertAll` を足し、`listByCodesOrdered` の使う所に H-03 を足した（4.6。5.1 の行も）。H-03 は新しい API なので、5章の「直す44クラス」の数は変えていない |
| v1.15 | 2026-12-25 | H-04（ZPOP-97。ZPOP-297）の詳細設計で、RoleCriteria に `findById`・`findIdByIdForUpdate`・`updateByIdAndVersion`、RolePermissionCriteria に `listRoleIdsByPermissionCode`・`deleteByRoleIdAndCodes` を足した（3章・4.6。5.1 の行も）。H-04 は新しい API なので、5章の「直す44クラス」の数は変えていない |
| v1.16 | 2026-12-25 | H-05（ZPOP-98。ZPOP-301）の詳細設計で、UserCriteria に `countByRoleId`、RoleCriteria に `markDeleted` を足した（4.1・4.6。5.1 の行も）。H-05 は新しい API なので、5章の「直す44クラス」の数は変えていない |
| v1.17 | 2026-12-25 | ZPOP-471（障害。ZPOP-472）：RoleCriteria に `findIdByIdForShare` を足した（4.6。5.1 の行も） |
| v1.18 | 2026-12-25 | E-01（ZPOP-79。ZPOP-225）の詳細設計で、EquipmentCriteria に `listManagedExcludingIds` を足した（4.4。5.1 の行も）。v1.16・v1.17 は、先に出した H-05・G-03 の MR の版 |
| v1.19 | 2026-12-25 | G-06（ZPOP-92。ZPOP-277）の詳細設計で、5.1 に G-06 の行を足し、「使う所」に G-06 を足した（新しいメソッドはない） |
| v1.20 | 2026-12-28 | E-02（ZPOP-80。ZPOP-229）の詳細設計で、EquipmentCriteria に `listByManagementNos` を足し、`listByIdsForUpdate`・`markConfirmedByIds` の「使う所」に E-02 を足した（5.1 の行も） |
| v1.21 | 2027-01-01 | ZPOP-309：H-03 が `findDefault`・`findIdByIdForShare` を使うようにした（4.6・5.1） |
| v1.22 | 2027-01-01 | I-01（ZPOP-100。ZPOP-309）の詳細設計で、UserCriteria に `listByUserCodes`・`listByEmails` を足し、`insert`・RoleCriteria の「使う所」に I-01 を足した（5.1 の行も） |
| v1.23 | 2027-01-01 | ZPOP-417：Slack催促の定期実行の詳細設計で、ReminderRunCriteria・ReminderLogCriteria・ReminderLogItemCriteria を足した（3章・4.8）。今あるメソッドの「使う所」に、催促を足した（4.1・4.3〜4.5） |
| v1.24 | 2027-01-01 | ZPOP-233：E-03 の詳細設計で、ReminderRunCriteria に `findLatest` を足した（4.8） |
| v1.25 | 2027-01-01 | ZPOP-237：E-04 の詳細設計で、ReminderLogCriteria に `countBySearch`・`listBySearch`、ReminderLogItemCriteria に `listByLogIds` を足した（3章・4.8） |
| v1.26 | 2027-01-01 | ZPOP-313：I-02 の詳細設計で、CategoryCriteria の `listAllOrdered`・`findByIdForUpdate`、EquipmentCriteria の `insert`・`listByManagementNos` の「使う所」に I-02 を足した（4.3・4.4・5章。足すメソッドはない）。K-02 v2.3 の分として、EquipmentCategoryEntryItemServiceImpl の「使う所」に、`listAllOrdered` → `findByIdForShare` を足した |
| v1.27 | 2027-01-02 | ZPOP-489：5章の K-02 の行の「コードは I-02 の実装の前に直す」を、直した課題（ZPOP-491）に書き換えた |
| v1.28 | 2027-01-02 | ZPOP-313：I-02 の詳細設計の修正（v1.1）で、CategoryCriteria に `listAllOrderedById` を足すと決めた（4.3・5章） |
| v1.29 | 2027-01-02 | ZPOP-317：I-03 の詳細設計で、UserCriteria に `listAll`、LoanCriteria に `listByEquipmentIds` を足し、使う所に I-03 を足した（4.1・4.4・4.5・5章） |
| v1.30 | 2027-01-02 | ZPOP-273：G-05 の詳細設計で、UserCriteria に `markDeleted`、PersistentLoginCriteria に `listByUsername`・`deleteBySeriesIn` を足し、使う所に G-05 を足した（4.1・4.7・5章） |
| v1.31 | 2027-01-02 | ZPOP-498（障害 ZPOP-497）：UserCriteria に `listIdsByIdsForShare` を足した（4.1・5章） |
| v1.32 | 2027-01-02 | ZPOP-269：G-04 の詳細設計で、UserCriteria に `updateProfileByIdAndVersion` を足した（4.1・5.1） |
| v1.33 | 2027-01-02 | ZPOP-274：「権限を管理する」を持つ人を数える部品 `PermissionManagerCounter` を足したので、使う所を直した（4.1・4.6・5章。メソッドは変えていない） |
