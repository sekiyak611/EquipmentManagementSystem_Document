# 詳細設計：共通部品（common）と基盤

| 項目 | 内容 |
|---|---|
| 版 | v1.62 2027-01-03 |
| Jira | ZPOP-193（3.23）、ZPOP-21（雛形：サーバー）、ZPOP-22（雛形：画面）、ZPOP-122（テーブルと最初のデータ）、ZPOP-55・56・57・103（ログインの最小限）、ZPOP-121（S-19 エラー）、ZPOP-123（Slack送信の部品）、ZPOP-124（アカウントロック。common.passwordlink）、ZPOP-72・ZPOP-197（C-05。警告・親の ServiceInDto・メッセージのコード。3.21）、ZPOP-447・ZPOP-448（ユーザID）、ZPOP-456（開発用の備品。4章）、ZPOP-198（Criteria クラス。3.22）、ZPOP-467（3.14・3.23：前のリンクを無効にする書き方のデッドロックの直し。子：ZPOP-468 詳細設計）、ZPOP-487（日付の確かめを common/format に移す）、ZPOP-488（CSV を送る画面の部品。11.11） |
| もとにした設計書 | internaldesign/API設計.md v1.1 の2章・6章・7章、externaldesign/基本設計書.md v1.5 の4・5・6・9章、externaldesign/画面設計.md 1章・9章、externaldesign/画面一覧.md 7章、CLAUDE.md 3〜5章 |

## 1. 概要

全部の機能が使う土台。この資料には、ZPOP-21・22・122・55〜57・103 で作った次のものを書く。

| まとまり | 中身 | 状態 |
|---|---|---|
| 起動の入口・組み立ての設定 | EquipmentApplication、build.gradle、settings.gradle | 作成済み（ZPOP-21） |
| common.config | 設定値の読み込み、時計 | 作成済み（ZPOP-21） |
| common.security | Spring Security の設定、CSRF対策、ログイン状態の持ち方 | 作成済み（ZPOP-21。ログイン状態の持ち方は ZPOP-55〜57。3.10）。ログインそのものは auth |
| common.error | 返す値の形、エラーの返し方 | 作成済み（ZPOP-21） |
| 設定ファイル | application.yml ほか、secret.example.yml | 作成済み（ZPOP-21） |
| ログの設定 | logback-spring.xml | 作成済み（ZPOP-21） |
| テスト用の部品 | TestFlywayConfig、CsrfTestHelper | 作成済み（ZPOP-21） |
| common.slack | Slack送信の部品と、テスト用の偽物・送った内容を読み出すAPI | 作成済み（ZPOP-123。3.13） |
| common.csv | CSVの読み書き | 書く側（CsvWriter。3.24）と読む側（CsvReader。3.25）、日付の読み方（CsvDates。3.26）は作成済み |
| common.calendar | 祝日・催促日の計算、「今月確認済み」の判定 | 作成済み（「今月確認済み」の判定：2026-11-11。3.11。祝日と催促日の計算：ZPOP-126。3.18） |
| common.passwordlink | パスワード設定用のリンク | 作成済み（ZPOP-124。3.14。リンクを作るところまで。A-04・A-05・A-06 ほかが使う） |
| common.security（パスワードの決まり） | よく使われるパスワードの照らし合わせ（PasswordBlocklist）と、形式のチェック用の印（common.validation の NewPasswordFormat・PasswordConfirmed） | 作成済み（ZPOP-60。3.15。A-06・A-07 が使う） |
| common.security（ログインしたままにする） | 60日間ログインしたままにする仕組み（RememberMeTokenRepository・RememberMeUserDetailsService・LoginRememberMe・RememberMeLoginFilter） | 作成済み（ZPOP-125。3.17。A-01・A-02・A-06・A-07 が使う） |
| common.web | 組み立てた画面（Client）をサーバーから配る | 作成済み（ZPOP-22）。3.9 |
| テーブルと最初のデータ | Flyway の SQL（db/migration） | 作成済み（ZPOP-122）。詳細設計 [テーブル.md](テーブル.md) |
| common.constant | Enum（決まった値だけを持つ型）をまとめる場所 | 作成済み（2026-11-04）。今は HealthState だけ。各機能が足していく（2.3） |
| 画面（Client）の共通部品 | common/api、common/components、common/format、common/theme | 作成済み（ZPOP-22）。11章。common/auth は ZPOP-55〜57・103 で作った（11.9） |

ここに書く名前の意味は次のとおり。

- **Bean**（ビーン）：Spring が作って管理する部品のこと。`@Component`・`@Service` などを付けたクラスや、`@Bean` を付けたメソッドが返すものが Bean になる。
- **フィルター**：すべてのリクエスト（画面からの呼び出し）が controller に届く前に通る、関所のような部品。
- **プロファイル**：開発（dev）・テスト（test）・本番（prod）で設定を切り替える、Spring Boot の仕組み。
- **内部ID と ユーザID**：users の主キー（users.id。画面に出さない）を「内部ID」と呼ぶ（loginUserId・userId・created_by・updated_by・貸出履歴の借用者）。人が見分けるために画面に出す、総務が入力するIDを「ユーザID」と呼ぶ（users.user_code。API では userCode。データ設計 5.1。2026-12-06）。

## 2. クラス構成

パッケージの頭の `jp.co.highjunk.equipment` は省いて書く。

### 2.1 本体（src/main）

| パッケージ | クラス・ファイル | 役割 |
|---|---|---|
| （いちばん上） | EquipmentApplication | アプリを起動する入口。設定値のクラス（@ConfigurationProperties）を自動で探す。UserDetailsServiceAutoConfiguration は使わない（10章の5） |
| common.config | AppProperties | 設定値（application.yml の `app:` の下）を読み込む入れ物。起動時に値の入力チェックをする |
| common.config | ClockConfig | 日本時間の時計（java.time.Clock）を Bean として1つ用意する |
| common.config | InitialAdminEmailCallback | Flyway が当て始める前に、最初の総務の担当者のメールアドレス・ユーザIDの設定があるかを確かめる（ZPOP-122・ZPOP-448。詳細設計 [テーブル.md](テーブル.md) 5章） |
| common.security | SecurityConfig | Spring Security の設定。ログインなしで呼べるAPI、CSRF対策、401・403の返し方 |
| common.security | CsrfCookieFilter | どのリクエストでも、CSRFの合言葉をクッキー（XSRF-TOKEN）で渡すフィルター |
| common.security | LoginUserId | 「ログインしている人の内部IDを持つもの」を表す決まり（インターフェース）。LoginUser がこれを持つ |
| common.security | LoginUser・LoginUserRefresher・LoginRefreshFilter・LoginSession | ログイン状態の持ち方（3.10。ZPOP-55・56・57） |
| common.error | UnauthorizedException | 401 と文を返す（6章。ZPOP-55） |
| common.calendar | MonthlyConfirmationRule | 「今月確認済み」の判定（3.11） |
| common.calendar | HolidayCalendar・ReminderCalendar | 祝日・平日の判定、催促日の計算（25日。土日祝日なら前の平日）（ZPOP-126。3.18） |
| common.equipment | EquipmentSummary・EquipmentSummaryAssembler／MyLoanList・MyLoanItem・MyLoanListAssembler | 備品の一覧の1件の形（3.12）／自分が借りている備品の一覧と今月の確認の案内（3.19。ZPOP-63。B-01・B-04） |
| common.constant | PermissionCode・HomePage | 権限項目のコード（データ設計 5.3）、ログイン後の最初の画面（API設計 4.2） |
| common.error | ApiResponse | 返す値の形（status・message・data・errors）。ok・created・accepted・error で作る |
| common.error | ErrorItem | errors の1件（field・row・managementNo・message） |
| common.error | ApiMessages | message に入れる決まった文 |
| common.error | ErrorMessages | エラー・警告の文を、コード（E00022 など）から取り出す。コードが errormessage.properties になければ、渡された文字をそのまま文として返す（3.21） |
| common.error | ApiException | 各機能が投げるエラーのもと（番号・文・errors を持つ） |
| common.error | BusinessRuleException | 決まりに合わない操作（400） |
| common.error | NotFoundException | 見つからない（404） |
| common.error | ConflictException | ぶつかった（409） |
| common.error | ForbiddenException | ほかの人の貸出・備品は操作できない（403。ZPOP-65 で足す。3.20） |
| common.error | CsvErrorException | CSVの行のエラー（400） |
| common.error | ServiceUnavailableException | 動いていない（503。A-08） |
| common.error | WarningException・WarningData | 警告（実行する前に、画面に確かめるもの）。Validator が WarningException（警告のコードの配列を持つ）を投げ、GlobalExceptionHandler が 200 と WarningData（warning・messages）で返す（3.21。API設計 2.4.1） |
| common.error | GlobalExceptionHandler | controller・service で起きたエラーを、返す値の形に変える |
| common.error | ApiResponseWriter | controller の外（Spring Security の中）で、返す値の形を書き出す |
| common.web | SpaWebConfig | 組み立てた画面のファイルを配る。画面のアドレス（/loans など）で開かれたときは index.html を返す（3.9） |
| common.passwordlink | PasswordLinkIssuer・IssuedPasswordLink・PasswordLinkTokens | パスワード設定用のリンクを作る（合言葉を作る・ハッシュで保存する・前のリンクを無効にする・アドレスを作る）（3.14） |
| common.passwordlink | PasswordChangedNotifier | パスワードが変わったことを本人にDM（④）で知らせる（ZPOP-60。A-06・A-07 が使う。3.15） |
| common.passwordlink | PasswordLinkTestSupportController・PasswordLinkTestSupportService・PasswordLinkTestSupportRequest・PasswordLinkTestSupportIssued | テスト用：パスワード設定用のリンクを、用途を指定して作る・全部消す API（`POST`・`DELETE /api/test-support/password-links`）。`app.test-support.enabled` が true のときだけ動く（ZPOP-104。3.14） |
| common.security | PasswordBlocklist | パスワードが、メールアドレス・システム名・よく使われるパスワード（SecLists の10k）と同じかを調べる（3.15） |
| common.security | LoginFailureRecorder・AccountLockNotifier | パスワードを間違えた回数を数える・ロックする・0に戻す／ロックのDM（③）を送る（A-01・A-07 が使う。ZPOP-61。3.16） |
| common.security | RememberMeTokenRepository・RememberMeUserDetailsService・LoginRememberMe・RememberMeLoginFilter | 「ログインしたままにする」（60日間。persistent_logins。3.17。ZPOP-125） |
| common.validation | NewPasswordFormat・NewPasswordFormatCheck、PasswordConfirmed・PasswordConfirmedCheck・PasswordConfirmable | 新しいパスワードの形式のチェック（画面設計 8章）と、確認欄との一致のチェック。RestInDto に付ける（3.15） |
| common.validation | BaseServiceInDto | すべての ServiceInDto の親（abstract）。loginUserId と warningConfirmed を持つ（3.21） |
| common.validation | EquipmentNotLent・EquipmentNotLentCheck | 備品が貸出中でないか（C-05 で足す。Second・BusinessRule。3.21） |
| common.constant | PasswordLinkPurpose | リンクの用途（RESET・REGISTER・LOCK・RESEND。データ設計 5.8 の purpose の値） |
| common.slack | SlackSender・SlackDirectMessage・SlackSendResult | SlackのDMを送る約束（インターフェース）と、1通のDM、送った結果（3.13） |
| common.slack | SlackApiSender・SlackClientConfig | 本物のSlackに送る中身と、Slackにつなぐ部品（3.13）。`app.test-support.enabled` が false のときだけ動く |
| common.slack | FakeSlackSender・SentSlackMessage・SentSlackMessagesResponse・SlackTestSupportController | テスト用の偽物と、送った内容を読み出すAPI（3.13）。`app.test-support.enabled` が true のときだけ動く |
| common.csv | CsvWriter | CSV のファイルの中身を作る（3.24。最初に使うのは E-01） |
| common.csv | CsvReader・CsvFormatException | CSV のファイルの中身を、行と値に分ける／読めないときの例外（3.25。最初に使うのは E-02） |
| common.csv | CsvDates | CSV に書かれた日付を読む（3.26。E-02・I-02・I-03 が使う） |
| common.validation | CsvFile・CsvFileCheck | アップロードする CSV のファイルのチェック（選んでいるか・拡張子・大きさ）。RestInDto に付ける（3.25） |
| common.constant | HealthState | A-08 の state の値（UP）。health の詳細設計に書く。ほかの Enum も、ここに足す |

| ファイル | 役割 |
|---|---|
| build.gradle | 使う部品と版（Slack Java SDK 1.49.0 を ZPOP-123 で足した。10章の14）。ソースの文字コードは UTF-8。テストは test プロファイルで、1つずつ順番に動かす。隣の Client で組み立てた画面（dist）があれば取り込む（3.9） |
| settings.gradle | Gradle のプロジェクト名。フォルダ名と同じ EquipmentManagementSystem_Server にする（10章の11） |
| src/main/resources/application.yml | どの環境でも同じ設定。`spring.messages.basename: errormessage`・`spring.messages.encoding: UTF-8`（3.21） |
| src/main/resources/errormessage.properties | エラー・警告の文を、「コード = 文」の形で持つ（3.21。文の正本はメッセージ一覧） |
| src/main/resources/application-dev.yml | 開発（各自のPC）の設定 |
| src/main/resources/application-test.yml | 自動テストの設定 |
| src/main/resources/application-prod.yml | 本番（AWS）の設定 |
| src/main/resources/logback-spring.xml | ログの形と出し先 |
| secret.example.yml | 秘密の値の書き方の見本（値は空） |

### 2.2 テスト用の部品（src/test。本番には入らない）

| パッケージ | クラス | 役割 |
|---|---|---|
| （いちばん上） | TestFlywayConfig | テストを始める前に、テスト用のデータベースのテーブルを消して作り直す |
| testsupport | CsrfTestHelper | テストで POST・PUT・DELETE を送るときに、画面と同じやり方で CSRF の合言葉を付ける |
| common.error | ErrorTestController | エラーの返し方を確かめるために、わざとエラーを起こすAPI（/api/test-errors/…。アップロードの大きさの上限を確かめる1つだけ、/test-errors/upload） |
| common.web | （src/test/resources/static/index.html） | 画面を配る仕組みを確かめるための、テスト用の index.html |

### 2.3 Mapper・返す値・Enum の置き場所

CLAUDE.md 4.1 のとおり（2026-11-15 に変えた）。Mapper とテーブルの形は dao に、受け取る値・返す値は API のパッケージの中に、Enum は common.constant に置く。

| 置くもの | パッケージ | 例 |
|---|---|---|
| Mapper（MyBatis Generator が作る） | dao.mapper | dao.mapper.UserMapper |
| テーブルの形と Example（MyBatis Generator が作る） | dao.entity | dao.entity.User、dao.entity.UserExample |
| DB の読み書き（条件を絞って読む・書き換える） | dao.criteria | dao.criteria.EquipmentCriteria（3.22。2026-12-07） |
| 手で書く Mapper と、その結果の形 | dao.mapper.custom、dao.entity.custom | dao.mapper.custom.HealthCustomMapper、dao.entity.custom.EquipmentSearchCondition |
| Mapper の XML | src/main/resources/jp/co/highjunk/equipment/dao/mapper/（手で書くものは custom/） | …/dao/mapper/custom/HealthCustomMapper.xml |
| 受け取る値・返す値 | API のパッケージの controller・service・model | api.health.model.HealthRestOutDto |
| Enum | common.constant | common.constant.HealthState |

- MyBatis は、`@Mapper` を付けたインターフェースを、`jp.co.highjunk.equipment.dao.mapper` の下から探す（common.config.MyBatisConfig の `@MapperScan`。dao.mapper.custom も含む）。
- Spring の部品（bean）の名前は、パッケージ込みの名前（`jp.co.highjunk.equipment.dao.mapper.UserMapper`）にしている（FullyQualifiedAnnotationBeanNameGenerator）。同じ名前の Mapper がパッケージ違いでできても、ぶつからないようにするため。テストは common.config.MyBatisConfigTest（テストだけの dao.mapper.namecheck.first・second の SameNameMapper で確かめる）。2026-11-10 に決め、2026-11-15 に探す場所を dao.mapper にした。
- XML は、Mapper と同じパッケージの場所にあれば自動で読み込まれる（`mybatis.mapper-locations` は設定しない）。XML の namespace は、Mapper のクラスの名前にする。
- Enum を JSON で返すと、Enum の名前（例：UP）がそのまま文字になる。API設計の値（例：管理状態の文字）と Enum の名前をそろえる。
- common.constant は common の一部だが、新しい Enum のファイルを足すだけなら、機能の作業の中で足してよい。すでにある Enum を変えるときは2人で相談する（CLAUDE.md 9章）。

## 3. 処理の流れ

### 3.1 リクエストが通る順番

画面からのリクエストは、Spring Security のフィルターを上から順に通り、controller に届く。

```mermaid
flowchart TD
    A[画面からのリクエスト] --> B[SecurityContextHolderFilter<br>セッションからログイン状態を読む]
    B --> B2[LoginRefreshFilter<br>権限項目を読み直す。削除された人などはログアウトさせる（3.10）]
    B2 --> C[CsrfFilter<br>POST・PUT・DELETE の合言葉を確かめる]
    C --> D[CsrfCookieFilter<br>合言葉のクッキーを渡す]
    D --> E[AnonymousAuthenticationFilter<br>ログインしていなければ「名無し」にする]
    E --> G[ExceptionTranslationFilter<br>401・403 を返す係]
    G --> H[AuthorizationFilter<br>ログインが必要なAPIかを確かめる]
    H --> I[controller → service → mapper]
    I -- エラー --> J[GlobalExceptionHandler<br>返す値の形に変える]
```

図に書いていないフィルター（DisableEncodeUrlFilter など）は、Spring Security が自動で入れるもので、この作りには関係しない。

### 3.2 ログインなしで呼べるAPI

| 操作 | アドレス | API |
|---|---|---|
| POST | /api/auth/login | A-01 |
| POST | /api/auth/password-reset-requests | A-04 |
| POST | /api/auth/password-tokens/verify | A-05 |
| POST | /api/auth/password-tokens/use | A-06 |
| GET | /api/health | A-08 |

- `/api/test-support/` で始まるアドレス（3.13。テスト用）は、ログインなしで呼べ、CSRFの合言葉も要らない。`app.test-support.enabled` が false のときは、このアドレスを受け持つ controller がないので、404 になる。
- ほかの `/api/` で始まるアドレスは、ログインが必要。必要な権限項目は、各APIのメソッドに `@PreAuthorize` で書く（CLAUDE.md 5章）。
- `/api/` で始まらないアドレス（画面のファイル）は、だれでも受け取れる（ZPOP-22 で配る）。
- Spring Security が用意するログイン画面・Basic認証・ログアウトは使わない（A-01・A-02 で自分で作った。3.10）。
- 「ログイン前に開こうとしたページ」を覚える仕組み（リクエストキャッシュ）も使わない。画面の移り方は React が決めるため。

### 3.3 CSRF対策（なりすまし対策の合言葉）の流れ

```mermaid
sequenceDiagram
    participant 画面
    participant サーバー
    画面->>サーバー: GET（どのアドレスでもよい）
    サーバー-->>画面: Set-Cookie: XSRF-TOKEN=合言葉
    Note over 画面: クッキーの合言葉を読む<br>（HttpOnly にしていないので読める）
    画面->>サーバー: POST（クッキー XSRF-TOKEN と<br>見出し X-XSRF-TOKEN に同じ合言葉）
    alt 2つが一致する
        サーバー-->>画面: 処理の結果
    else 一致しない・ない
        サーバー-->>画面: 403「この操作を行う権限がありません。」
    end
```

- 設定は Spring Security の `csrf.spa()`（画面（React）向けの設定）を使う。
- Spring Security は、合言葉が使われるまでクッキーを作らない。そのため CsrfCookieFilter で一度値を読み、どのリクエストでもクッキーが作られるようにしている。こうすると、ログイン（A-01）の前でも、画面は合言葉を受け取れる。
- GET は合言葉を確かめない（読むだけの操作なので）。
- **画面は、合言葉がまだないとき、最初の1回だけ合言葉を受け取り、それが終わるまで、どの API の呼び出しも（GET も）出さずに待つ**（障害 ZPOP-443）。クッキーがないリクエストが同時に2つ以上出ると、サーバーはそれぞれに別の合言葉をクッキーで渡し、後から来た応答がクッキーを上書きする。すると、先に読んだ合言葉を見出しに付けた POST と、クッキーの合言葉が食い違い、403 になる（新しいブラウザで、パスワード設定のリンクを開いたときなど）。画面の側の決まりは 11.3 の2。

### 3.4 ログに操作した人を付ける流れ（廃止。2026-12-06）

ログの1行に、操作した人（userId）を付けることは、しない（2026-12-06 に人が決めた）。UserIdLogFilter・LogTestController（/api/test-security/log-user-id）・UserIdLogFilterTest は、作らない。すでに作ってあるものは、消す（別の作業。logback-spring.xml の `userId=` の部分も消す）。

ログの内容（ログインの成功・失敗、ロック、データの変更など）は、API設計 7章のとおり、これまでどおり残す。

CsrfCookieFilter は Bean として登録していない。そのため、「このリクエストではもう動いた」という印の名前を、クラスの名前から作るようにしている（10章の8）。

### 3.5 ログインしていない・権限がないとき

止める場所が2つあり、どちらも返す値の形（API設計 2.4）で返す。

| 止める場所 | 場面 | 返し方 |
|---|---|---|
| フィルター（AuthorizationFilter） | ログインが必要なアドレスを、ログインせずに呼んだ | 401。SecurityConfig の authenticationEntryPoint が ApiResponseWriter で書き出す |
| フィルター（CsrfFilter） | 合言葉がない・違う | 403。SecurityConfig の accessDeniedHandler が ApiResponseWriter で書き出す |
| メソッド（@PreAuthorize） | 必要な権限項目を持っていない | GlobalExceptionHandler が AccessDeniedException を受けて返す。ログインしていなければ 401、ログインしていれば 403 |

### 3.6 エラーを返す値の形に変える（GlobalExceptionHandler）

上から順に当てはまるものを使う。

| 起きたこと | 例 | status | message | errors |
|---|---|---|---|---|
| ApiException の仲間を投げた | 各機能の BusinessRuleException など | その例外の番号 | その例外の文（コードなら、ErrorMessages で文に直す。3.21） | その例外が持つもの（CSVの行のエラーのときだけ） |
| WarningException を投げた | C-05 の Validator（廃棄・不明の備品の削除で、警告を見ていない） | 200 | 処理が正常に完了しました。 | null（data に warning と messages。3.21） |
| JSONの入力チェックの誤り（MethodArgumentNotValidException） | `@NotBlank` に引っかかった | 400 | 入力内容に誤りがあります。 | 入力欄ごと（field・message）。入力欄に結び付かない誤りは field が null |
| アドレスの後ろの値の入力チェックの誤り（HandlerMethodValidationException） | `?page=0` が `@Min(1)` に引っかかった | 400 | 入力内容に誤りがあります。 | 入力欄ごと（field は値の名前） |
| JSONが壊れている・必要な値がない・数字の欄に文字（HttpMessageNotReadableException など3つ） | `{壊れたJSON`、`?page=abc` | 400 | 入力内容に誤りがあります。 | null |
| 権限の確認で止められた（AccessDeniedException） | `@PreAuthorize` | 401 か 403（3.5） | ログインしてください。／この操作を行う権限がありません。 | null |
| ログインが必要（AuthenticationException） | | 401 | ログインしてください。 | null |
| アップロードが、Spring の受け付ける上限を超えた（MaxUploadSizeExceededException） | 10MB を超えるファイル、全体で 11MB を超える送信（3.25） | 400 | 入力内容に誤りがあります。 | file の欄に E00047 の文 |
| Spring が用意したエラーで、番号が400番台（ErrorResponse の仲間） | 存在しないアドレス（404）、使えない操作の種類（405） | Spring が決めた番号 | 404 は「対象が見つかりません。」、400 は「入力内容に誤りがあります。」、ほかは「リクエストの形が正しくありません。」 | null |
| データベースが、デッドロックで処理をやめた（DeadlockLoserDataAccessException。ServiceInDto のチェックの中で起きて、ValidationException などに包まれて届いたときも、原因（cause）をたどって、この行に当てる。待ち時間切れ（1205。CannotAcquireLockException）は、デッドロックではないので、500 のまま） | 設計の見落とし（3.23。起きてはいけない） | 503 | ただいま操作が重なっています。時間をおいて、もう一度お試しください。（E00095。API設計 v1.8） | null。ERROR で「デッドロック（設計の見落とし）」とログに残し、スタックトレースも残す |
| 上のどれでもない | プログラムの不具合 | 500 | 問題が発生しました。時間をおいて、もう一度お試しください。続く場合は総務に連絡してください。 | null |

errors の message も、コード（E00090 など）が渡されたときは、ErrorMessages で文に直してから返す（3.21）。

500 と、デッドロックの 503 のときだけ、エラーの詳しい中身（スタックトレース：どこで起きたかの記録）を ERROR でログに残す。画面には返さない。

### 3.7 設定値の読み込み

1. `application.yml`（どの環境でも同じ）を読む。
2. 起動するときのプロファイルに合わせて、`application-dev.yml`・`application-test.yml`・`application-prod.yml` のどれかを重ねて読む。何も指定しないと dev になる。自動テスト（gradlew test）は build.gradle で test を指定している。
3. Server のフォルダの `secret.yml` があれば読む（`spring.config.import: optional:file:./secret.yml`。optional なので、なくても起動する）。秘密の値は、このファイルにだけ書く。
4. 環境変数があれば、それがいちばん強い（AWSでは環境変数で渡す。例：`SPRING_DATASOURCE_PASSWORD`、`APP_SLACK_BOT_TOKEN`）。
5. `app:` の下の値は AppProperties に入る。起動時に入力チェック（`@NotNull` など）をし、足りなければ起動しない。

`./secret.yml` は、起動したときのフォルダから見た場所。`gradlew bootRun`・`gradlew test` と Eclipse からの起動は、Server のフォルダで動くので、Server のフォルダの `secret.yml` が読まれる。

### 3.8 時計と日時の形

- ClockConfig が、設定値 `app.time-zone`（Asia/Tokyo）の時計を1つ作る。各機能は、この時計を受け取って `LocalDate.now(clock)` のように使う。テストでは、止めた時計に差し替える。
- JSONで返す日付は "2026-11-02"、日時は "2026-11-25T09:00:00+09:00" の形（`spring.jackson.time-zone: Asia/Tokyo`）。
- データベースとのやり取りも日本時間にそろえる（4章の接続の設定）。

### 3.9 組み立てた画面を配る（common.web.SpaWebConfig）

API設計 2.1 のとおり、画面とAPIを同じアドレスで出す。

**本番（AWS）**
1. 人が Client で `npm run build` を動かす。組み立てた画面が Client の `dist` フォルダにできる。
2. 人が Server で `gradlew bootJar` を動かす。build.gradle が、隣の `../EquipmentManagementSystem_Client/dist` の中身を、Server の `static` フォルダとして jar に入れる。dist がなければ何も入れない（エラーにはしない）。
3. Spring Boot が、`static` の中のファイルを配る。

**アドレスごとの返し方**

| アドレス | 返すもの |
|---|---|
| `/api/` で始まる | API（ほかの章のとおり）。見つからなければ 404 の JSON |
| ファイルが `static` にある（例：`/assets/index-xxxx.js`） | そのファイル |
| 名前に「.」を含むのに、ファイルがない（例：`/assets/なし.js`） | 404（画面のファイルの取り違えに気づけるように） |
| それ以外（例：`/`、`/loans`、`/equipment/12`） | `index.html`。画面の切り替えは React が行うため、どのアドレスで開いても同じ index.html を返す |

**開発中** は、画面を Vite の開発用サーバー（http://localhost:5173）で開く。`/api` の呼び出しは、Vite が Spring Boot（http://localhost:8080）に回す（11.3）。Server の `static` は使わない。

### 3.10 ログインの部品（common.security。ZPOP-55・56・57）

ログインそのもの（メールアドレスとパスワードの確かめ）は A-01（api.auth.login。詳細設計 [auth/auth.md](auth/auth.md)）が行う。common には、どの API も使う「ログイン状態の持ち方」と、2つ以上の API で使う処理・API でない処理を置く（CLAUDE.md 4.1）。

| クラス | 役割 |
|---|---|
| LoginUser | セッションに入れる「ログインしている人」。内部ID（userId）と、ログインした日時（loggedInAt）だけを持つ。LoginUserId を実装する |
| LoginUserRefresher | APIを呼ぶたびに、ログインしている人の今の権限項目を返す約束（インターフェース）。返せない（削除された、session_valid_after より前のログイン）ときは空を返す。中身は LoginUserRefresherImpl |
| LoginUserRefresherImpl | LoginUserRefresher の中身。dao の UserMapper・RolePermissionMapper で読み直す。API でない処理なので common に置く（2026-11-15 に auth から移した） |
| LoginUserInfoAssembler・LoginUserInfo | ユーザの行（dao.entity.User）から、ログインしている人の情報（userCode を含む。2026-12-06）と権限項目（API設計 4.2 の形。権限項目は sort_order の順）を作る。A-01・A-03 が自分の RestOutDto に写す（2026-11-15 に、A-03 の MeService#toMeResponse から移した） |
| LoginRefreshFilter | `/api/` で始まるリクエストのたびに LoginUserRefresher を呼ぶフィルター。空なら、セッションを捨ててログインしていない扱いにする（→ ログインが要る API は 401）。そうでなければ、今の権限項目でログイン状態を作り直す（そのリクエストの間だけ。権限の変更が次の操作から効く。API設計 2.2）。データベースを読めなかったときは、controller の外なので GlobalExceptionHandler を通らないため、ここで 500 を 2.4 の形で返す（ApiResponseWriter） |
| LoginSession | ログインを始める（start）・終える（end）。start：セッションの番号を変え（すでにあれば）、LoginUser と権限項目のログイン状態をセッションに保存し、XSRF-TOKEN を作り直す。end：ログに「ログアウトしました」を残し、セッションを捨て、XSRF-TOKEN を作り直す |
| SecurityConfig（変更） | PasswordEncoder（bcrypt）・SecurityContextRepository（セッションにログイン状態を入れる部品）・CsrfTokenRepository（XSRF-TOKEN のクッキーを扱う部品）を、ほかの部品から使えるように用意する。LoginRefreshFilter を、セッションからログイン状態を読んだすぐあと（SecurityContextHolderFilter の後ろ）に置く |

**ほかの機能での使い方**

- ログインしている人の内部IDは、controller の引数に `@AuthenticationPrincipal LoginUserId user` と書いて、`user.getUserId()` で取る。
- パスワードの照らし合わせ・変換は、PasswordEncoder を受け取って使う（bcrypt。基本設計書 5章）。
- テストでログインした状態を作るときは、A-01 を呼んでセッション（MockHttpSession）を受け取るか、`authentication(...)` で LoginUser を入れる（9章）。
- ログインを始める・終える（LoginSession#start・end）は、Web のセッションを扱う仕事なので、A-01・A-02 の Controller から呼ぶ（Service に HttpServletRequest を渡さないため。auth.md 4章の No.6）。CLAUDE.md 5章の「controller は service を呼ぶだけ」の例外として、2026-11-10 に CLAUDE.md 5章に書いた。

**あとのタスクへの申し送り**

- ログインしたままにする（ZPOP-125）：**3.17 で作成済み**。RememberMe で作ったログイン状態を LoginUser に置き換えるフィルター（RememberMeLoginFilter）を、LoginRefreshFilter の前に置いた。
- パスワードの設定・変更（ZPOP-60・61）：session_valid_after は DATETIME（秒まで）、LoginUser の loggedInAt はもっと細かい。**ZPOP-60 で決めた：LoginUserRefresherImpl が、loggedInAt を秒までにそろえて（切り捨て）比べる。session_valid_after には、今を秒までにそろえて入れる**（A-06 の12章 No.1。同じ1秒の中のログインは切らない）。A-07 も同じ。

### 3.11 「今月確認済み」の判定（common.calendar.MonthlyConfirmationRule）

写したもと：機能一覧.md v1.0 の1章（言葉の決まり「今月確認済み」）・4章（F-05）

- 今月確認済み＝最終確認日の月が今月であること。最終確認日が未記入、または先月以前なら「未確認」（今のExcelで最終確認日が黄色になる状態）。
- 使う機能：equipment（C-01 の絞り込みと confirmedThisMonth。C-06）、mine（B-01）、confirmation、reminder（催促の対象）。どの機能もこの部品を使い、書き写さない（CLAUDE.md 5章）。
- 今日の日付は時計（ClockConfig の Clock。日本時間）から取る。

| メソッド | 返すもの | 使い方 |
|---|---|---|
| firstDayOfThisMonth() | 今月の1日（LocalDate） | SQL で「last_confirmed_on >= 今月の1日」なら今月確認済み、「last_confirmed_on IS NULL OR last_confirmed_on < 今月の1日」なら未確認、と比べるときに渡す。最終確認日は今日より後にならない（「確認した」はその日の日付を入れる。機能一覧 F-07）ので、「1日以降」は「今月」と同じ |
| isConfirmedThisMonth(LocalDate lastConfirmedOn) | 今月確認済みなら true（null は false） | 読んだ行ごとに、返す値の confirmedThisMonth などを決めるときに使う |

- 祝日の取り込みと催促日の計算（25日。土日祝日なら前の平日）は、ZPOP-126 でこのパッケージに足した（3.18）。

### 3.12 備品の一覧の1件の形（common.equipment。2026-11-15）

| クラス | 役割 |
|---|---|
| EquipmentSummary | 備品の一覧の1件の形（C-01 の items の1件。id・managementNo・categoryName・maker・model・status・loanStatus・borrowerName・lastConfirmedOn・confirmedThisMonth） |
| EquipmentSummaryAssembler | 備品の行（dao.entity.Equipment）と「備品のID → 借用者の内部ID」から EquipmentSummary を作る。種別の名前と借用者の氏名は、dao の CategoryMapper・UserMapper の selectByExample（andIdIn）でまとめて読む（削除済みも読む）。今月確認済みかは MonthlyConfirmationRule（3.11） |

- C-01・C-06 で使うので common に置く（API どうしは使い合わない。CLAUDE.md 4.1）。各 API は、EquipmentSummary を自分の RestOutDto に写して返す。

### 3.13 Slack送信の部品（common.slack。ZPOP-123）

写したもと：基本設計書.md v1.5 の6章（Slack連携の方式）、画面設計.md v1.1 の9章（SlackのDMの文面）、API設計.md v1.1 の5章・6章（テストでは偽物、ボットトークン、テスト用の切り替え）

- 役目：ユーザに登録したメールアドレスで Slack のユーザーを探し、そのユーザーにアプリからDMを送る。DMの文面（画面設計 9章の①〜⑧）は、送る機能が作って渡す。この部品は文面を持たない。
- 使う機能：パスワード関係（A-04、A-01 のロック、A-06・A-07、G-03・G-06）と、催促（ZPOP-127）。見張り役（monitor）は Server の部品を使わない（CLAUDE.md 4.2）ので、使わない。
- **Slack の呼び出しは `@Transactional` の中で行わない**（CLAUDE.md 5章）。書き込みが確定してから呼ぶ。呼ぶ側の決まり。

| クラス | 役割 |
|---|---|
| SlackSender | DMを送る約束。`SlackSendResult sendDirectMessage(String email, SlackDirectMessage message)`。**例外を投げない**（失敗は結果の値で返す） |
| SlackDirectMessage | 1通のDM。title（見出し）と body（本文）を持つ。Slack に送る文は、見出しを太字にして、空行をはさみ、本文を続けた形（`*見出し*` ＋ 空行 ＋ 本文） |
| SlackSendResult | 送った結果。SENT（送れた）、USER_NOT_FOUND（そのメールアドレスの Slack のユーザーが見つからない）、FAILED（そのほか。トークンが未設定、Slack が断った、通信の失敗） |
| SlackApiSender | 本物。下の「本物の流れ」のとおり |
| SlackClientConfig | Slack にそのトークンでつなぐ部品（Slack Java SDK の MethodsClient）を、Bean として1つ用意する |
| FakeSlackSender | 偽物。Slack には送らず、送った内容を記録（SentSlackMessage）にためる。結果は、いつも SENT。記録を読む（findAll）・空にする（clear）。記録は、送った順で、メモリの中だけに持つ |
| SentSlackMessage | 記録の1件。email（宛先のメールアドレス）、title、body、sentAt（送った日時。時計 ClockConfig の日本時間） |
| SentSlackMessagesResponse | 読み出しAPIが返す data。messages（記録の一覧。古い順） |
| SlackTestSupportController | 送った内容を読み出すAPI（下の表） |

**本物・偽物の切り替え**：`app.test-support.enabled`（API設計 6章「テスト用の切り替え」。テストのプロファイルだけ true）で決める。true のとき FakeSlackSender と SlackTestSupportController だけが Bean になり、false（本番・開発）のとき SlackApiSender と SlackClientConfig だけが Bean になる（`@ConditionalOnProperty`）。

**本物の流れ**（SlackApiSender#sendDirectMessage）

1. ボットトークン（`app.slack.bot-token`）が空なら、Slack を呼ばずに FAILED を返す（記録に「Slackのボットトークンが設定されていません」を warn で残す）。開発のPCで、トークンを入れずに起動したときの動き。
2. メールアドレスで Slack のユーザーを探す（`users.lookupByEmail`）。Slack の答えの error が `users_not_found` なら USER_NOT_FOUND。ほかの error や、通信の失敗（IOException・SlackApiException）は FAILED。
3. 見つかったユーザーのIDを宛先にして、メッセージを送る（`chat.postMessage`）。**リンクのプレビューを出さない**ため、`unfurl_links` と `unfurl_media` を false にする（画面設計 9章の注意1）。Slack が ok でなければ FAILED。
4. 送れたら SENT。

**記録（ログ）**：USER_NOT_FOUND・FAILED のとき、warn で「Slack のDMを送れませんでした」と、結果・Slack の error の名前・宛先のメールアドレスを残す（画面設計 9章の注意3）。**見出し・本文（リンクの合言葉が入るため）・トークンは、記録に出さない**（API設計 7章）。呼ぶ側は、結果を見て、画面設計どおりに分ける（S-02 は同じ文を出す、G-03 は「…送れませんでした」と出す、催促は催促履歴に失敗を残す、など）。

**送った内容を読み出すAPI**（テスト用。`app.test-support.enabled` が true のときだけ動く。API設計の一覧（3章）には載せない）

| 操作 | アドレス | 内容 | 返すもの |
|---|---|---|---|
| GET | /api/test-support/slack-messages | 送った内容の一覧を、古い順に返す | 200。data は `{ "messages": [ { "email": "…", "title": "…", "body": "…", "sentAt": "2026-11-15T09:00:00+09:00" } ] }`。1通もなければ messages は空の配列 |
| DELETE | /api/test-support/slack-messages | 記録を空にする。テストの前に呼ぶ | 200。data は null |

- どちらも、ログインなし・CSRFの合言葉なしで呼べる（SecurityConfig の変更。下の表）。本番・開発では controller がなく 404。本番の設定で動かないことは、テストで確かめる（9章）。
- 画面（Playwright）のテストは、この API で、パスワード設定用のリンクの合言葉入りの DM を読む（テスト方針 5章）。

| クラス | 変更 |
|---|---|
| SecurityConfig（変更） | `/api/test-support/**` を、ログインなしで呼べるアドレス（permitAll）にし、CSRF の確かめの対象から外す（`ignoringRequestMatchers`）。ほかの設定は変えない |

**あとのタスクへの申し送り**

- DMの文面（画面設計 9章の①〜⑧）を、どこで作るか：①〜④ と ⑧ は auth・user が、⑤ は reminder が、それぞれ作って渡す。同じ文面を2つの API が使う（①②③ のリンクの付け方など）ときは、そのタスクで、common に置くかを人と決める。
- 偽物の FakeSlackSender は、いつも SENT を返す。「Slack のユーザーが見つからない」「送れなかった」の場面は、呼ぶ側の単体テストで、SlackSender を Mockito（偽物を作るテストの道具）の偽物（`@MockitoBean`）に差し替えて作る。画面のテストで、その場面が要るときは、そのタスクで偽物に仕掛けを足す。

### 3.14 パスワード設定用のリンクを作る部品（common.passwordlink。ZPOP-124）

写したもと：機能一覧.md v1.1 の6章（3・4・6・10・12）、データ設計.md v1.0 の5.8（password_tokens）、API設計.md v1.1 の6章（リンクの有効期限・アドレス）、画面設計.md v1.1 の2.1・5章・6章・9章

- 役目：パスワード設定用のリンクを作る。合言葉（トークン）を作り、データベースにはハッシュ（元に戻せない形）で保存し、前のリンクを無効にし、リンクのアドレスを返す。**DMは送らない**（DMの文面は、送る機能が作って渡す。3.13）。
- 使う機能：アカウントロック（A-01。ZPOP-124。用途 LOCK）。あとで、A-04（RESET）、G-03（REGISTER）、G-06（RESEND。総務が送り直す）が使う。
- 合言葉を確かめる側（A-05・A-06）が使うよう、ハッシュの計算（`PasswordLinkTokens#hash`）も、この部品に置く。

| クラス | 役割 |
|---|---|
| PasswordLinkIssuer | リンクを作る（`IssuedPasswordLink issue(long userId, PasswordLinkPurpose purpose)`）。呼ぶ側の `@Transactional` の中で動く（自分では付けない） |
| IssuedPasswordLink | 作ったリンク。linkUrl（DMに入れるアドレス）、purpose、expiresAt（有効期限の日時） |
| PasswordLinkTokens | 合言葉を作る（`generate()`）・ハッシュにする（`hash(token)`）。static のメソッドだけ |
| common.constant.PasswordLinkPurpose | リンクの用途。RESET（再設定）・REGISTER（ユーザ登録）・LOCK（ロック）・RESEND（総務が送る）。値の文字は、データ設計 5.8 の purpose と同じ |
| PasswordLinkVerifier | リンクの合言葉が使えるかを確かめる（`VerifiedPasswordLink verify(String token)`）。読むだけ。A-05・A-06 が使う（ZPOP-59）。使えないときは BusinessRuleException |
| VerifiedPasswordLink | 確かめた結果。リンクの行（PasswordToken）・ユーザ（User）・用途（PasswordLinkPurpose） |

**リンクを作る流れ**（PasswordLinkIssuer#issue）

1. 合言葉を作る：推測されにくいランダムな文字列（SecureRandom＝予測しにくい乱数で作った32バイトを、URL に使える文字だけの形（Base64URL。= なし）にしたもの。43文字）。
2. ハッシュを作る：合言葉を UTF-8 の文字として SHA-256 に通し、16進数の小文字（64文字）にする（データ設計 5.8 の token_hash）。
3. 前のリンクを無効にする（**2段階**。2026-12-20 に直した。ZPOP-467）。用途が違っても無効にする（画面設計 5章「同じ人に新しいリンクを送ったとき、それより前のリンク」）。
   1. まず、**ロックをかけない普通の読み**（PasswordTokenMapper#selectByExample。`user_id = ? AND used_at IS NULL AND revoked_at IS NULL`）で、その人の、まだ使っていない（used_at が空）・まだ無効にしていない（revoked_at が空）リンクの id を集める。
   2. **1つもなければ、書き換えをしない**（0件のまま、次へ進む）。あるときだけ、その id を指定して、revoked_at に今（Clock）を入れる（PasswordTokenMapper#updateByExampleSelective。`id IN (…) AND used_at IS NULL AND revoked_at IS NULL`）。
   - 2段階にした理由：以前は、1つの UPDATE（`user_id = ? AND used_at IS NULL AND revoked_at IS NULL`）で書き換えていた。0件のとき（新しいユーザ、まだリンクを作っていないユーザ）も、`password_tokens` の索引（user_id、created_at）の「その user_id の隙間」にロック（隙間のロック＝ギャップロック。複数の処理が同時に持てる）がかかる。そのあと、どちらも同じ隙間へ INSERT しようとして、互いのロックを待ち合い、デッドロック（503）になった（G-03 の `UserEntryItemLockTest` で、実機で確認。負けたのは `insert into password_tokens`。ZPOP-467）。普通の読みは隙間にロックをかけず、主キーで指定した行の書き換えは、その行だけを押さえる（3.23 の12）。
   - 実機で確かめたこと（2026-12-20。MySQL 8.4.13）：この2段階の形に直すと、G-03 と G-03（3つ同時）、G-03 と A-04（4つ同時）、G-03 の同じユーザID・同じメールアドレス（3つ同時）を15回ずつ動かして、デッドロックが起きず、`UserEntryItemLockTest` が、続けて4回通った。直す前は、1回目から落ちた。**確かめたのは、前のリンクが0件のときの流れ**（G-03 の新しいユーザ。A-04 は、前のリンクを消した状態で動かした）。**前のリンクがあるとき（`id IN (…)` で書き換える流れ）は、ZPOP-470 の `PasswordLinkIssuerLockTest` で確かめた**（2026-12-20。A-04 の前のリンクがある2人と、G-03 の2人を、同時に動かすのを15回。同じ人への A-04 の5つ同時を15回。直した書き方で、続けて3回通った。直す前の書き方に当てると、落ちた〔503〕。前のリンクがない流れは、G-03 の単体テスト〔ZPOP-267〕の `UserEntryItemLockTest` で確かめる）。
4. 新しいリンクを保存する：PasswordTokenMapper#insert（user_id・token_hash・purpose・expires_at（今＋その用途の有効期限）・created_at）。
5. リンクのアドレスを作る：`<app.base-url>/password-set?token=<合言葉>`（`app.base-url` の終わりに「/」があれば除く。基本設計書 6章・機能一覧 6章の4のとおり、アクセスしてきた側が送ってくるアドレス情報は使わず、設定の値で作る）。合言葉そのものは、データベースにも記録（ログ）にも残さず、返すアドレスにだけ入れる。

**リンクを作る側（呼ぶ処理）の決まり**（2026-12-20。ZPOP-467。AI の案で、人の確認はまだ）：`PasswordLinkIssuer#issue` を呼ぶ処理は、**そのユーザの行を、そのまとまり（transaction）の最初の読み書きで押さえてから**呼ぶ（`FOR UPDATE` で読む、または users の行を UPDATE する）。上の3の1つ目の読みは普通の読みで、まとまりで最初に読んだ時点の記録を見続ける（3.23 の7）。ユーザの行を先に押さえていないと、同じ人への別のリンクが、その間に確定していたのを見落とし、前のリンクを無効にしそこなうおそれがあるため。
- A-04：ユーザの行を `FOR UPDATE` で先に押さえる（A-04 の8章）。満たしている。
- A-01（ロック）：先に、失敗の回数を UPDATE する（users の行を書き換える。A-01 の4.1）。満たしている。
- G-03：足したばかりのユーザなので、ほかの処理が、そのユーザのリンクを作ることはない。この決まりは要らない。
- G-06（送り直し）：ユーザの行を `FOR UPDATE` で先に押さえる順にした（G-06 の詳細設計の8章）。

**有効期限**（設定。7.1）：RESET と RESEND は `app.password-link.reset-validity`（30分）、LOCK は `app.password-link.lock-validity`（30分）、REGISTER は `app.password-link.registration-validity`（3日）。

**合言葉を確かめる流れ**（PasswordLinkVerifier#verify。ZPOP-59）

1. 合言葉が空・ないなら、使えない。
2. `PasswordLinkTokens#hash` でハッシュを作り、PasswordTokenMapper#selectByExample（andTokenHashEqualTo）で探す。なければ、使えない。
3. 使用済み（used_at が入っている）、無効（revoked_at が入っている）、期限切れ（expires_at が今（Clock）以前。期限ちょうども使えない）なら、使えない。
4. UserMapper#selectByPrimaryKey でユーザを読む。いない・削除されている（deleted_at）なら、使えない。
5. 使えないときは、BusinessRuleException（「このリンクは使えません。有効期限が切れたか、すでに使われています。」。定数 `PasswordLinkVerifier.UNUSABLE_MESSAGE`）を投げる。理由は区別せず同じ文（画面設計 6章）。理由は WARN でログに残す（合言葉は出さない）。使えるときは VerifiedPasswordLink を返す。

読むだけで、自分では `@Transactional` を付けない。A-06 は、自分の `@Transactional` の中で呼び、続けて used_at を入れる（そのとき `used_at IS NULL` の行だけを書き換えて、同時に2回使われるのを防ぐ。A-06 の設計で決める）。

**テスト用の API**（ZPOP-104。画面のテスト（Playwright）が使う）：`POST /api/test-support/password-links`（本文 `{ "email", "purpose" }`）が、そのメールアドレスのユーザに、指定した用途（RESET・REGISTER・LOCK・RESEND）のリンクを作り、`{ token, purpose, expiresAt }` を返す（前のリンクは無効になる。ユーザがいない・削除されていれば 404、用途が知らない値・ないときは 400）。`DELETE /api/test-support/password-links` が、リンクを全部消す。どちらも、5分に1回の決まり（A-04）に当たらず、DM を経由しないので、画面のテストが S-03 を開くための合言葉を、いつでも用意できる。Slack の読み出し API（3.13）と同じく、`app.test-support.enabled` が true のときだけ動き、本番・開発では Bean も controller もなく 404 になる。ログインなし・CSRFの合言葉なしで呼べる（SecurityConfig の `/api/test-support/**`）。

**記録（ログ）**：INFO で「パスワード設定用のリンクを作りました（userId、用途）」だけ。合言葉・アドレス（合言葉を含む）は出さない（API設計 7章）。

**あとのタスクへの申し送り**

- 5分に1回の判定（`app.password-link.request-interval`。A-04）：password_tokens の created_at を使う（データ設計 8章のインデックス）。**A-04 で作成済み（ZPOP-58）**。判定は、用途が RESET のリンクだけを数える（この部品ではなく、A-04 の AuthPasswordResetRequestsLinkIssuer が行う）。
- 合言葉を確かめる（A-05・A-06）：**確かめる部分は PasswordLinkVerifier で作成済み（ZPOP-59）**。「設定する」を押したときに used_at を入れる（画面設計 9章の注意2）。
- リンクのアドレス（`/password-set?token=…`）は、S-03（ZPOP-105）で、同じアドレスの画面を作る。S-03 の画面から別のサイトへ移ったとき、アドレスが伝わらないよう、Referrer-Policy を no-referrer にする（機能一覧 6章の5）のも S-03 で行う。

### 3.15 パスワードの決まりの部品（common.security・common.validation。ZPOP-60）

写したもと：画面設計.md v1.1 の8章（パスワードの決まり）・9章の④、機能一覧.md v1.1 の6章の7・9

A-06（パスワードを決める）と A-07（パスワードを変える）が同じ決まりを使うので、common に置く（API のパッケージどうしは使い合わないため）。

| クラス | 置き場所 | 役割 |
|---|---|---|
| NewPasswordFormat・NewPasswordFormatCheck | common.validation | 新しいパスワードの形式のチェック（RestInDto の password に付ける）。1つの欄に1つだけメッセージを出す。順番は、空（「新しいパスワードを入力してください」）→「パスワードに使えるのは、半角の英字・数字・記号・スペースです」→「パスワードは8文字以上で入力してください」→「パスワードは64文字以内で入力してください」。半角は 0x20〜0x7E。前後の空白は取らない |
| PasswordConfirmed・PasswordConfirmedCheck・PasswordConfirmable | common.validation | 確認欄との一致のチェック（クラスに付ける）。違うとき（空のときも）、passwordConfirm の欄に「確認用のパスワードが一致しません」。RestInDto が PasswordConfirmable（getPassword・getPasswordConfirm）を実装する |
| PasswordBlocklist | common.security | `boolean isBlocked(String password, String email)`。大文字・小文字を区別せず、メールアドレス全体・システム名（equipment・equipmentmanagement・equipmentmanagementsystem）・よく使われるパスワードの一覧と同じなら true。一覧は起動時に1回だけ読み込む。読み込めなければ起動を止める |
| password/10k-most-common.txt | src/main/resources | よく使われるパスワードの一覧。SecLists（MIT）の `Passwords/Common-Credentials/10k-most-common.txt`（10,000件、73,026バイト。2026-11-15 に、人の許可を得てダウンロード）。外部のサービスには問い合わせない |
| password/10k-most-common.LICENSE.txt | src/main/resources | SecLists の MIT ライセンスの文（著作権の表示。ファイルに付けることが条件のため） |

守れないときの返し方：形式のチェックは 400（errors に入力欄ごとの文）。PasswordBlocklist で断られたときは、使う側の Validator が FieldErrorException（password に「このパスワードはよく使われているため、使えません。別のパスワードにしてください」）を投げる。

**パスワードが変わったことのDM（④）**：common.passwordlink.PasswordChangedNotifier（`notifyChanged(String email, long userId, LocalDateTime changedAt)`）。見出しは「【備品管理】パスワードを変更しました」、本文は変わった日時と、「ご自分で変更した覚えがない場合は、すぐにパスワードを再設定し、総務に連絡してください」。パスワードは書かない。書き込みが確定したあとに呼ぶ。送れなかったときは WARN で残すだけ。A-06 では、用途が REGISTER のとき（最初の設定）は呼ばない。

### 3.16 パスワードの失敗を数える・ロックする部品（common.security。ZPOP-61）

写したもと：画面設計.md v1.1 の2.1・7章・9章の③、機能一覧.md v1.1 の6章の12

A-01（ログイン）と A-07（自分のパスワード変更。現在のパスワードを間違えたとき）が、同じ数え方・同じロックのDMを使うので、common.security に置く。もとは api.auth.login.service の AuthLoginFailureRecorder・AuthLoginLockNotifier（ZPOP-124）。名前だけ変えた（動きは変えない）。

| クラス | 役割 |
|---|---|
| LoginFailureRecorder | `Optional<IssuedPasswordLink> recordPasswordFailure(long userId)`（`@Transactional`。失敗の回数を1増やし、しきい値（`app.lock-threshold`）以上でロックして、LOCK のリンクを作る。いまロックしたときだけ、リンクを返す）と、`void resetFailures(long userId)`（`@Transactional`。回数を0に戻す）。詳しい流れは auth/A-01_ログイン.md の4.1 |
| AccountLockNotifier | `void notifyLocked(User user, IssuedPasswordLink link)`。ロックのDM（③）を送る（確定したあとに呼ぶ）。送れなかったときは WARN で残すだけ |

A-01 は、ユーザがいて・パスワードがあり・ロックされていないときだけ数える。A-07 は、現在のパスワードを間違えたときに数える（ロック中は、SQL の条件（`locked_at IS NULL`）で数えない）。

### 3.17 ログインしたままにする（common.security。ZPOP-125）

写したもと：データ設計.md v1.0 の5.9、基本設計書.md v1.1 の5章、API設計.md v1.1 の4.1・6章、画面設計.md v1.1 の2章・2.1 の6・6章・7章、機能一覧.md v1.1 の6章の8

ログイン（A-01）で「ログインしたままにする」にチェックがあれば、60日間（`app.remember-me-validity`）ログインしたままにする。Spring Security の PersistentTokenBasedRememberMeServices（クッキーに「端末ごとの番号（series）」と「合言葉（token）」を持たせ、合言葉と番号をデータベース（persistent_logins）にも持つ仕組み）を使う。セッション（JSESSIONID）が切れても、クッキー `remember-me` があれば、次の操作で自動でログインし直す。

| クラス | 役割 |
|---|---|
| RememberMeTokenRepository | PersistentTokenRepository の中身。persistent_logins を、MyBatis の PersistentLoginMapper で読み書きする（作る・合言葉を更新する・番号で読む・その人の行をすべて消す・番号の行を1つだけ消す） |
| RememberMeUserDetailsService | クッキーのユーザ名（メールアドレス）から、削除されていないユーザを探す。いなければ UsernameNotFoundException（自動ログインしない・クッキーを消す） |
| LoginRememberMe | PersistentTokenBasedRememberMeServices を持ち、業務から使いやすい形にする：`remember(userId, request, response)`（この端末を「ログインしたまま」にする。クッキーを渡し、行を作る）、`forget(request, response)`（この端末の行とクッキーだけを消す）、`removeAllOf(email)`（その人の行をすべて消す。パスワードの変更・再設定のとき）、`isRemembered(request)`（この端末に、クッキーがあるか）、`autoLogin(request, response)`（クッキーで本人と確かめ、ユーザ ID を返す） |
| RememberMeLoginFilter | LoginRefreshFilter の前に置くフィルター。`/api/` のリクエストで、ログイン状態がなく、クッキー `remember-me` があるときだけ、`LoginRememberMe#autoLogin` で自動ログインする。作ったログイン状態は LoginUser（ログインした日時は今）にして、セッションにも保存する（次からは、セッションで続く）。権限項目は、あとの LoginRefreshFilter が読み直す |
| LoginSession | `start(userId, permissions, rememberMe, request, response)`：rememberMe が true なら remember、false なら、この端末の forget（チェックを外してログインし直したとき、前のクッキーを残さない）。`end`：これまでの動きに、この端末の forget を足す |

**動き**

1. **ログインしたとき（A-01）**：rememberMe が true なら、クッキー `remember-me`（HttpOnly。有効期間は60日。本番は Secure）を渡し、persistent_logins に1行（series・token・username＝メールアドレス・last_used）を作る。
2. **セッションが切れたあと、クッキーで入るとき**：RememberMeLoginFilter が、series で行を読み、token が同じで、last_used から60日以内なら、本人とみなす。**入るたびに、token を新しいものに替え**（行の token・last_used を更新し、新しいクッキーを渡す）、新しいセッションを作る。
3. **盗まれたとき**：series はあるが token が違う（古いクッキーをもう一度使った）ときは、盗まれたと見て、その人の行をすべて消し、自動ログインしない（401）。ただし、**合言葉を替えた直後（10秒以内）に、替える前のクッキーで来たとき**は、盗まれたとは見ず、本人として入れる（合言葉は替えず、新しいクッキーも渡さない。判断 No.7）。
4. **60日をすぎたとき**・**ユーザが削除されたとき**：自動ログインしない。クッキーを消す。
5. **ログアウトしたとき（A-02）・5回間違えて、この端末をログアウトさせたとき（A-07）**：この端末の行とクッキーだけを消す（LoginSession#end）。ほかの端末の「ログインしたまま」は残る。
6. **パスワードを変えた・再設定したとき**：その人の行をすべて消す（`removeAllOf`。A-06・A-07。データ設計 5.9）。A-07 では、この端末が「ログインしたまま」だったときは、消したあとに、この端末だけ作り直す（`remember`）。
7. **ロックされているとき**：自動ログインできる（ロックしても、ログインしたままの端末はそのまま使える。画面設計 2.1 の6）。

設定：クッキーの名前は `remember-me`。有効期間は `app.remember-me-validity`（60日）。Secure は、セッションのクッキーと同じ設定（`server.servlet.session.cookie.secure`。本番だけ true）。

**設計書にない判断**

| No. | 判断 | 理由 | 外から見えるか | 人の確認 |
|---|---|---|---|---|
| 1 | ログアウトでは、この端末の「ログインしたまま」だけを解除する（Spring Security の標準は、その人のすべての端末） | 画面設計 2.1 の6・機能一覧 F-01 は、解除の場面を「ログアウト、パスワードの変更・再設定」と書くが、ログアウトがどの範囲かは決めていない。パソコンでログアウトして、スマートフォンまで解除されると困るため | はい | まだ |
| 2 | チェックを付けずにログインしたときは、この端末に前のクッキーが残っていれば、消す（行も消す） | 今回は「ログインしたままにしない」と選んだため | はい | まだ |
| 3 | 自動ログインでは、ログインした日時は「今」にする。パスワードを変えると行は消えるので、session_valid_after との食い違いは起きない | ログインした日時が、クッキーを作った日になると、パスワードを変えたあとのクッキーが、session_valid_after と比べて切られてしまうため | いいえ | ― |
| 4 | 自動ログインは、`/api/` のリクエストだけで行う（画面のファイルのリクエストでは、データベースを読まない） | LoginRefreshFilter と同じ | いいえ | ― |
| 5 | persistent_logins の username は、メールアドレス（データ設計 5.9）。ユーザのメールアドレスを変える（G-04）・ユーザを削除する（G-05）ときの行の扱い（行を消す）は、その機能で決める | メールアドレスを変えると、行の username と合わなくなるため | いいえ | ― |
| 6 | last_used の日時は、Spring Security が、Clock でなく、パソコンの時計から作る（Date）。テストでは、行の last_used を書き換えて、期限切れを確かめる | Spring Security の部品の動きのため | いいえ | ― |
| 7 | 合言葉を替えた直後（10秒以内）に、替える前の合言葉のクッキーで来たときは、盗まれたと見ない。同じ番号の自動ログインは、1つずつ処理する（LoginRememberMe の中の、番号ごとの鍵と、直前の合言葉の記録。サーバーのメモリの中。再起動すれば消える） | Spring Security の標準の作りでは、画面を開いたときに、同じクッキーで、複数のAPIがほぼ同時に来ると、1つ目が合言葉を替え、2つ目が「古い合言葉＝盗まれた」と見られて、その人の行がすべて消え、ログインしたままにならなかった（実際に起きた）。10秒の間に、古いクッキーを盗んだ人が入れてしまう危険は、小さいとして受け入れる | はい（見えるのは、ログインしたままになること） | まだ |

### 3.18 祝日と催促日の計算（common.calendar。ZPOP-126）

写したもと：機能一覧.md v1.1 の7章（1・2・9）、基本設計書.md v1.1 の7章（2・3・4）、データ設計.md v1.0 の5.13、API設計.md v1.1 の4.5（reminderAt）・6章

2つ以上の機能（mine＝B-01、reminder＝催促の定期実行、画面の案内）が使うので、common.calendar に1つだけ置く（CLAUDE.md 5章）。

**祝日のデータ**：Flyway の `V3__insert_holidays.sql`（内閣府の「国民の祝日・休日一覧」CSV を、UTF-8 の SQL にしたもの。1955-01-01〜2027-11-23、1,067件。取得日 2026-11-16。出典・取得日はファイルの先頭に書いた）。API設計 6章の「開発者が年1回、SQLで入れる」の、最初の1回。内閣府は、原則、前年の2月に翌年度分を足すので、毎年、新しい年の分を、新しいファイル（`V4__holidays_2028.sql` など。`INSERT IGNORE` で入れる）に足す。V3 は、一度当てたら、中身を変えない。

| クラス | 役割 |
|---|---|
| HolidayCalendar | `isHoliday(LocalDate)`（holidays にある日か。HolidayMapper#selectByPrimaryKey）、`isBusinessDay(LocalDate)`（土曜・日曜・祝日でない日）、`businessDayOnOrBefore(LocalDate)`（その日が平日ならその日、そうでなければ、さかのぼって最初の平日） |
| ReminderCalendar | `reminderDate(YearMonth)`（その月の催促日。25日。25日が土日祝日なら、前の平日。その日も祝日なら、さらに前の平日）、`reminderAt(YearMonth)`（催促日の催促の時刻。日本時間の ZonedDateTime。B-01 の reminderAt）、`reminderDateOfThisMonth()`・`reminderAtOfThisMonth()`（今月。Clock から）、`isReminderPassed()`（今が今月の催促の日時と同じか、あとか。B-01 の reminderPassed。ZPOP-63）、`isReminderDue(LocalDate today)`（催促を送ってよい日か。今日が平日で、今日が、その月の催促日か、それより後。基本設計書 7章の3の1・2。「その月の催促をまだ送っていない」の確かめは、ZPOP-127 が reminder_runs で行う） |

**催促の時刻**：設定の `app.reminder-cron`（毎朝9:00。`0 0 9 * * *`）の時刻にする（機能一覧 7章の9：テストのために、設定で変えられる）。毎日1回動く形の cron のときだけ、その時刻を使い、そうでない（曜日の指定など）ときは、9:00 にする。起動のとき、cron の書き方が正しいかを確かめる（誤りなら、起動しない）。

**今日の日付・時刻**は、時計（Clock。日本時間）から取る（テストで止められる）。`reminderDate`・`isReminderDue` は、日付を引数で受け取る。

**設計書にない判断**

| No. | 判断 | 理由 | 外から見えるか | 人の確認 |
|---|---|---|---|---|
| 1 | V3 に、CSV の全期間（1955〜2027年）を入れた | 機能一覧 7章の2は「CSV を取り込んで使う」と決めている。全件でも、約1,000行で小さく、過去の日付の判定（貸出の日付など）にも使えるため | いいえ | ― |
| 2 | 催促日は、25日から、1日ずつさかのぼり、最初の平日にする | 機能一覧 7章の1「その日も祝日なら、さらに前の平日」 | はい | ― |
| 3 | 催促の時刻は、`app.reminder-cron` の時刻。毎日1回動く形でないときは 9:00 | 画面設計・API設計は「9:00」と決めていて、機能一覧 7章の9は、設定で変えられるようにすると決めている。時刻を、2か所（cron と、ここ）に書かないため | いいえ | まだ |
| 4 | holidays にない日（収録の最後の日（2027-11-23）より後の祝日）は、平日として扱う。新しい年の分を足し忘れても、エラーにしない | 催促が止まるより、祝日に送ってしまうほうが、害が小さい。足し忘れは、毎年の作業（上）で防ぐ | はい | まだ |

### 3.19 自分が借りている備品の一覧を作る部品（common.equipment。ZPOP-63）

写したもと：API設計.md v1.4 の4.5・4.6・4.7、画面設計.md v1.8 の3章

B-01（一覧）と B-04（確認したあとの最新の一覧。「B-01 と同じ形」）が使う。API のパッケージどうしは使い合わないので、common.equipment に1つだけ置く（CLAUDE.md 5章）。B-02 の「作った貸出履歴」（B-01 の items の1件と同じ形）も MyLoanItem を使う予定。

| クラス | 役割 |
|---|---|
| MyLoanItem | 借りている備品の1件（loanId・equipmentId・managementNo・categoryName・maker・model・lentOn・dueOn・overdue・lastConfirmedOn・confirmedThisMonth） |
| MyLoanList | 一覧と案内（unconfirmedCount・reminderAt（OffsetDateTime）・reminderPassed・items） |
| MyLoanListAssembler | `assemble(userId)`：その人が今借りている貸出履歴（返却日が空・取り消されていない）を読み、管理中で削除されていない備品を IN で読み、EquipmentSummaryAssembler（3.12）で種別の名前と今月確認済みかを付け、期限超過（返却予定日が今日より前）を決め、未確認を上にして貸出日の古い順（同じ日は貸出履歴のID順）に並べ、未確認の数・今月の催促の日時・過ぎたか（ReminderCalendar。3.18）を付ける。読むだけ（`@Transactional` なし） |

詳しい決まりと判断は、詳細設計 equipment/mine/B-01_自分の備品の一覧.md の5章・12章。

### 3.20 貸出履歴のチェックと 403 の返し方（common.validation・common.error。ZPOP-65）

写したもと：機能一覧.md v1.1 の5章、API設計.md v1.4 の4.7、画面設計.md v1.8 の3章。B-03（備品を返す）で足す。**2人で共有するファイル（CLAUDE.md 9章）なので、実装の工程の前に相手に伝え、その変更だけの小さな MR にして、先に main に入れる。**

| 部品 | 場所 | 役割 |
|---|---|---|
| ForbiddenException | common.error | 403 と、決まった文を返す（ConflictException と同じ形。message は、画面設計の文）。errors なし |
| ServiceErrorType.Forbidden | common.validation | チェック用アノテーションの payload の印。ServiceInDtoChecker が ForbiddenException に変える |
| LoanExists（中身は LoanExistsCheck） | common.validation | 取り消されていない貸出履歴があるか（forUpdate で行を押さえる）。First・NotFound |
| LoanBorrowedBySelf（中身は …Check） | common.validation | 貸出履歴の借用者が、ログインしている人か（貸出履歴は LoanCustomMapper#selectByIdForUpdate で読む）。Second・Forbidden。クラスに付け、Target（貸出履歴のID・ログインしている人のID を返す interface）を ServiceInDto が実装する |
| LoanNotReturned（中身は …Check） | common.validation | 返却日が空か（まだ返却されていないか。貸出履歴は LoanCustomMapper#selectByIdForUpdate で読む）。Second・Conflict |
| LoanEquipmentManaged（中身は …Check） | common.validation | その貸出履歴の備品が、管理中か（備品の行も FOR UPDATE で押さえる）。Second・BusinessRule |
| LoanCustomMapper#selectByIdForUpdate | dao.mapper.custom | 貸出履歴を FOR UPDATE で読む（Example では書けない。EquipmentCustomMapper#selectByIdForUpdate と同じ形） |

- 守れないものが2つ以上あるときは、NotFound → Forbidden → Conflict → BusinessRule の順に、先のものを返す（上の ServiceInDtoChecker の決まり）。
- 2段目の3つのチェックは、貸出履歴を、普通の SELECT ではなく LoanCustomMapper#selectByIdForUpdate（FOR UPDATE。1段目で押さえた行を、もう一度読むだけで、待たない）で読む。MySQL の REPEATABLE READ では、普通の SELECT は、その transaction で最初に読んだ時点の記録を見る。チェックの前に、同じ transaction で、貸出履歴を普通の SELECT で読んでいると、先に返した人の返却日が見えず、二重返却をすり抜けるため。
- 行を押さえる順は、**貸出履歴 → 備品**（B-03・C-07・C-08 で、そろえる。デッドロックを防ぐため）。貸出履歴を新しく足すだけの B-02 は、貸出履歴を押さえず、備品を先に押さえる。決まりの全体は 3.23。
- B-03 が使う。B-04（自分の備品を確認した。ほかの人の備品が含まれていたら 403）も、ForbiddenException を使う。
- Server の `.claude/rules/java.md` 5章の「返し方（NotFound・Conflict・BusinessRule・なし）」の一覧と、確かめる順番にも、Forbidden を足す（`.claude/rules` は2人で相談する決まり。同じ小さな MR に入れる）。

### 3.21 親の ServiceInDto・警告・メッセージのコード（ZPOP-72・ZPOP-197。2026-12-06）

写したもと：API設計.md v1.7 の2.4.1・2.4.2、メッセージ一覧.md v2.0 の1.1。C-05（備品を削除する）で初めて使う。**2人で共有するファイル（common）の追加なので、実装の工程の前に相手に伝える（CLAUDE.md 9章）。** 実装のときは、これらを1つの共通部品の MR にまとめる。

| 部品 | 場所 | 役割 |
|---|---|---|
| BaseServiceInDto | common.validation | すべての ServiceInDto の親（abstract）。`Long loginUserId`（ログインしている人の内部ID。ログインなしで呼べる API では null）と `boolean warningConfirmed`（警告を見たうえでの呼び出しか。省略は false）を持つ。チェック用アノテーションは付けない（子の項目だけを ServiceInDtoChecker が確かめる） |
| ErrorMessages | common.error | `get(コードか文, 引数…)`：errormessage.properties にそのコードがあればその文、なければ、渡された文字をそのまま返す（今ある、文を直接書いたエラーは、そのまま動く）。`getAll(コードの配列)` で、警告の文の配列にする |
| errormessage.properties | src/main/resources | 「コード = 文」の形（UTF-8）。エラーは `E` ＋ 5桁、警告は `W` ＋ 5桁。番号はエラーと警告で重ならない（メッセージ一覧 1.1）。C-05 は E00022・W00088・W00089 を入れる。ほかのエラーの文は、その機能を直すときに、少しずつ移す（今は文を直接書いたまま） |
| WarningException | common.error | 警告の例外（RuntimeException。ApiException の仲間ではない。エラーではないため）。`List<String> codes`（警告のコードの配列。1つ以上）を持つ |
| WarningData | common.error | 警告のときの data の形（`warning`＝いつも true、`messages`＝文の配列。API設計 2.4.1） |
| GlobalExceptionHandler（足す） | common.error | WarningException を受けて、`ApiResponse.ok(new WarningData(true, 文の配列))`（200）で返す。ログは出さない（正常な動きのため）。ApiException の文も、コードなら ErrorMessages で文に直してから返す |
| EquipmentNotLent（中身は EquipmentNotLentCheck） | common.validation | 備品のIDが、貸出中でないか。貸出中の貸出履歴（返却日が空・取り消されていない）を `LoanCriteria#countLentByEquipmentId`（3.22）で数え、1つでもあれば守れない。`@EquipmentExists(forUpdate = true)` のあとに動かす（Second・BusinessRule）。message はコード（E00022） |

**親の ServiceInDto の使い方**
- 機能の ServiceInDto は `BaseServiceInDto` を継承する。コンストラクタは手で書き、親の `super(loginUserId, warningConfirmed)` を呼ぶ（Lombok の `@SuperBuilder` は使わない）。Controller が、RestInDto（やパスの値・クエリ）から、ServiceInDto に写す。
- RestInDto を、型の引数（`<T>`）で親に持たせる作りにはしない。Controller が、RestInDto から ServiceInDto に写す（形式のチェックと、DB との整合性のチェックの入れ物を分けるため）。
- 権限の種類（総務・社員）の Enum は持たない（権限は権限項目で見る。データ設計 5.3）。
- すでにある ServiceInDto は、親を継承する形に、別の作業でまとめて直す（C-05 の実装 MR には入れない）。

**警告の流れ**（API設計 2.4.1）
1. 画面が `DELETE /api/equipment/{id}`（`warningConfirmed` なし＝false）を呼ぶ。
2. ServiceImpl が、ServiceInDto のチェックのあと、Validator の `validateWarning` を呼ぶ。警告があれば WarningException を投げる。`@Transactional` の中なので元に戻る（警告のときは、まだ書き換えていない）。
3. GlobalExceptionHandler が、200 と `data: {"warning": true, "messages": [...]}` で返す。
4. 画面は、warning が true なら、更新したとは扱わず、警告を出す。「それでも削除する」で、`warningConfirmed=true` を付けてもう一度呼ぶ。
5. true のときは、Validator は警告を出さずに戻る。ServiceInDto のチェック（貸出中など）は、true でも毎回動く。サーバーは、警告を見たかを覚えない。

**Validator のメソッド**（5章の3つ目の補足）
- エラー用と警告用は、メソッドを分ける。`validateError`（守れなければ、6章の例外を投げる）と `validateWarning`（警告を集めて、1つ以上あれば、まとめて1つの WarningException を投げる。`warningConfirmed` が true なら、何もせずに戻る）。必要なメソッドだけを作る（警告がない API は `validateWarning` を作らない）。
- ServiceImpl は、ServiceInDtoChecker#check → 値を読む → `validateError` → `validateWarning` → 書き換え、の順に呼ぶ。両方とも、読むだけで、書き換えない。
- 警告を足すときは、メッセージ一覧に W コードを足し、errormessage.properties に文を足す。
- すでにある Validator のメソッド名 `validate`（C-03・A-01・A-06・B-02 など）は、`validateError` に直す。ServiceInDto を親の継承に直す作業と同じ、別の作業でまとめて行う（C-05 の実装 MR には入れない）。そのあいだ、設計書の `validate` は、`validateError` と読み替える。

**メッセージのコードの使い方**
- チェック用アノテーションの `message()` と、例外（BusinessRuleException など）の message に、コード（E00022）を渡してよい。GlobalExceptionHandler が ErrorMessages で文にする。文を直接渡している今のコードは、そのまま動く（ErrorMessages が、コードにないものは、そのまま返すため）。
- 入力欄ごとのエラー（errors の message。FieldErrorException の文も同じ）も、コードを渡してよい。GlobalExceptionHandler が、errors に入れる前に ErrorMessages で文にする。
- **コードは、API のレスポンスには出さない**（message・errors には文だけを入れる。API設計 2.4.2）。
- コードを定数にすること・properties とメッセージ一覧の食い違いをテストで防ぐことは、今回はしない（2026-12-06 に人が決めた）。

**Server の決まりに足すこと**（`.claude/rules/java.md`。2人で相談する決まり。common の MR と同じ小さな MR で）：ServiceInDto は BaseServiceInDto を継承する・コンストラクタは手で書く、Validator のメソッド名（validateError・validateWarning）と呼ぶ順番、エラー・警告の文は errormessage.properties にコードで持つ。

### 3.22 DB の読み書きは Criteria クラスに書く（dao.criteria。ZPOP-198。2026-12-07）

**人が決めたのは、次の3つ**（2026-12-07。C-05 の実装（Server #58）のあとの指示）：①ServiceImpl では、DB から読む処理をしない。条件を絞って読む処理は、EquipmentCriteria のようなクラスに書く。②取得だけでなく、書き換えも、Criteria クラスに入れる。③置き場所は dao.criteria。今ある API も、まとめて直す（別の作業）。

下の「決まり」のうち、Validator・Controller・チェック用アノテーション・common の部品にも広げること、メソッドの名前の付け方、`@Transactional` の置き場所、`ArchitectureTest` で禁止することは、**AI が足した案で、人の確認がまだ**（10章 No.31）。

**決まり**
- ServiceImpl・Validator・Controller・チェック用アノテーション（common.validation）・common の部品は、Mapper と Example を、直接使わない。DB の読み書き（取得も、書き換えも）は、`dao.criteria` の Criteria クラスのメソッドを呼んで行う。
- Criteria クラスは、テーブルごとに1つ（`<テーブルの形>Criteria`。例：`EquipmentCriteria`、`LoanCriteria`）。`@Component`。中で、Mapper（dao.mapper）・手で書く Mapper（dao.mapper.custom）・Example の Criteria（条件の組み立て）を使い、条件を絞って読む・書き換える。**Example・Criteria の組み立ては、このクラスの中だけに書く**。
- メソッドは、動きと条件が分かる名前にする：`find…`（0〜1件。なければ null）、`list…`（複数）、`exists…`、`count…`、`insert…`、`update…`・`markDeleted…`（書き換え。書き換えた件数を返す）。行を押さえるものは名前の最後に `ForUpdate`・`ForShare`。`deleted_at` がある表は、削除されていない行（`deleted_at IS NULL`）だけを対象にする条件を、いつも付ける。削除済みも対象にするメソッドは、名前に `IncludingDeleted` を付ける。`deleted_at` がない表（holidays・persistent_logins など）は、この条件を付けない。
- 返すのは、テーブルの行（dao.entity。例：Equipment）、手で書く Mapper の結果の形（dao.entity.custom。例：CategoryEquipmentCount）、数・真偽。RestOutDto のような、画面へ返す形にはしない（それは ServiceImpl が作る）。条件が多いときの渡す値は、dao.entity.custom の形（例：EquipmentSearchCondition）を使う。
- `@Transactional` は、これまでどおり ServiceImpl に付ける（Criteria クラスには付けない）。呼び出しは、呼ぶ側のまとまりの中で動く。
- メソッドは、必要になったときに足す。同じ条件を書き写さず、すでにあるメソッドを使う（足す前に、そのテーブルの Criteria クラスを見る）。

**C-05 で足すもの**

| メソッド | 中で呼ぶ Mapper と条件 | 使う所 |
|---|---|---|
| EquipmentCriteria#findById(long id) | EquipmentMapper#selectByExample（`andIdEqualTo(id).andDeletedAtIsNull()`）。なければ null | ServiceImpl#delete |
| EquipmentCriteria#findByIdForUpdate(long id) | EquipmentCustomMapper#selectByIdForUpdate。行を押さえて読む。なければ null | `@EquipmentExists(forUpdate = true)` |
| EquipmentCriteria#existsById(long id) | EquipmentMapper#countByExample（`andIdEqualTo(id).andDeletedAtIsNull()`）が 1 以上 | `@EquipmentExists`（forUpdate なし。C-05 は使わないが、同じチェックの中で、Mapper を直接使わなくするために足す） |
| EquipmentCriteria#markDeleted(long id, Long updatedBy, int version, LocalDateTime now) | EquipmentMapper#updateByExampleSelective（`andIdEqualTo(id).andDeletedAtIsNull()`。deleted_at・updated_at に now、updated_by、version を入れる）。件数を返す。`version` は**新しい値**（ServiceImpl が、読んだ今の version に 1 を足して渡す。Criteria クラスは足さない）。0件のときに NotFoundException を投げるのは ServiceImpl | ServiceImpl#delete |
| LoanCriteria#countLentByEquipmentId(long equipmentId) | LoanMapper#countByExample（`andEquipmentIdEqualTo(equipmentId).andReturnedOnIsNull().andDeletedAtIsNull()`）。貸出中の数 | `@EquipmentNotLent` |

**すでにある API・部品**
- 今、Mapper を直接使っているのは、`dao` の外の44クラス（api の20：ServiceImpl 18＋ServiceImpl から呼ぶ部品 2、common.validation のチェック 12、common のほかの部品 12）。Validator は、Mapper を使っていない（コメントだけ）。ほかに、恒久の例外として `common.config.MyBatisConfig`（`@MapperScan`）がある。**この44クラスを、1つの MR で、Criteria クラスを使う形に直す**（2026-12-07 に人が決めた。Jira：ZPOP-451。C-05 の実装 MR には入れない）。
- 直す作業の設計は、[criteria.md](criteria.md)（すべての Criteria クラスのメソッドの一覧と、44クラスの対応表）。Criteria クラスのメソッドの**正本は criteria.md**。この章の「C-05 で足すもの」は、そのうち C-05 の分。
- 直すまでのあいだ、すでにある詳細設計の7章の「Mapper のメソッド」は、「Criteria クラスの中で呼ぶ Mapper のメソッド」と読み替える（条件の中身は変わらない）。各 API の7章の先頭に、この読み替えの注を足した（ZPOP-452。表は書き直していない。criteria.md 9章 No.1）。同じ読み替えを、この資料の3.10〜3.20 に残る Mapper の名前（LoginUserRefresher・passwordlink・HolidayCalendar・チェック用アノテーションなど）にも当てる（書き直さない。実装のあと、コードと突き合わせるときに、必要な所だけ直す）。
- `ArchitectureTest` に、「dao.criteria のほかから、dao.mapper と dao.entity の Example への依存を禁止」を足した（ZPOP-198。Server #59）。直し終わっていないクラスは例外の一覧（`MAPPER_DIRECT_USERS`）に入れ、直すたびに一覧から外す。ZPOP-453 で、`common.config.MyBatisConfig` だけにする。

**Server の決まりに足すこと**（2人で相談する。CLAUDE.md 9章。実装の MR と同じ小さな MR で）：
- `.claude/rules/java.md`：4.1 の dao の表と木に `dao.criteria` を足す。5章の「DB の読み書きは Mapper で行う」「チェック用アノテーションは Mapper を読める」を、「Criteria クラスを呼ぶ」に直す。名前の付け方（5章）に `<テーブルの形>Criteria` を足す。
- `ArchitectureTest`：上の依存の禁止（例外の一覧つき）。
- Document：`パッケージ構成変更/API_パッケージとクラス名_決定版.md` と、`internaldesign/CLAUDE.md` 9章の dao の行（dao.criteria を足す）。

**テスト**：Criteria クラスは、API のテストで確かめる（条件どおりに読める・書き換わる）。条件が複雑なもの（期間の重なりなど）は、DB を使う単体テストを足してよい。

### 3.23 デッドロックは許さない：行を押さえる順番の決まり（ZPOP-193。2026-12-12）

**決まり**：デッドロック（2つの処理が、互いに相手の持つ行を待って、動けなくなること）は、**どの機能でも許さない**（人が決めた。2026-12-12）。「まれだから許す」「失敗したらやり直す」とは書かない。新しい API の詳細設計の8章（トランザクション・排他制御）では、ほかの API との組み合わせごとに、デッドロックにならない理由を書く。

**行を押さえる順番**（上から下へだけ進む。下の行を押さえたまま、上の行を取りに行かない）

| 順 | 行 | 該当する処理 |
|---|---|---|
| 1 | categories（種別） | K-02（順番の行だけ。[K-02](equipment/category/K-02_種別を追加する.md) の8章）・K-03・K-04・C-03・C-04・I-02 |
| 2 | loans（貸出履歴） | B-03（C-07・C-08 も）。**例外は 8** |
| 3 | equipment（備品） | B-02・B-03・B-04・C-03〜C-06・E-02・I-02・I-03・Slack催促の定期実行（ZPOP-127。[reminder.md](batch/reminder/reminder.md) の1.9） |
| 別 | users → password_tokens → persistent_logins | A-01・A-04・A-06・A-07・G-06（A-06 は、ユーザの行を先に押さえる順に直す。A-06 v1.2。G-06 は persistent_logins を触らない）・G-04（その前に、順番の行＝一般社員の権限の行を押さえる。G-04 の8章） |

**守ること**

1. 上の表の順に押さえる。逆順にしない。
2. 共有ロック（FOR SHARE）で押さえた行を、あとで排他ロック（FOR UPDATE や書き換え）に変えない（S→X の格上げをしない）。
3. **備品の `category_id` を書く処理（C-03・C-04・今後の取込など）は、備品の行を押さえる・書くより前に、書く先の種別の行を FOR SHARE で押さえる**。種別が同じでも押さえる（C-04）。I-02 は、削除されていない種別の全部を FOR UPDATE で押さえる（I-02 の8章）。
4. **範囲を読んでロックをかけない**（主キー・一意索引で1件を指定する読み、B-04 の `id IN` のように ID を指定してまとめて押さえる読みは除く）。K-04 の「使っている備品を数える」は、種別の行を FOR UPDATE で押さえたあとなので、普通の読み方（ロックなし）で数える（K-04 v2.3）。備品を FOR SHARE で数えると、備品の索引の範囲をロックして、備品を先に押さえる処理（C-04 など）と待ち合う。
5. 2つ以上の行をまとめて押さえるときは、主キー（ID）の小さい順（B-04 の備品。C-04 で種別が2つ要るようになったときの種別も）。
6. 子の行を足す INSERT は、親の行を先に押さえる（C-03 の種別、B-02 の備品）。
7. **押さえた行の最新の値を、普通の読みで見る処理は、transaction の最初の読みを、ロックをかける読みにする**。その前に普通の SELECT を挟まない（普通の SELECT は、その transaction で最初に読んだ時点の記録を見続けるため、あとで押さえた行の最新の値が見えなくなる。B-04 の障害 ZPOP-434 と同じ。デッドロックではなく、読み違いを防ぐ決まり）。A-06 のように、そのあとの書き換えが UPDATE（最新を見る）だけの処理は、当てはまらない。
8. 例外：貸出履歴を**新しく足すだけ**の処理（B-02・C-07・I-03）は、貸出履歴の行を押さえず、備品を先に押さえる。**すでにある貸出履歴を FOR UPDATE する処理は、備品より前に押さえる**（3.20。B-03）。備品を押さえたあとで、すでにある貸出履歴を FOR UPDATE する処理は作らない。
9. 設計書の8章に、「その API が押さえる行を、押さえる順に」と「ほかの API との組み合わせごとに、デッドロックにならない理由」を書く。ロックの順番を決める処理は、`…LockTest`（2つの処理を、間をおいて同時に動かすテスト）で、両方の順を確かめる。
10. 同じ値（管理番号・名前など）を足す INSERT は、業務の理由で、足したあとに元に戻さない（足したあとで元に戻すと、待っていた複数の INSERT が互いを待つことがある）。足す前に、読みで確かめて、失敗させる。
11. **外部キーが、暗黙にかける共有ロック**（子の行を足す・親を指す列を書き換えるとき、親の行を FOR SHARE と同じに押さえる。例：備品 → 種別、貸出履歴 → 備品・ユーザ）も、順番に含めて考える。ユーザの行を押さえたまま、備品・貸出履歴を待つ処理は作らない（B-02 は、借りる人のユーザの行を、貸出履歴を足すときに共有ロックする）。
12. **0件になるかもしれない条件の書き換え（UPDATE・DELETE）や、ロックをかける読みを、索引の範囲に対してしない**（2026-12-20。ZPOP-467。人が決めた：直し方は案1）。0件でも、条件に合う範囲の「隙間」にロックがかかる（隙間のロック＝ギャップロック。複数の処理が同時に持てる）。そのあと、同じ隙間へ INSERT する処理どうしが、互いのロックを待ち合って、デッドロックになる（`password_tokens` の「前のリンクを無効にする UPDATE」と、新しいリンクの INSERT。G-03 の LockTest で、実機で確認）。先に、**ロックをかけない普通の読み**で対象の id を調べ、あるときだけ、**主キー（id）を指定して**書き換える（主キーで指定した、あると分かっている行の書き換えは、その行だけを押さえ、隙間にロックをかけない。**推測**（MySQL の公式文書の読み）で、前のリンクが0件のときだけ、実機で確かめた。あるときは ZPOP-470 で確かめる）。4 の「範囲を読んでロックをかけない」の、書き換えへの広げ。

**今の設計・コードで、この決まりに合っていない所と、直し方**（2026-12-12 の監査。DB は動かしていない。InnoDB の動きは、MySQL 8.4 の公式文書と読んだ内容からの推測を含む）

| 場所 | 内容 | 直し方 |
|---|---|---|
| C-04（このMRで設計） | 備品 → 種別（親が後）で、K-04 と待ち合うおそれがあった | 種別を先に FOR SHARE する設計にした（C-04 の8章） |
| K-04 | 備品を FOR SHARE で数える（範囲ロック） | 普通の読み方に直す（K-04 v2.3）。コードの直しはServer の MR #63（Draft） |
| A-06 と A-04・A-01・A-07 の失敗の記録 | users と password_tokens を押さえる順が逆 | A-06 を、ユーザの行を先に押さえる順に直す（A-06 v1.2）。コードの直しはServer の MR #63（Draft） |
| 3.20・B-03 の8章・B-02 の8章 | 貸出履歴の順番の書き方が食い違っていた | 上の 8 の例外を、3.20 に足した。B-03・B-02 の8章は、次に直すときに合わせる |
| PasswordLinkIssuer（A-01・A-04・G-03・G-06 が使う。3.14）。**実機で、デッドロックを確認**（2026-12-20。ZPOP-467） | 前のリンクを無効にする UPDATE が、0件でも `password_tokens` の索引の隙間にロックをかけ、同時に動く処理どうしの INSERT が待ち合った（G-03 と G-03、G-03 と A-04 で、503） | 12 のとおり、3.14 の3を2段階に直した（普通の読みで調べ、あるときだけ、主キー指定で書き換える）。直しを当てて、LockTest が通ることを実機で確かめた。コードの直しは ZPOP-469 |
| persistent_logins（A-06 の No.6・A-07 の No.5：その人の行をすべて消す DELETE。A-01・A-07 は、そのあと同じ表へ INSERT する） | **未点検**。0件のとき、その DELETE が索引の範囲にロックをかけ、別の INSERT と待ち合うおそれ（12 と同じ形。推測。DB は動かしていない） | 人が決める（点検するか、別の障害にするか。ZPOP-467 の範囲には入れていない） |

**起きてしまったときの返し方**（人が決めた。2026-12-12）：再試行はしない。500 ではなく、503 と専用の文（E00095「ただいま操作が重なっています。時間をおいて、もう一度お試しください。」。3.6。文は人が確認した（2026-12-12））で返し、ログに ERROR で「デッドロック（設計の見落とし）」と残す（起きたら、設計の見落としとして直す）。画面（Client）は、message をそのまま出す（操作のとき）、S-19 を出す（画面を開くとき）ので、変えない。

**未決（人に確かめる）**：B-02 の8章にある「別々の備品を同時に借りたとき、貸出履歴の一意索引の隙間のロックで待たされないか」は、まだ実機で確かめていない（推測。B-02 の LockTest で確かめる）。


### 3.24 CSV を作る部品（common.csv.CsvWriter。2026-12-28）

写したもと：画面設計.md v1.16 の14章（Excel で開いても文字化けしない形）。ほかの形は、[E-01](equipment/management/E-01_テンプレートのダウンロード.md) の3章・12章（人の確認済み 2026-12-25）で決めた。

- 役目：見出しと行（文字の一覧）から、CSV のファイルの中身（バイトの列）を作る。`CsvWriter.write(List<String> header, List<List<String>> rows)` を呼ぶ。
- 列の名前と順、ファイル名、返し方（Content-Type など）は、この部品は持たない。使う API が決める。
- CSV を読む側は、3.25。

| 決まり | 内容 |
|---|---|
| 文字コード | UTF-8。先頭に BOM（EF BB BF） |
| 区切り・改行 | カンマ区切り。改行は CRLF（最後の行の後ろにも付ける） |
| 引用符 | 値に、カンマ・`"`・改行（CR・LF）があるときだけ `"` で囲み、値の中の `"` は `""` にする |
| 数式の無害化 | 値が `=` `+` `-` `@`（半角）で始まるとき、先頭に `'` を1つ足す。`'` がいくつか続いたあとにこの4つがある値にも、1つ足す。すべての値（見出しを含む）に当て、足したあとで引用符の決まりを当てる |
| null の値 | 空にする |
| 行が0件 | 見出しの行だけになる |

- **読む側を作るときの注意**：読んだ値が、1つ以上の `'` のあとに `=` `+` `-` `@` がある形のときだけ、先頭の `'` を1つ外すと元の値に戻る（`'abc` のような値は外さない）。どの列で外すかは、読む API の詳細設計で決める。

### 3.25 アップロードした CSV を読む部品（common.csv.CsvReader・common.validation の @CsvFile。2026-12-31）

写したもと：画面設計.md v1.17 の14章（ファイルのチェックと文）、メッセージ一覧.md の E00045〜E00047。ほかの形は、[E-02](equipment/management/E-02_確認日のCSV取り込み.md) の2.4・6.1・9章で決めた。

**ファイルのチェック（`@CsvFile`）**：RestInDto の `MultipartFile` に付ける。上から順に確かめ、最初の1つだけを返す。文はコードから直した形で返す（形式のチェックの誤りは、コードのままだと文に直らないため）。

| 順 | 確かめること | 文 |
|---|---|---|
| 1 | ファイルがあり、ファイル名が空でない | E00045 |
| 2 | ファイル名の終わりが `.csv`（大文字でもよい） | E00046 |
| 3 | 大きさが `app.csv-max-size`（1MB）以下 | E00047 |

**受け付ける上限**：`spring.servlet.multipart.max-file-size` は 10MB、`max-request-size` は 11MB。1MB を超えたファイルが 3 のチェックまで届くように、大きくしてある。これも超えたら、GlobalExceptionHandler が同じ形で返す（3.6。400、file の欄に E00047）。ただし、上限を大きく超える送信（15MB）は、サーバーが受け取りきる前に接続を切るため、400 が相手に届かないことを確かめた（2026-12-31。テスト用のサーバーと Java の送信部品。ブラウザでは確かめていないので、画面が「つながりません」になるというのは**推測**）。

**1項目の見出しの上限**：`server.tomcat.max-part-header-size` は 2KB。見出しにはファイル名が入る。Tomcat の既定の 512 バイトでは、長い日本語のファイル名が超え、小さいファイルでも「大きすぎます」になる（2026-12-31 に確かめた）。

**読む部品（`CsvReader.read(byte[] content)`）**：行の一覧（1行は値の一覧）を返す。

| 決まり | 内容 |
|---|---|
| 文字コード | UTF-8 として正しければ UTF-8、そうでなければ Shift_JIS（CP932）。先頭の BOM は読み飛ばす |
| 区切り・改行 | カンマ区切り。改行は CRLF・LF・CR。最後の行の後ろの改行は、行を増やさない |
| 引用符 | `"` で始まる値は、次の `"` まで。中のカンマ・改行は値の一部で、`""` は `"`。`"` で始まらない値の途中の `"` は、ただの文字 |
| 空の行 | そのまま返す（値が空の文字1つの行になる）。行番号がずれないようにするため |
| 読めないとき | `CsvFormatException`。UTF-8 としても CP932 としても読めない／`"` が閉じていない／閉じる `"` の後ろが、カンマ・改行・終わりでない |

- 列の名前の確かめ、値の直し（前後の空白、CsvWriter が足した `'` を外すなど。3.24）、空の行を読み飛ばすことは、この部品は行わない。使う API が決める。
- `CsvFormatException` は、使う API の ServiceImpl が受けて、入力欄のエラーにする（E-02 は E00048）。

### 3.26 CSV に書かれた日付を読む部品（common.csv.CsvDates。2027-01-02）

写したもと：画面設計.md v1.21 の21章。形は [E-02](equipment/management/E-02_確認日のCSV取り込み.md) で決めたものと同じ（E-02 の中にあった処理を移した。I-02 も使うため）。

`CsvDates.parse(String text)` を呼ぶ。読めれば `LocalDate`、読めなければ null（どの文を返すかは、使う API が決める）。

| 決まり | 内容 |
|---|---|
| 受け付ける形 | 年は半角数字4桁、月と日は半角数字1〜2桁。区切りは `/` か `-`（2つとも同じ） |
| 暦にない日 | null（例：2026/2/29） |
| 前後の空白 | この部品は取らない。呼ぶ前に取る |

## 4. データベース

common には mapper（データベースを読み書きする部品）はない。データベースへのつなぎ方を、設定ファイルで次のように決めている。

| 設定 | 値 | 理由 |
|---|---|---|
| 接続先（dev） | jdbc:mysql://localhost:3306/equipment_dev | 開発用のデータベース |
| 接続先（test） | jdbc:mysql://localhost:3306/equipment_test | テスト専用のデータベース（CLAUDE.md 6章） |
| 開発のPCの MySQL | PC に直接入れる（8.4.13、127.0.0.1 の 3306番）。文字コード utf8mb4・照合順序 utf8mb4_ja_0900_as_cs_ks は、データベースを作るときに指定する。equipment_dev・equipment_test とユーザ `equipment` は、環境構築手順書の SQL で、人が1回作る。パスワードは Server の secret.yml（Git で管理しない） | Docker をやめた（基本設計書 v1.3 の9章。2026-11-14 に決めた）。3306番で待つので、接続先の設定は変えない |
| 接続先（prod） | 環境変数 SPRING_DATASOURCE_URL | RDS。ZPOP-48 で決める |
| 接続のオプション | `connectionTimeZone=+09:00`、`forceConnectionTimeZoneToSession=true`、`characterEncoding=UTF-8` | データベースとのやり取りを日本時間にそろえる。`+` はアドレスの中で `%2B` と書く |
| つながるまで待つ時間 | 5秒（`spring.datasource.hikari.connection-timeout: 5000`） | 見張り役は10秒で失敗とみなすので、それより短くする（health/A-08_動いているかを答える.md） |
| 列名の合わせ方 | `mybatis.configuration.map-underscore-to-camel-case: true` | 列名 last_confirmed_on を、Javaの名前 lastConfirmedOn に自動で合わせる |
| テーブルを作るSQLの置き場所 | `classpath:db/migration`（src/main/resources/db/migration） | ZPOP-122 で作った（V1：テーブル、V2：最初のデータ）。作りは詳細設計 [テーブル.md](テーブル.md) |
| テストのときのテーブル | TestFlywayConfig が、テストを始める前に Flyway で消して（clean）作り直す（migrate） | テスト方針 4章。消すことは test プロファイルだけ許す（`spring.flyway.clean-disabled: false`） |
| 開発用のユーザ（dev・test だけ） | `classpath:db/devdata` の R__dev_users.sql を、dev と test の設定のときだけ Flyway の場所に足す（`spring.flyway.locations`）。prod では入らない | 最初の総務の担当者はパスワードが空で、パスワード再設定ができるまで画面からログインできないため（auth.md 4章の No.1。2026-11-08 に決めた） |
| 開発用の備品（dev だけ） | `classpath:db/devdata-equipment` の R__dev_equipment.sql を、dev の設定のときだけ Flyway の場所に足す（`application-dev.yml`）。test・prod には入らない | 備品を登録する画面がまだないため、借りる画面などを試せるようにする（ZPOP-456）。下の「開発用の備品」 |

**開発用のユーザ**（R__dev_users.sql。R__ で始まるファイルは、Flyway が版のファイルのあとに当て、中身が変わったら当て直す）

| メールアドレス | ユーザID | 氏名 | 権限 | パスワード |
|---|---|---|---|---|
| soumu@example.com | S00001 | 開発 総務 | 総務 | devpass-1234 |
| ippan@example.com | E00001 | 開発 一般 | 一般社員 | devpass-1234 |

- パスワードは開発とテストのためだけのもの。ファイルには bcrypt で変換した値だけを書く。本番（prod）のデータベースには入らない。
- ユーザID（user_code）は、開発とテストのためだけの値（上の表。2026-12-06 に決めた）。同じメールアドレスの行があれば、パスワードと権限とユーザIDを上書きする（何回当てても同じになる）。
- 念のための守り：本番では Flyway の置き場所に db/devdata が入らない（DevDataProfileTest で確かめる）。それに加えて、起動の設定（`SPRING_PROFILES_ACTIVE=prod`）を付け忘れたときのために、SQL の中で、データベースの名前が equipment_dev・equipment_test のときだけ入れる。**本番のデータベースには、この2つの名前を使わない**（ZPOP-48 の手順書にも書く）。

**開発用の備品**（R__dev_equipment.sql。開発（dev）だけ。ZPOP-456）

備品を登録する画面がまだなく、借りる画面（S-06）・自分の備品（S-05）・備品の一覧（S-07）などを、本物のサーバーで試せないため、開発用のデータベース（equipment_dev）に、備品の見本を入れる。

| 項目 | 内容 |
|---|---|
| 置き場所 | `classpath:db/devdata-equipment`（Server の `src/main/resources/db/devdata-equipment/R__dev_equipment.sql`）。`application-dev.yml` の `spring.flyway.locations` にだけ足す（`classpath:db/migration,classpath:db/devdata,classpath:db/devdata-equipment`） |
| 入る環境 | 開発（dev）だけ。**テスト（test）には入れない**（API のテストは、備品が空のデータベースから始める前提のため。`application-test.yml`・`application-prod.yml`・`application.yml` は変えない）。念のための守りとして、SQL の中で、データベースの名前が `equipment_dev` のときだけ入れる（`equipment_test` でも入れない）。`DevDataProfileTest` を直す：dev の置き場所の期待値を上の文字列にし、test は今のまま（`db/devdata` だけ）、`application.yml` と prod には `devdata-equipment` がないことを確かめる |
| 入れ方 | 管理番号が同じで削除されていない備品が、まだなければ入れる。あれば、何もしない（**上書きしない**）。種別は、種別のIDが同じで削除されていない行があるときだけ入れる（画面で種別を消したあとに、消えた種別に備品がつかないため。なければ、その備品は入れない） |
| いつ動くか | R__ のファイルは、起動のたびではなく、初めて当てるとき（このファイルが入ったあとの最初の起動）と、ファイルの中身が変わったときだけ動く。そのため、画面で借りた・直した結果が、起動のたびに消えることはない。ファイルを書き換えて当て直すと、足りない行だけ入る（画面で消した備品は、削除されているので、同じ管理番号でまた入る） |
| SQL の書き方 | 入れる列は、管理番号・種別のID・メーカー・モデル・サイズ・解像度・昇降・ピボット・管理状態・廃棄日・作成日時・更新日時（`R__dev_users.sql` と同じ `@now`）。version は初期値（0）のまま。`management_no_active` は生成列なので入れない。管理番号を比べるとき、文字の比べ方（照合順序）が違うと「Illegal mix of collations」になるので、`COLLATE utf8mb4_ja_0900_as_cs_ks` を付ける。実際に2回当てて、2回目に増えないことを確かめる（実装の MR） |
| 備品の数 | 26件：管理中25件、廃棄1件。種別は、最初のデータの6種類（種別のIDは、最初のデータのとおり） |
| 貸出 | 入れない（貸出は、画面で借りて試す） |

管理番号は、画面設計（備品の入力）のとおり、頭文字を種別の頭文字（最初のデータ：PC=A、ヘッドセット=B、マウス=C、カメラ=D、モニター=E、アダプタ=F）にそろえる（画面で登録するときに、種別が自動で選ばれる形と同じ）。

| 管理番号 | 種別 | 数 | 試すこと |
|---|---|---|---|
| A001〜A008 | PC | 8 | メーカー・モデルを入れ、サイズ・解像度・昇降・ピボットは null |
| E001〜E008 | モニター | 8 | サイズ（例：24インチ）・解像度（例：1920×1200）・昇降・ピボットを入れる（true・false の両方） |
| C001〜C004 | マウス | 4 | メーカー・モデルを入れ、そのほかは null |
| B001・B002 | ヘッドセット | 2 | 同上 |
| D001 | カメラ | 1 | 同上 |
| F001・F002 | アダプタ | 2 | F002 は、メーカー・モデルが null |
| A009 | PC | 1 | 廃棄（`DISPOSED`。廃棄日は固定の日付（2026-10-31））。S-06 の一覧に出ないこと |

- 管理中は全部で25件なので、S-06 の「さらに表示」（20件を超える）を試せる。種別の絞り込み・キーワード（管理番号・メーカー・モデル）も試せる。
- 最終確認日（last_confirmed_on）は入れない（空）。購入日・保証期限・シリアルNo・メモも入れない。
- 作成者・更新者（created_by・updated_by）は入れない（空）。
- 本番では入らない：`application.yml` の置き場所は、今までどおり `classpath:db/migration` だけ。
- 次の文書にも、備品が入ることを足す：`はじめての環境構築ガイド.md` の「テーブルと開発用のユーザが自動で作られる」の所（実装の MR で）。

## 5. 入力チェック

確かめることは3つに分ける（CLAUDE.md 5章。2026-11-15 に変えた。お手本は api.equipment.category）。

**1段目：形式のチェック（RestInDto）**
- 画面から受け取る値（`<頭>RestInDto`）の項目に、チェックの印（`@NotBlank`・`@Size` など。Bean Validation と呼ぶ）を付け、Controller の引数に `@Valid` を付ける。
- 印の `message` には、画面設計のメッセージをそのまま書く。例：`@NotBlank(message = "名前を入力してください")`
- 誤りがあれば、GlobalExceptionHandler が 400 と errors（入力欄ごとのメッセージ）に変えて返す（3.6）。
- 形式のチェックの前に値を直すとき（前後の空白を取る、大文字にする など）は、RestInDto の `@JsonCreator` のコンストラクタで、common.text.TextInputs を使って直す。

**2段目：DB との整合性と Enum のチェック（ServiceInDto）**
- Controller が、RestInDto・パスの値・ログインしている人の ID から `<頭>ServiceInDto` を作る。
- ServiceInDto に、common.validation の自作のチェック用アノテーションを付ける（中身は ConstraintValidator を実装した `<アノテーションの名前>Check`。dao.criteria の Criteria クラス（3.22）を呼んで読む。読むだけ。2026-12-07 に、Mapper を直接読む形から変えた。まだ直していないものは、Mapper を直接読んでいる）。
- ServiceInDto は、親の `BaseServiceInDto`（loginUserId・warningConfirmed。3.21）を継承する。
- ServiceImpl が、`@Transactional` の中で、書き換えの前に ServiceInDtoChecker#check を呼ぶ。ServiceInDtoChecker は、Spring の Bean Validation（jakarta.validation.Validator）で、groups の順（ServiceCheckOrder.First → Second → groups なし）に確かめ、ある段で守れなければ、そこで止める。
- 守れないときの返し方は、payload（ServiceErrorType）で決める。

| payload | 例外 | status | message・errors |
|---|---|---|---|
| ServiceErrorType.NotFound | NotFoundException | 404 | 決まった文。errors なし |
| ServiceErrorType.Conflict | ConflictException | 409 | アノテーションの message（画面設計の文）。errors なし |
| ServiceErrorType.BusinessRule | BusinessRuleException | 400 | アノテーションの message（画面設計の文）。errors なし |
| ServiceErrorType.Forbidden（ZPOP-65 で足す） | ForbiddenException | 403 | アノテーションの message（画面設計の文）。errors なし。「ほかの人の貸出・備品は操作できない」（IDOR）に使う |
| なし | FieldErrorException | 400 | 「入力内容に誤りがあります。」。errors に入力欄ごとの文（ServiceInDto の項目の順） |

- 1つの段で2つ以上の種類が出たら、NotFound → Forbidden → Conflict → BusinessRule → 入力欄のエラーの順に、先のものを返す（Forbidden は ZPOP-65 で足す）。
- クラスに付けるチェック（2つ以上の項目を見るもの）は、アノテーションの中の Target という interface を ServiceInDto が実装して、値を渡す。入力欄のエラーにするときは、CategoryChecks#addFieldViolation のように、誤りを入力欄に付ける。
- 今あるチェック用アノテーション（種別）：CategoryExists（forUpdate で行を押さえる）、CategoryVersionMatches、CategoryNameNotDuplicated、CategoryInitialNotDuplicated、CategoryNotInUse。使い方は equipment/category/ の詳細設計。
- 今あるチェック用アノテーション（ユーザ）：UserExists（G-02。ユーザのID が、削除されていないユーザを指しているか。payload：NotFound で 404。行は押さえない）、UserCodeNotDuplicated・UserEmailNotDuplicated（G-03。ユーザID・メールアドレスが、削除されていないユーザと重ならないか。payload は付けず、入力欄 userCode・email のエラー 400。項目に付ける）、UserDeletable（G-05。ユーザを削除できるか。自分自身 → 借りている備品がある → 「権限を管理する」を持つ人がいなくなる、の順に確かめ、最初の1つの文だけを返す。payload：BusinessRule で 400。文はコード E00063・E00062・E00064。クラスに付ける。数えるだけで行は押さえないので、呼ぶ側が順番の行と削除するユーザの行を押さえてから確かめる）。同時に登録されて重複禁止に当たった DuplicateKeyException を入力欄のエラーに変える道具は UserChecks#duplicateKeyToFieldError（CategoryChecks と同じ作り）。G-04 で、次の4つを足した（どれもクラスに付ける）：UserVersionMatches（ユーザの version が、画面を開いたときと同じか。payload：Conflict で 409。文はコード E00069）、UserEmailChangeAllowed（操作する人にない権限項目を持つ人のメールアドレスは、PERMISSION_MANAGE がないと変えられない。payload：Forbidden で 403）、UserEmailNotDuplicatedExceptSelf（メールアドレスが、自分以外の削除されていないユーザと重ならないか。payload は付けず、入力欄 email のエラー 400）、UserRoleChangeKeepsPermissionManager（ユーザの権限を変えても「権限を管理する」を持つ人が残るか。payload：BusinessRule で 400。文はコード E00074。人の数え方は PermissionManagerCounter。数えるだけで行は押さえないので、呼ぶ側が順番の行と変えるユーザの行を押さえてから確かめる）。使い方は user/ の詳細設計（G-02〜G-05）。
- 今あるチェック用アノテーション（権限）：RoleExists（H-02。権限のID が、削除されていない権限を指しているか。行は押さえない）、RoleNameNotDuplicated（H-03。権限の名前が、削除されていないほかの権限と重ならないか。payload は付けず、入力欄 name のエラー 400。文はコード E00058。クラスに付ける）、RoleVersionMatches（H-04。権限の version が、画面を開いたときと同じか。payload：Conflict で 409。文はコード E00075。クラスに付ける）、PermissionManagerRemains（H-04。権限項目を変えても「権限を管理する」を持つ人が残るか。payload：BusinessRule で 400。文はコード E00074。クラスに付ける。数えるだけで行は押さえないので、呼ぶ側が順番の行を押さえてから確かめる。人の数え方は、部品 PermissionManagerCounter（「権限を管理する」を持つ権限ごとの、削除されていないユーザの数）にまとめ、UserDeletable と共用する）、RoleNotDefault（H-05。一般社員の権限でないか。payload：BusinessRule で 400。文はコード E00073）、RoleNotInUse（H-05。権限を使っている、削除されていないユーザがいないか。payload：BusinessRule で 400。文はコード E00072 に人数を入れる。数えるだけで行は押さえないので、呼ぶ側が権限の行を押さえてから確かめる）。同時に登録されて重複禁止に当たった DuplicateKeyException を入力欄のエラーに変える道具は RoleChecks#duplicateKeyToFieldError（CategoryChecks と同じ作り）。使い方は role/ の詳細設計（H-02〜H-05）。

**3つ目：業務チェック（Validator）**
- ServiceImpl が読んだ・計算した値が要る業務チェック（例：貸出の期間の重なり、その人が借りている備品か）は、その API の `validator.<頭>Validator`（`@Component`）に書く。common には置かない。
- ServiceImpl が `validator.<頭>ValidatorDto` に値を入れて、`@Transactional` の中で、書き換えの前に呼ぶ。守れなければ、その場で 6章の例外を投げる。読むだけ。
- メソッドは、エラー用の `validateError` と、警告用の `validateWarning` に分ける（必要なものだけを作る）。呼ぶ順番は、ServiceInDtoChecker#check → `validateError` → `validateWarning` → 書き換え。警告は、`warningConfirmed`（親の ServiceInDto が持つ）が true なら出さない。詳しくは 3.21。

設定値（AppProperties）は、起動時に入力チェックをする。値がなければ起動しない（3.7）。


## 6. エラー

返す message の文（common.error.ApiMessages）。API設計 v1.1 の2.4 と同じ。エラーと警告の文は、コード（E00022・W00088 など）を付けて、errormessage.properties で管理する方向に移す（3.21。メッセージ一覧 1.1）。今ある文は、そのまま動く。

| 定数 | status | 文 |
|---|---|---|
| SUCCESS | 200・201・202 | 処理が正常に完了しました。 |
| VALIDATION_ERROR | 400 | 入力内容に誤りがあります。 |
| CSV_ERROR | 400 | エラーがあったため、更新していません。直してからもう一度アップロードしてください。 |
| CSV_ENTRY_ERROR | 400 | エラーがあったため、登録していません。直してからもう一度アップロードしてください。（一括登録 I-01〜I-03。E00104） |
| BAD_REQUEST | 405・415 など | リクエストの形が正しくありません。（設計書にない。10章の1） |
| UNAUTHORIZED | 401 | ログインしてください。 |
| FORBIDDEN | 403 | この操作を行う権限がありません。 |
| NOT_FOUND | 404 | 対象が見つかりません。 |
| INTERNAL_ERROR | 500 | 問題が発生しました。時間をおいて、もう一度お試しください。続く場合は総務に連絡してください。 |
| SERVICE_UNAVAILABLE | 503 | 現在利用できません。 |
| CONFLICTING_OPERATIONS | 503 | ただいま操作が重なっています。時間をおいて、もう一度お試しください。（デッドロックのとき。3.6。ZPOP-193） |

各機能が使う例外：

| 例外 | status | 使う場面 | message |
|---|---|---|---|
| BusinessRuleException(文) | 400 | 決まりに合わない操作 | 画面設計の文を渡す |
| NotFoundException() | 404 | 見つからない（削除された備品など） | 決まった文 |
| FieldErrorException(入力欄, 文) ／ FieldErrorException(入力欄のエラーの一覧) | 400 | DB との整合性のチェックの結果を、入力欄の下に出すエラーとして返すとき（新しい形では、ServiceInDtoChecker が payload のないチェックの誤りから作る）。例：種別の名前・頭文字が、ほかの種別ともう重なっている（画面設計 16章） | 決まった文「入力内容に誤りがあります。」。入力欄ごとの文は ErrorItem.ofField(入力欄, 画面設計の文)。受け取った値だけで分かる形式のチェックには使わない（RestInDto の印で行う） |
| ConflictException(文) | 409 | ほかの人が先に保存した、すでに貸し出されている、すでに返却されている | 画面設計の文を渡す |
| ForbiddenException(文) | 403 | ほかの人が借りている貸出履歴・備品を操作しようとした（B-03。B-04） | 画面設計の文を渡す（ZPOP-65 で足す。3.20） |
| CsvErrorException(行のエラーの一覧) ／ CsvErrorException(文, 行のエラーの一覧) | 400 | CSVの行にエラーがある | 文を渡さなければ CSV_ERROR（E-02 の更新）。一括登録は CSV_ENTRY_ERROR を渡す。行ごとの理由は ErrorItem.ofCsvRow(行番号, 管理番号, 理由)。管理番号がない取り込み（I-01）は null |
| ServiceUnavailableException() | 503 | A-08 でデータベースにつながらない | 決まった文 |
| UnauthorizedException(文) | 401 | ログインできなかった（A-01）、ログイン状態が読めなくなった（A-03） | A-01 は画面設計の文「メールアドレスまたはパスワードが違います」、ほかは ApiMessages.UNAUTHORIZED |
| WarningException(コードの配列) | 200 | 警告（実行する前に、画面に確かめる。C-05 など。Validator の `validateWarning` が投げる） | data に warning と messages（文）。コードは返さない（3.21。API設計 2.4.1） |

## 7. 設定値

### 7.1 このシステムの設定値（AppProperties。application.yml の `app:`）

| application.yml の名前 | 値 | もとにした設計書 |
|---|---|---|
| app.base-url | http://localhost:8080（環境ごとに上書き） | API設計 6章「アプリのアドレス」 |
| app.time-zone | Asia/Tokyo | 「時刻の基準」 |
| app.reminder-cron | "0 0 9 * * *" | 「催促の処理を動かす時刻」 |
| app.remember-me-validity | 60d | 「ログインしたままにする期間」 |
| app.password-link.reset-validity | 30m | 「リンクの有効期限（再設定）」。総務が送り直すリンク（RESEND）にも使う |
| app.password-link.lock-validity | 30m | 「リンクの有効期限（ロック）」 |
| app.password-link.registration-validity | 3d | 「リンクの有効期限（ユーザ登録）」 |
| app.password-link.request-interval | 5m | 「再設定の依頼の間隔」 |
| app.lock-threshold | 5 | 「ロックまでの回数」 |
| app.csv-max-size | 1MB | 「CSVの大きさの上限」 |
| app.slack.bot-token | （秘密。secret.yml か環境変数） | 「Slackのボットトークン」 |
| app.initial-admin-email | （秘密。secret.yml か環境変数） | 「最初の総務の担当者のメールアドレス」 |
| app.initial-admin-id | （秘密。secret.yml か環境変数） | 「最初の総務の担当者のユーザID」（半角の英数字30文字まで。ZPOP-448。テーブル.md 5章） |
| app.test-support.enabled | false（test プロファイルだけ true） | 「テスト用の切り替え」 |

秘密の値（ボットトークン・メールアドレス・ユーザID）は、AppProperties を文字にしたとき（ログに出たときなど）に「(秘密)」と表示する。

API設計 6章の「データベースの接続先・ユーザ名・パスワード」は、Spring Boot の決まった名前（spring.datasource.*）で渡す。「見張り役の通知先・状態」は monitor の設定なので、ここには入れない。

### 7.2 プロファイルごとの違い

| 設定 | dev | test | prod |
|---|---|---|---|
| データベース | equipment_dev | equipment_test | 環境変数 |
| テーブルを消すこと | 許さない | 許す（テストの前に作り直すため） | 許さない |
| テスト用の切り替え | 無効 | 有効 | 無効 |
| ログインのクッキーの Secure（HTTPSのときだけ送る） | なし（PCはHTTPSでないため） | なし | あり |
| X-Forwarded-*（CloudFront・ALBを通ったことを示す見出し）を読む | 読まない | 読まない | 読む（`server.forward-headers-strategy: framework`） |
| ログの出し先 | 画面とファイル | 画面だけ | 画面だけ |

ログインのクッキーは、どのプロファイルでもプログラムから読めない設定（HttpOnly）にする。

## 8. ログ

| 項目 | 作り |
|---|---|
| 1行の形 | `2026-11-03T19:11:41.456+09:00 INFO  [スレッド名] クラス名 - 内容`（操作した人は付けない。3.4） |
| 出し先（dev） | 画面（標準出力）と、Server のフォルダの logs/equipment.log。ファイルは1日ごとに分け、30日分残す |
| 出し先（test・prod） | 画面（標準出力）だけ。本番で CloudWatch Logs に送る方法は ZPOP-48 で決める |
| 500 のとき | GlobalExceptionHandler が ERROR で、エラーの詳しい中身を残す |

残さないもの（CLAUDE.md 5章）を守るための作り：

- 送られてきた値（JSONの中身）は、ログに出さない。そのため、パスワードや合言葉がログに入らない。
- AppProperties を文字にしたとき、秘密の値は「(秘密)」と出す。
- Spring Boot が仮のユーザを作り、そのパスワードをログに出す仕組み（UserDetailsServiceAutoConfiguration）は使わない（10章の5）。

## 9. テスト

証跡：Document の evidence/20261103_単体結合API_基盤/

| テストのクラス | 種類 | 確かめること |
|---|---|---|
| common.config.AppPropertiesTest | 単体（アプリを起動） | 設定値が API設計 6章のとおりに読み込まれる／テストの設定では、テスト用の切り替えが有効になる／記録に出ても、秘密の値は見えない／時計は日本時間／日付は 2026-11-02、日時は 2026-11-25T09:00:00+09:00 の形で返す |
| common.error.ApiResponseTest | 単体 | 正常時：status・message・data・errors の4つがあり、errors は null／作った・受け付けた：status は 201・202、返すものがないときは data が null／入力の誤り：data は null、errors に入力欄ごとのメッセージ。行番号・管理番号の項目は出さない／CSVの行のエラー：errors の1件に row と managementNo が入り、field は null |
| common.error.GlobalExceptionHandlerApiTest | 単体（API） | 正常時：200／入力の誤り：400／JSONの形が壊れている：400／数字の欄に文字：400／決まりに合わない操作：400／見つからない：404／存在しないアドレス：404／ぶつかった：409／業務チェックの入力欄のエラー（FieldErrorException）：400／CSVの行のエラー：400／思いがけない不具合：500。詳しい中身は返さない／必要な権限項目がない：403／必要な権限項目がある：200 |
| common.security.SecurityApiTest | 単体（API） | ログインせずに、ログインが必要なAPIを呼ぶと 401／CSRFの合言葉を付けずにPOSTすると 403／合言葉は XSRF-TOKEN クッキーで渡され、X-XSRF-TOKEN 見出しで送り返すと通る／合言葉が違うと 403／Spring Boot の仮のユーザを作らない／ユーザIDがログに付き、合言葉のクッキーも同じ処理で渡される（2つのフィルターが両方動く） |
| common.web.SpaWebConfigTest | 単体（API） | 画面のアドレス（/loans、/equipment/12、/login）では、ログインしていなくても index.html を返す／トップ（/）では index.html に回す（Spring Boot の最初のページの仕組み）／ないファイル（/assets/なし.js）は 404／/api/ で始まる存在しないアドレスは、今までどおり 404 の JSON |
| common.slack.SlackApiSenderTest | 単体（Slack の部品を Mockito の偽物にする） | 送れた：SENT で、見つけたユーザーのIDを宛先に、見出し・本文の入った文を、リンクのプレビューなしで送る／ユーザーが見つからない（users_not_found）：USER_NOT_FOUND で、メッセージは送らない／Slack がほかの error で断った・メッセージの送信が ok でない・通信の失敗：FAILED／トークンが空：FAILED で、Slack を呼ばない／記録（ログ）に、本文・見出し・トークンが出ない |
| common.slack.FakeSlackSenderTest | 単体（時計を止める） | 送ると SENT が返り、記録に宛先・見出し・本文・送った日時（日本時間）が、送った順で入る／clear で空になる／記録を読んだあとに送っても、読んだ一覧は変わらない |
| common.slack.SlackTestSupportApiTest | 単体（API） | テストの設定：GET で送った内容が古い順に出る・1通もなければ空／DELETE で空になる／ログインなし・CSRFの合言葉なしで呼べる。本番の設定（`app.test-support.enabled` を false にして起動）：GET・DELETE とも 404 で、SlackSender は SlackApiSender、読み出しの controller はない |
| common.passwordlink.PasswordLinkTokensTest | 単体 | 合言葉は43文字で、URL に使える文字だけ（英数字・「-」「_」）／毎回違う（1000個で重ならない）／ハッシュは64文字の16進数（小文字）で、同じ合言葉なら同じ値・違えば違う値／既知の値（"abc" の SHA-256）と一致する |
| common.passwordlink.PasswordLinkIssuerApiTest | 単体（API。データベースを使う） | 用途ごとの有効期限（RESET・LOCK・RESEND は30分、REGISTER は3日）／保存するのはハッシュで、合言葉そのものは保存されない（アドレスの合言葉のハッシュが token_hash と同じ）／アドレスは `<app.base-url>/password-set?token=…`（base-url の終わりの「/」は除く）／前のリンク（未使用・未無効）が無効になり、使用済みのリンクと、ほかの人のリンクは変わらない／前のリンクが0件のときは、書き換えない（PasswordTokenCriteria#revokeActiveByUserId が 0 を返す）／前のリンクが複数あるときは、全部が無効になる／ログに合言葉が出ない／前のリンクが1つもない人（初めて）でも、エラーにならず、新しいリンクが1つだけできる／前のリンクが複数あり、使用済み・もとから無効のものが混ざるとき、有効なものだけが無効になる（ZPOP-467）。読んだあと、書き換えるまでの間に変わったリンクを変えない確かめと、0件のとき書き換えの SQL を出さない確かめは、PasswordTokenCriteriaTest に書いた（部品の中の SQL を見るため） |
| common.passwordlink.PasswordLinkIssuerLockTest | 単体（同時に動かす。データベースを使う。@Transactional なし） | 前のリンクがある人への A-04 ×2 と、G-03 ×2 を同時に動かしても、デッドロック（503）・500 にならず、前のリンクが無効になり、有効なリンクが1人に1つ／同じ人への A-04 を5つ同時に動かしても同じ（ZPOP-467。3.23 の12）
| common.passwordlink.PasswordLinkTestSupportApiTest | 単体（API。データベースを使う） | テスト用のリンクを作る・消す API：テストの設定では、用途ごとに作れる・合言葉で A-05 が通る・5分に1回の決まりに当たらない・ユーザがいなければ 404・用途が誤りなら 400・DELETE で全部消える。本番の設定では Bean がなく、POST・DELETE とも 404 |
| common.calendar.MonthlyConfirmationRuleTest | 単体（時計を止める） | 今月の1日（月の初日・末日・年の変わり目）／今月なら確認済み／未記入・先月・去年の同じ月は未確認／日本時間の月で判定する（UTC ではまだ前の月の時刻） |
| common.calendar.HolidayCalendarApiTest | 単体（データベースを使う） | V3 で入れた祝日（1,067件。最初・最後の日）／祝日・平日の判定（最後の日より後は平日扱い）／「その日かそれより前の平日」（土日・祝日・ゴールデンウィークの続き）／実際の祝日での催促日・催促の日時・催促を送ってよい日（25日が祝日のときは祝日を足して確かめる） |
| common.calendar.ReminderCalendarTest | 単体（時計を止める。祝日は偽物） | 催促日（25日が平日・土曜・日曜・祝日・祝日が続くとき）／催促の日時（日本時間。cron の時刻。毎日1回の形でなければ 9:00。cron の誤りで作れない）／今月の催促の日時を過ぎたか（前日・前の分・ちょうど・あと。土日にずれた月。設定の時刻）／今月（月末・年の変わり目）／催促を送ってよい日か（催促日の前・当日・あと・土日祝日・月の替わり） |
| common.csv.CsvWriterTest | 単体 | BOM・カンマ・CRLF／行が0件なら見出しだけ／null は空／要るときだけ引用符／数式の無害化（`'` がすでに続く値を含む。全角と途中の記号には足さない）／無害化のあとに引用符 |
| common.csv.CsvReaderTest | 単体 | 改行3種・空の値と行／引用符（中のカンマ・改行・`""`・途中の `"`）／BOM・CP932／0バイト／読めない文字コード・引用符の誤り／CsvWriter が作ったものを読み戻す |
| common.csv.CsvDatesTest | 単体 | 受け付ける形（1〜2桁の月日・`/` と `-`・うるう日）／ほかの形は null（区切りが2つで違う・全角の数字・前後の空白など）／暦にない日は null |
| common.validation.CsvFileCheckTest | 単体 | 未選択・名前が空／拡張子（大文字・.csv でない）／1MB ちょうどと1バイト超え／確かめる順 |
| common.error.MultipartLimitTest | 単体（本物のサーバーを起動） | 5MB は API まで届く／10MB を超えると 400 と E00047 の文／255文字の日本語のファイル名でも受け付ける |
| api.equipment.mine.search.item.EquipmentMineSearchItemApiTest | API（データベースを使う） | B-01：401・403／借りていないとき／1件の形・null／今月確認済み・並び順（未確認が上、貸出日の古い順）／期限超過（昨日・今日・明日・なし）／自分の分だけ（ほかの人・返却済み・取り消し）／管理中でない・削除された備品は出ない／すべて確認済み／催促の日時（+09:00 の形） |

テストを書くときの決まり（CLAUDE.md 6章）：

- POST・PUT・DELETE を送るときは、`CsrfTestHelper.csrfToken(mockMvc)` を使う。Spring Security のテスト用の `csrf()` は使わない（10章の7）。
- ログインした状態は、`@WithMockUser`（権限項目は `authorities` で指定）か、`authentication(...)` で作る。本物のログインを通すときは、A-01 を呼んで受け取ったセッション（MockHttpSession）を次のリクエストに渡す（auth の AuthApiTestBase・LoginApiTest がお手本。3.10）。開発用のユーザ（4章）を使える。

## 10. 設計書にない判断

人に確認してほしい点。

1. **405・415 などのときの文**：API設計 2.4 の表にない誤り（使えない操作の種類など）の message を「リクエストの形が正しくありません。」にした。
2. **401・403・404・503 の文**：API設計 v1.1 の2.4 に書いた文（「ログインしてください。」など）は、この作業の中で決めた。画面設計にはない文。
3. **@PreAuthorize で止められたときの番号**：ログインしていなければ 401、していれば 403 にした。ログインが必要なアドレスは、その前にフィルターで 401 になるので、実際に 401 になるのは「ログインなしで呼べるAPIに @PreAuthorize を付けた」ときだけ。
4. **データベースにつながるまで待つ時間を5秒にした**：見張り役の10秒より短くするため。全部のAPIに効く設定で、5秒たってもつながらなければ、そのAPIはエラーになる。
5. **UserDetailsServiceAutoConfiguration を外した**：外さないと、Spring Boot が仮のユーザを作り、そのパスワードをログに出すため。ログイン（ZPOP-55）は UserDetailsService を使わずに作ったので、外したままでよい。
6. **本番で X-Forwarded-* を読む設定にした**：CloudFront・ALB を通ったときに、HTTPS で来たと正しく分かるようにするため。実際の通り道に合うかは ZPOP-48 で確かめる。
7. **テストで csrf() を使わない決まりを足した**：作る途中で、csrf() がほかのテストと共有している CsrfFilter の中身を書き換え、あとで動くテストで合言葉のクッキーが出なくなる不具合が起きたため。
8. **Bean にしないフィルターの印の名前**：Bean にしないフィルター（OncePerRequestFilter。今は CsrfCookieFilter）は名前がなく、「もう動いた」という印の名前が、ほかのフィルターとぶつかるおそれがあった。ぶつかると片方が動かなくなるので、クラスの名前で印を作るようにした。
9. **開発のログファイルを30日分残す**：設計書には、AWSの保管期間（90日）しか書いていない。開発のPCの容量を考えて30日にした。
10. **MyBatis を手で足した**：Spring Initializr（Spring Boot の雛形を作る公式のサービス）が、MyBatis を Spring Boot 4.1.2 と合わないものとして扱ったため。MyBatis 公式の mybatis-spring-boot-starter 4.1.0（Spring Boot 4.1.0 に合わせた版）を使い、テストがすべて通ることを確かめた。

11. **Gradle のプロジェクト名をフォルダ名と同じにした**：Eclipse は、ワークスペースの直下にあるプロジェクトの名前を、フォルダ名と同じにする必要がある。初めは `equipment` にしていたため、Eclipse が読み込みを止めた。そのため `EquipmentManagementSystem_Server` にした。組み立てたファイルの名前も EquipmentManagementSystem_Server-0.0.1-SNAPSHOT.jar になる。

12. **画面のアドレスで index.html を返す作り（3.9）**：API設計 2.1 の「画面とAPIを同じアドレスで出す」を実現するため。名前に「.」を含むアドレスは、ファイルがなければ 404 にした。
13. **組み立てた画面の取り込み方（3.9）**：リポジトリが分かれているため、Server の組み立てのときに隣の Client の dist を取り込む形にした。dist を作る（npm run build）のは人。手順は AWSにアプリを置くタスク（ZPOP-49）の手順書に書く。

14. **Slack Java SDK 1.49.0（com.slack.api:slack-api-client）を build.gradle に足した（ZPOP-123）**：CLAUDE.md 3章で使ってよいと決めてあるライブラリ。版は Maven Central の最新（2026-11-15 時点）。外から見えるか：いいえ。
15. **送った内容を読み出すAPIの形（3.13）**：API設計にアドレスや返す値がなかったので、`GET・DELETE /api/test-support/slack-messages`、返す値は `{ "messages": [ … ] }` にした（2026-11-15 に人が決めた）。外から見えるか：いいえ（テストのときだけ動く）。
16. **送れなかったときは、例外でなく結果の値で返す（3.13）**：画面設計 9章・基本設計書 6章は、「送れなかったときは、呼ぶ側ごとに違う扱い（S-02 は同じ文、G-03 は送れなかったと出す、催促は履歴に失敗）」と決めているため、呼ぶ側が結果で分けられるようにした（2026-11-15 に人が決めた）。外から見えるか：いいえ。
17. **SecurityConfig に `/api/test-support/**` を足した（3.2・3.13）**：読み出しAPIを、ログインなしで、CSRFの合言葉なしで呼べるようにするため。本番・開発では controller がないので、404。外から見えるか：いいえ。
18. **DMの文の見た目（3.13）**：画面設計 9章は「見出し」と「本文」だけを決めていて、見た目の決まりがないので、見出しを太字（`*見出し*`）にし、空行をはさんで本文を続けた。外から見えるか：**はい**（Slack に出る見た目）。
19. **Slack の待ち時間は、SDK のままにした**：接続・読み・書きとも、SDK の初めの設定（10秒）。A-04 などは、Slack が遅いとき、その分だけ返事が遅くなる。短くしたいときは、呼ぶ機能のタスクで決める。外から見えるか：はい（返事の遅さ）。
20. **本物の送り先は、DMの宛先を Slack のユーザーIDにした**：`chat.postMessage` に、メールアドレスで見つけたユーザーのIDを宛先として渡すと、アプリとのDMに届く（基本設計書 6章「DMの送り方」）。外から見えるか：いいえ。

21. **パスワード設定用のリンクの合言葉は、SecureRandom の32バイトを Base64URL にした43文字にした**：機能一覧 6章の3「推測されにくいランダムな文字列」を満たす長さ。外から見えるか：はい（DMのリンクの長さ。長くない）。
22. **リンクのアドレスを `<app.base-url>/password-set?token=<合言葉>` にした（3.14）**：画面設計に S-03 のアドレスがないため。S-02 の `/password-reset` に合わせた。S-03（ZPOP-105）で、同じアドレスの画面を作る。外から見えるか：**はい**（DMのリンク）。
23. **前のリンクを無効にするとき、用途が違っても無効にする（3.14）**：画面設計 5章は「同じ人に新しいリンクを送ったとき、それより前のリンク」と書いていて、用途を分けていないため。たとえば、ユーザ登録のリンクを持つ人が、再設定を依頼すると、登録のリンクは使えなくなる。外から見えるか：はい。

24. **ServiceInDto の親クラスを `BaseServiceInDto` にした（3.21。ZPOP-197）**：loginUserId と warningConfirmed を、すべての API で使えるようにするため。子のコンストラクタは手で書く（`@SuperBuilder` は使わない）。人が決めた（2026-12-06）。
25. **エラー・警告の文を、コードで管理する（errormessage.properties。3.21）**：エラーは E ＋ 5桁、警告は W ＋ 5桁（番号は重ならない）。文は、メッセージ一覧が正本。ErrorMessages は、コードにない文字は、そのまま返す（今の文を、少しずつ移すため）。人が決めた（2026-12-06）。
26. **警告を、Validator の `validateWarning` に書き、WarningException で返す（3.21）**：エラー用と警告用でメソッドを分ける。人が決めた（2026-12-06）。警告の文（W00088・W00089）の言い回しも、人が確認した（2026-12-06）。
27. **開発用のユーザのユーザIDを S00001（総務）・E00001（一般社員）にした（4章）**：ユーザIDの追加（ZPOP-447）で、user_code が必須になったため、AI が決めた。外から見えない（開発とテストだけ）。まだ確認していない。
28. **InitialAdminEmailCallback の名前を変えない（テーブル.md 7章の No.9）**：ユーザIDの確かめも足すが、変える範囲を小さくするため。名前と役割がずれるので、実装のときに変える案も人に確かめる。まだ確認していない。
29. **DB の読み書きを Criteria クラス（dao.criteria）に書く（3.22）**：人が決めた（2026-12-07）。ServiceImpl では DB から読まない。対象は、取得も書き換えも。置き場所は dao.criteria。今ある API も、まとめて直す（別の作業）。
30. **Criteria クラスやメソッドを足すのは、機能の作業の中で足してよい（3.22）**：MyBatis Generator が作るファイルと違い、手で書くものなので。足したら、相手に伝える。AI が決めた。まだ確認していない。
31. **Criteria クラスの決まりを、Validator・Controller・チェック用アノテーション・common の部品にも広げた（3.22）**：C-05 の設計がチェック用アノテーションでも使うため、AI が決めた。あわせて、メソッドの名前の付け方（find…・list…・exists…・count…・ForUpdate・IncludingDeleted）、`@Transactional` は ServiceImpl のまま（Criteria クラスに付けない）、`ArchitectureTest` で依存を禁止すること（直し終わるまでは例外の一覧）も、AI の案。まだ確認していない。
32. **今ある API・部品（44クラス）を、1つの MR でまとめて Criteria クラスに直す（3.22。ZPOP-451）**：人が決めた（2026-12-07。「まとめて出して良いです」「変えてよいです」）：**1つの MR にまとめること**と、そのために common・dao.criteria・担当が相手かもしれない API をまとめて変えること（criteria.md 8章・9章 No.10）。設計は [criteria.md](criteria.md)。外から見えるか：いいえ（動きは変えない）。
33. **Criteria クラスのメソッドの正本を criteria.md に置き、各 API の7章の表は書き直さない（3.22・criteria.md 9章 No.1）**：同じ内容が2か所に分かれて食い違うのを防ぐため。3.22 は「7章を Criteria クラスのメソッドの表に直す」と書いていたので、それを変える提案。AI が決めた。人が確認した（2026-12-07。「それで良い」）。
34. **3.22 に書いた「すでにある API・部品」の数（19・14・13・1）を、実際のコードを数えた44に直した**：api 20、common.validation 12、common のほかの部品 12（Validator は Mapper を使っていない）。AI の数え違い。外から見えるか：いいえ。
35. **デッドロックは、どの機能でも許さない。行を押さえる順番（種別 → 貸出履歴 → 備品。ユーザ → パスワード設定用のリンク）と、備品を足す・変える側は種別を先に FOR SHARE で押さえること、K-04 は備品を普通の読み方で数えることを、3.23 に書いた**（ZPOP-193）：起きてしまったときは、再試行せず、503 と専用の文で返す（これも人が決めた。文も人が確認した）。人が決めた（2026-12-12。決まりそのもの）。順番の細かい形（種別を先に押さえる、K-04 を普通の読みにする、A-06 の順を直す）は、AI の案で、人の確認はまだ。監査は、DB を動かしておらず、InnoDB の動きの一部は推測。
36. **パスワード設定用のリンクの、前のリンクを無効にする書き方を、2段階に直した（3.14 の3・3.23 の12）**（ZPOP-467）：G-03 の単体テスト（LockTest）で、実機で、デッドロック（503）が起きた。0件の UPDATE の隙間ロックが原因。人が決めた（2026-12-20。案1：「あるときだけ無効に」。ロックをかけない読みで調べ、あるときだけ書き換える）。呼ぶ側の決まり（最初の読み書きでユーザの行を押さえる。3.14）は AI の案で、人の確認はまだ。外から見えるか：いいえ（起きたら 503 だったものが、起きなくなる）。

## 11. 画面（Client）の共通部品

画面（Client）の基盤。ZPOP-22 で作った。

### 11.1 使う部品と版

package.json に版を固定して書く（`^` などの幅を付けない）。

| 部品 | 版 | 役割 |
|---|---|---|
| React・React DOM | 19.3.1 | 画面を作る部品 |
| React Router | 8.5.1 | 画面の切り替え |
| MUI（@mui/material） | 9.5.0 | 画面の部品集 |
| Emotion（@emotion/react・@emotion/styled） | 11.14.0・11.14.1 | MUI が見た目を付けるのに使う部品 |
| Vite・@vitejs/plugin-react | 8.3.5・6.2.1 | 開発用のサーバーと、画面の組み立て |
| TypeScript | 7.0.2 | 型の確かめ（`npm run typecheck`） |
| @types/react・@types/react-dom | 19.3.0 | React の型の情報 |
| Playwright（@playwright/test） | 1.63.0 | 画面のテスト |

- Node.js は 22.22 以上が要る（React Router 8 の条件）。
- Playwright のテストで使うブラウザは、最初に1回 `npx playwright install chromium` で入れる。

### 11.2 ファイル構成

```
EquipmentManagementSystem_Client/
├─ package.json・package-lock.json   使う部品と版、コマンド
├─ index.html                          画面の入口のHTML
├─ vite.config.ts                      開発用のサーバー（5173番）と、/api を Spring Boot に回す設定
├─ tsconfig.json                       TypeScript の設定
├─ playwright.config.ts                画面のテストの設定（11.7）
├─ src/
│  ├─ main.tsx                         入口。テーマ、メッセージ、画面の切り替えを組み立てる
│  ├─ routes.tsx                       URLと画面の対応表
│  ├─ vite-env.d.ts                    Vite の型の情報
│  ├─ common/
│  │  ├─ api/client.ts                 APIを呼ぶ部品（11.3）
│  │  ├─ api/useApi.ts                 APIの値を取り込んで持っておく部品（11.3）
│  │  ├─ auth/                         ログイン中の人（AuthProvider・RequireLogin・authApi・permissions・types。11.9）
│  │  ├─ components/AppLayout.tsx      全画面の枠（ヘッダー・メッセージの帯・中身）
│  │  ├─ components/Header.tsx         共通ヘッダー（11.4）
│  │  ├─ components/menuItems.ts       ヘッダーのメニューに出す画面の一覧（11.4）
│  │  ├─ components/MessageProvider.tsx メッセージの帯（11.5）
│  │  ├─ components/ConfirmDialog.tsx  確認ダイアログ（11.6）
│  │  ├─ components/SubmitButton.tsx   押したら処理が終わるまで押せないボタン（11.6）
│  │  ├─ components/TopPlaceholderPage.tsx 仮のトップ画面（ログインが要る。S-05・S-07 ができたら置き換える）
│  │  ├─ components/ErrorPage.tsx      エラー画面 S-19（11.10）
│  │  ├─ components/csvFile.ts         CSV を送る前のファイルの確かめ（11.11）
│  │  ├─ components/CsvRowErrorTable.tsx CSV の行のエラーの一覧の表（11.11）
│  │  ├─ format/format.ts              日付・空の値の表示の形（画面設計 1.3）、日本時間の今日の日付 todayInJapanIso、日付の確かめ isRealIsoDate・日付の入力欄の上限 DATE_INPUT_MAX（11.2 の下の説明）
│  │  └─ theme/theme.ts                MUI のテーマ（11.4）
│  ├─ dev/ComponentSamplePage.tsx      共通部品の見本の画面。開発とテストのときだけ開ける（11.7）
│  └─ dev/CrashSamplePage.tsx          開くと必ず不具合が起きる見本の画面。開発とテストのときだけ開ける（11.10）
└─ tests/common/                       画面のテスト
```

- **todayInJapanIso**（common/format/format.ts。ZPOP-460）：日本時間の今日の日付を `2026-11-25` の形の文字で返す。引数 `now`（省略すると今）から、日本時間（UTC+9）の日付を求める。入力欄の日付の入力チェック（「今日以前」「今日以降」）に使う。サーバーの今日と違うことがあるので、画面の確かめは目安で、サーバーの答え（400）を優先する。もとは S-06 の `mine/components/borrowDate.ts` にあったが、S-09 も使うので、common/format に移した（2026-12-14 に人が決めた。S-06 の10章 No.11）。
- **isRealIsoDate**・**DATE_INPUT_MAX**（common/format/format.ts。ZPOP-487）：`isRealIsoDate(value)` は、文字が、年が4桁の `YYYY-MM-DD` の形で、実在する日付なら true を返す（`2026-13-40`・`2026-02-30` は false）。画面のアドレス（URL）の日付の条件を確かめるのに使う。`DATE_INPUT_MAX`（`9999-12-31`）は、日付の入力欄の `max` に入れる値（年を4桁に限る）。もとは `equipment/management/components/` の `loanHistoryConditions.ts`（isRealIsoDate。S-10）と `equipmentDetailDisplay.ts`（DATE_INPUT_MAX。S-08・S-10）にあったが、S-12 も使うので、common/format に移した（2027-01-01 に人が決めた。S-12 の10章 No.9）。S-06 の `BorrowDialog.tsx` の `DUE_ON_MAX` と S-09 の `EquipmentForm.tsx` の `DATE_MAX`（どちらも同じ値）は、今回は変えない。

### 11.3 APIの呼び出し（common/api）

**client.ts**：`apiGet`・`apiPost`・`apiPut`・`apiDelete` の4つを各機能の api.ts から使う。ファイルを受け取るときは `apiDownload`（下の「ファイルを受け取る」）を使う。

1. 送り先は `/api/…`（同じアドレス）。クッキーも一緒に送る。
2. POST・PUT・DELETE のときは、クッキー `XSRF-TOKEN` の値を、見出し `X-XSRF-TOKEN` に入れて送る（API設計 2.2）。クッキーがまだなければ、先に `GET /api/health` を呼んでクッキーを受け取ってから送る（開発中は、画面を Vite が配るので、最初はクッキーがないため）。 **合言葉がまだない間は、GET も含めて、どの呼び出しも、この取得が終わるまで待つ**（取得は、同時に1回だけにする。同時に出た別の呼び出しの応答が、クッキーを上書きして、POST の合言葉と食い違い、403 になるのを防ぐため。障害 ZPOP-443。3.3 の最後の項目）。取得の呼び出しが失敗しても（つながらないなど）、ここでは投げず、続く本来の呼び出しが、つながらない（status 0）エラーになる。
3. 返ってきた値（status・message・data・errors）を読む。
   - 成功（200番台）：`data` を返す。
   - 失敗：`ApiError`（status・message・errors を持つ）を投げる。各画面はこれを受けて、message を赤の帯に出す、errors を入力欄の下に出す、などをする。
   - 401：ログイン画面（`/login?redirect=今のアドレス`）に移してから、`ApiError` を投げる（画面設計 1.4）。ログイン画面は S-01（auth/S-01_ログイン.md）。
   - JSON でない答え（サーバーが止まっている、など）：status はそのまま、message は「問題が発生しました。時間をおいて、もう一度お試しください。続く場合は総務に連絡してください。」の `ApiError` を投げる。
   - つながらない（スマートフォンが圏外、など。fetch そのものが失敗した）：status は 0、message は上と同じ文の `ApiError` を投げる。
4. 呼び出しごとの指定（`apiGet(path, options)`・`apiPost(path, body, options)` の options）：`redirectOnUnauthorized: false` にすると、401 のときにログイン画面へ移さず、ApiError を投げるだけにする。使ってよいのは、ログインしているかを確かめるだけの A-03（common/auth の getMe）と、ログアウトの A-02（ログインが切れていても、redirect を付けずにログイン画面へ移すため）だけ。
5. 401 のときにログイン画面へ移す処理は、common/auth の AuthProvider が `setUnauthorizedHandler` で入れる（11.9）。

**ファイルを受け取る（apiDownload）**：API が JSON ではなくファイルそのものを返すとき（API設計 2.6。今は E-01）に使う。S-11 の実装の前の、common の小さな作業で足した（2026-12-31。2人で相談済み）。

`apiDownload(path): Promise<{ blob: Blob; fileName: string }>`

1. GET で呼ぶ。`Accept` はほかの呼び出しと同じ `application/json`（E-01 は、この指定でも CSV を返す。失敗は 2.4 の形の JSON で返る）。クッキーを送ること、合言葉の取得を待つこと（上の2）も、ほかの呼び出しと同じ。
2. 失敗（200番台でない）は、ほかの呼び出しと同じ扱い：JSON を読んで `ApiError`、401 はログイン画面に移す、JSON でなければ上の文の `ApiError`。
3. つながらない（fetch、または本文を受け取る途中で失敗した）：status 0 の `ApiError`。
4. 成功：本文を `Blob`（バイトのまま。BOM も残る）で受け取る。ファイル名は、`Content-Disposition` の `filename*=UTF-8''…` を `decodeURIComponent` で戻したもの。なければ（戻せないときも）`filename="…"`、それもなければ `download`。
5. ファイルの保存（画面に出すこと）は、呼んだ画面がする。

**useApi.ts**：画面を開いたときに読み込む値を持っておく部品。`const { data, loading, error, reload } = useApi(() => apiGet(...), [依存する値])` のように使う。

**開発用のサーバー（vite.config.ts）**：http://localhost:5173 で開く。`/api` で始まる呼び出しは、http://localhost:8080（Spring Boot）に回す。こうすると、ブラウザから見て画面とAPIが同じアドレスになり、ログインのクッキーがそのまま使える。

### 11.4 全画面の枠・ヘッダー・テーマ

- **AppLayout**：上から、ヘッダー、メッセージの帯、各画面の中身（React Router の Outlet）の順に並べる。
- **Header**：システム名「備品管理」を出し、押すとトップ（`/`）に戻る（画面設計 1.1）。ログインしているときは、メニューと、右に氏名を出す。氏名を押すと「パスワード変更」（S-04。/password-change に移る。ZPOP-106）と「ログアウト」を出す（11.9）。
- **メニュー**（画面設計 1.1、画面一覧 4章）：
  - 出す画面は `common/components/menuItems.ts` の `MENU_ITEMS` に書く。1行に、名前（画面一覧 2章の画面の名前）、アドレス、開ける権限項目のコード（誰でも開ける画面は null）を書く。画面を作ったら、ここに1行足す（CLAUDE.md 9章）。並びは、画面一覧 4章の「メニューから開く画面」の順。
  - その人が持っている権限項目の画面だけを出す（`hasPermission`。11.9）。表示を隠すだけで、確かめはサーバーが行う。
  - スマートフォン（600px より狭い）：システム名の左に「≡」ボタンを出し、押すと縦に並んだメニューを開く。画面を選ぶと閉じる。
  - PC：システム名の右に横に並べる。入りきらなければ、次の行に折り返す。
  - 出す画面が1つもなければ、「≡」ボタンも出さない。
- **theme**：
  - スマートフォンとPCの境目は 600px（MUI の `sm`）。これより狭ければスマートフォンの並べ方にする。
  - ボタンは高さ 44px 以上（指で押しやすい大きさ。画面一覧 7章）。
  - 文字は、日本語が読みやすい字体（Hiragino Sans・Noto Sans JP・Meiryo など、PCにあるもの）。

### 11.5 メッセージの帯（MessageProvider）

画面設計 1.2 のとおり。各画面からは `const message = useMessage()` で使う。

| 呼び方 | 出し方 |
|---|---|
| `message.success("借りました（A001）")` | ヘッダーのすぐ下に緑の帯で出し、5秒で消える |
| `message.error("この備品はすでに貸し出されています")` | ヘッダーのすぐ下に赤の帯で出し、×を押すまで残る |
| `message.clear()` | 帯を消す |

- 帯は1つだけ出す。新しいメッセージを出すと、前の帯は消える。
- 入力の誤り（入力欄のすぐ下に赤字）は、帯ではなく MUI の入力欄の `error`・`helperText` で出す。

### 11.6 確認ダイアログ・押せないボタン

- **ConfirmDialog**：タイトル・文・実行ボタンの名前を渡して開く。「キャンセル」を押すか、窓の外を押すと閉じる（画面設計 1.3）。実行ボタンは SubmitButton なので、処理が終わるまで押せない。
- **SubmitButton**：`onClick` に処理（Promise を返すもの）を渡す。押すと、処理が終わるまで押せなくなる（二重押しの防止。画面設計 1.3、CLAUDE.md 5章）。

### 11.7 画面のテスト（Playwright）

- テストは `tests/` に、機能と同じ名前のフォルダに分けて置く（共通部品は `tests/common/`）。
- 2つの大きさで動かす：スマートフォン（Pixel 7 の大きさ）とPC（Desktop Chrome の大きさ）。スマートフォン優先でない画面のテストは、各機能でPCだけにしてよい（テスト方針 5章）。
- `npx playwright test` を動かすと、Vite の開発用サーバーと、Server（test の設定。データベースは equipment_test）を自動で起動する。すでに動いていれば、それを使う。
- 各テストの最後の画面のスクリーンショットを残す。失敗したテストは、操作の記録（トレース）も残す（テスト方針 5章）。結果は `playwright-report/`（レポート）と `test-results/`（スクリーンショット）にできる。Document の evidence には、`テスト結果.md` と、`test-results/` のスクリーンショットだけを、`screenshots/` に写す（`playwright-report/` は写さない。テスト方針 7章・7.1）。
- **共通部品の見本の画面（/_dev/components）**：メッセージの帯やダイアログを使う画面がまだないため、テストで確かめるための見本の画面を置く。開発用のサーバー（`npm run dev`）のときだけ開け、`npm run build` で組み立てた画面には入らない。

| テスト | 確かめること |
|---|---|
| tests/common/shell.spec.ts | ヘッダーに「備品管理」が出て、押すとトップに戻る／スマートフォンでも横にスクロールしない |
| tests/common/error-page.spec.ts | S-19（11.10）：ないアドレス（ログインの前後とも）、開くときの API が 500・つながらない・403・404 のときの文と「最初の画面へ」、401 はログイン画面に移る、画面の不具合（/_dev/crash）。アドレスは変わらず、ヘッダーは残り、詳しい中身は出さない |
| tests/common/api.spec.ts | 画面からAPIを呼べる（/api/health の data を読める）／POST に CSRF の合言葉が付く（クッキーがないところからでも、403 にならない）／ログインが必要なAPIで 401 が返ると、/login?redirect=… に移る／ファイルを受け取れる（apiDownload。日本語のファイル名と BOM、ファイル名がないとき、401・403・JSON でない答え・つながらない） |
| tests/common/components.spec.ts | 完了の帯は緑で出て5秒で消える／操作できなかったときの帯は赤で出て、×を押すまで残る／確認ダイアログは「キャンセル」と窓の外で閉じ、実行すると処理が1回だけ動く／押したボタンは処理が終わるまで押せない／日付は 2026/11/02 と 2026/11/02（月）、空の値は「―」 |

### 11.9 ログイン中の人（common/auth。ZPOP-55・56・57・103）

| ファイル | 役割 |
|---|---|
| common/auth/types.ts | Me（A-03 の data の形） |
| common/auth/authApi.ts | getMe（A-03）、logout（A-02） |
| common/auth/AuthProvider.tsx | 画面を開いたときに A-03 を1回呼び、ログイン中の人を持つ。各画面からは `const { me } = useAuth();` で使う。ログインしたら setMe、ログアウトしたら clear |
| common/auth/RequireLogin.tsx | ログインが要る画面のまとまり（routes.tsx）。ログイン中の人を確かめている間は何も出さない。ログインしていなければ /login?redirect=今のアドレス に移す（画面設計 1.4） |
| common/auth/permissions.ts | `hasPermission(me, 'EQUIPMENT_VIEW')` のように、権限項目を持っているかを調べる（ボタンの出し分けに使う。表示を隠すだけで、確かめはサーバーで行う） |

- ログアウト：ヘッダーの氏名を押して「ログアウト」を押すと、A-02 → ログイン中の人を消す → /login に移る。
- 画面の 401（ログインが切れた）は、今までどおり common/api が /login?redirect=… に移す（11.3）。

### 11.10 エラー画面 S-19（common/components/ErrorPage.tsx。ZPOP-121）

写したもと：画面設計.md v1.3 の22章、画面一覧.md v1.0 の2章・7章、API設計.md v1.2 の2.3・2.4

| 場合 | 表示（画面設計 22章の文のまま） |
|---|---|
| 権限がない（forbidden） | 「このページを見る権限がありません。」 |
| ページが見つからない（notFound） | 「ページが見つかりません。」 |
| システムの不具合（systemError） | 「問題が発生しました。時間をおいて、もう一度お試しください。続く場合は総務に連絡してください。」 |

- どの場合も「最初の画面へ」のボタンを出す。押すと `/`（ログイン後の最初の画面）に移る。スマートフォン優先の画面なので、スマートフォンではボタンを横いっぱいにする。
- **アドレスは変えない**：開こうとした画面のアドレスのまま、中身だけを S-19 にする（2026-11-11 に人が決めた）。ブラウザの再読み込みで、もう一度試せる。ヘッダーは残る。
- **S-19 を出すときと、赤の帯を出すとき**（2026-11-11 に人が決めた。API設計 2.3 の「画面は S-19 を出す」と、2.4 の「どの画面で起きたかで決める」の当てはめ方）：

| 場面 | 出し方 |
|---|---|
| 画面を開いて読み込む API（useApi）が 403・404・500・つながらない | S-19（403 は権限がない、404 は見つからない、ほかはシステムの不具合）。各画面で `if (error) return <ApiErrorPage error={error} />;` |
| ボタンを押した操作の API が失敗した | 各画面が赤の帯（画面設計 1.2）。入力したものを失わないため |
| 権限項目がない人が、その画面を開いた | 各画面が `<ErrorPage kind="forbidden" />` を出し、API を呼ばない |
| どの画面にも当たらないアドレス | routes.tsx の `*` で `<ErrorPage kind="notFound" />`（ログインしていなくても出す） |
| 画面を描く途中で不具合が起きた | routes.tsx の ErrorBoundary（React Router の、不具合を受け止める仕組み）で `RouteErrorPage`（システムの不具合） |
| 401（ログインが切れた） | S-19 ではなく S-01 に移る（common/api。画面設計 1.4）。ApiErrorPage は何も出さない |

- 不具合の詳しい中身（サーバーの message、画面の例外の中身）は画面に出さない（画面設計 22章）。画面の例外の中身は、React Router がブラウザの記録（console）に残す。
- **/_dev/crash**：開くと必ず例外を投げる見本の画面。画面の不具合のときに S-19 が出ることをテストで確かめるために置く（/_dev/components と同じく、開発とテストのときだけ開ける）。

### 11.11 CSV を送る画面の部品（common/components。ZPOP-488）

写したもと：画面設計.md v1.20 の14章・21章、メッセージ一覧.md v2.7（文は一字も変えずに写す）

CSV をアップロードする画面（S-11・S-18）で、同じものを使う。S-20・S-21 でも使う見込み（推測。ファイルの確かめの条件と文は、画面設計の14章と21.1にしか書かれていないので、それぞれの詳細設計の工程で人に確かめる）。もとは S-11 の `pages/ConfirmationUpdatePage.tsx` と `components/ConfirmationResult.tsx` の中にあった。

**csvFile.ts の `checkCsvFile(file: File | null): string | null`**（送る前のファイルの確かめ）

選んだファイルを、上から順に確かめ、最初の1つの文を返す。誤りがなければ null。中身（列名と行）は確かめない（サーバーが確かめる）。

| 順 | 誤り | 返す文 |
|---|---|---|
| 1 | ファイルを選んでいない | 「ファイルを選んでください」 |
| 2 | 拡張子が .csv でない（大文字の .CSV は通る） | 「CSVファイルを選んでください」 |
| 3 | 1MB（1,048,576 バイト。ちょうどは通る）を超える | 「ファイルが大きすぎます（1MBまで）」 |

**CsvRowErrorTable.tsx の `CsvRowErrorTable`**（行のエラーの一覧の表）

| 受け取る値 | 型 | 内容 |
|---|---|---|
| errors | `ErrorItem[]`（common/api） | 行のエラー。返った順に、全部出す |
| withManagementNo | boolean | 管理番号の列を出すか（S-11 は true、S-18 は false） |
| testIdPrefix | string | テストで使う印（data-testid）の頭。表は `<頭>-errors`、行は `<頭>-error-row`（S-11 は `confirmation`、S-18 は `user-import`） |

- 列は、「行番号」、「管理番号」（withManagementNo が true のときだけ。空なら「―」）、「理由」。
- 折り返しと幅の指定は、**見出しのセルだけ**に付ける（「行番号」「管理番号」は `whiteSpace: 'nowrap'`、「理由」は `minWidth: 240`）。本文のセルには付けない。
- `<TableContainer component={Paper} variant="outlined">`（枠線あり）と、小さい表（`size="small"`）。狭い画面では、画面全体は横にスクロールさせず、表だけを横にスクロールする。
- 表の上に出す全体の文（赤字）は、この部品に入れない（使う画面が出す）。
- 行の key は、行番号と順番（同じ行番号が並ぶことがあるため）。

### 11.8 設計書にない判断（画面）

1. **見本の画面（/_dev/components）を置いた**（11.7）。開発とテストのときだけ開ける。
2. **仮のトップ画面を置いた**（11.2）。ログイン（ZPOP-103）でログインの要る画面にした。S-05・S-07 ができたら、ログイン後の最初の画面に置き換える。（見つからないときの仮の画面は、ZPOP-121 で S-19 に置き換えた）
3. **POST の前に合言葉のクッキーがなければ、先に /api/health を呼ぶ**（11.3）。開発中は、画面を Vite が配るため。
4. **メッセージの帯は1つだけ出す**（11.5）。画面設計 1.2 に、帯が重なったときの決まりがないため。
5. **common/format フォルダを足した**（11.2）。日付と空の値の表示の形（画面設計 1.3）を、どの機能でも同じにするため。CLAUDE.md 4.3 にも足す。
6. **Playwright は 1.63.0 にした**（11.1）。最新は 1.64.1 だが、Claude の作業場所に入っているブラウザが 1.63 用で、1.64 のブラウザを取ってこられないため。1つ前の版で、使い方は変わらない。
7. **メニューの形**（11.4）：画面設計 1.1 に、スマートフォンの「≡」の位置とPCで入りきらないときの決まりがないため、「≡」はシステム名の左、PCは折り返す形にした。「≡」は絵の部品（@mui/icons-material）を足さずに、文字の「≡」で出す（ライブラリを足さないため。CLAUDE.md 3章）。メニューの名前は、画面一覧 2章の画面の名前をそのまま使う。
8. **メニューのテスト**：この作業では、メニューに出す画面がまだないため、テストは最初の画面（S-13 種別管理。ZPOP-115）で書く。
9. **S-19 の出し方**（11.10）：アドレスを変えないこと、S-19 と赤の帯の使い分けは、2026-11-11 に人が決めた。画面の不具合を受け止めるため、routes.tsx の画面のまとまりを ErrorBoundary で包んだ（routes.tsx の「1行足すだけ」の決まりの例外。CLAUDE.md 9章）。テスト用に /_dev/crash を足した。

## 変更履歴

| 版 | 日付 | 内容 |
|---|---|---|
| v1.0 | 2026-11-03 | 初版（ZPOP-21 で作ったもの） |
| v1.1 | 2026-11-03 | リポジトリを3つに分けた形に合わせて、場所の書き方を直した。Gradle のプロジェクト名を変えた（10章の11） |
| v1.2 | 2026-11-03 | ZPOP-22：組み立てた画面を配る仕組み（3.9）と、画面（Client）の共通部品（11章）を足した |
| v1.3 | 2026-11-04 | パッケージ構成の変更：common.constant（Enum の置き場所）を足し、mapper・dto・Enum の置き場所（2.3）を書いた |
| v1.4 | 2026-11-08 | 詳細設計の形の変更（README v2.0）に合わせて、health の詳細設計の場所を health/A-08_動いているかを答える.md に直した。common.md そのものの形は変えていない |
| v1.5 | 2026-11-08 | ディレクトリ構成の変更（service を interface と Impl に分け、業務チェックを validator に置く）に合わせて、5章の業務チェックの書き場所を validator に直した |
| v1.6 | 2026-11-08 | ZPOP-122：テーブルと最初のデータを作ったので、1章・2.1・4章に、テーブル.md への案内と InitialAdminEmailCallback を足した |
| v1.7 | 2026-11-08 | ZPOP-55・56・57・103（ログインの最小限）：ログインの部品（3.10）、開発用のユーザ（4章）、UnauthorizedException（6章）、PermissionCode・HomePage、画面の common/auth（11.9）とヘッダーの氏名・ログアウト（11.4）を足した |
| v1.8 | 2026-11-09 | 開発のPCの MySQL を Docker で動かす形にしたので、4章に compose.yaml の行を足した（接続先の設定は変えない） |
| v1.9 | 2026-11-10 | mapper の部品の名前をパッケージ込みにする MyBatisConfig を足した（2.3）。controller から LoginSession を呼ぶ例外を CLAUDE.md 5章に書いたことを 3.10 に足した |
| v1.10 | 2026-11-10 | controller と service を API 1本に1つずつにした決まりに合わせて、auth のクラスの名前を直した（3.10・9章） |
| v1.11 | 2026-11-10 | 6章に FieldErrorException（業務チェックの結果を入力欄のエラーとして返す 400）を足した（ZPOP-84 K-02 で使う。2026-11-10 に人が決めた） |
| v1.12 | 2026-11-11 | 共通ヘッダーのメニュー（11.4）と menuItems.ts（11.2）、設計書にない判断の7・8（11.8）を足した。S-13（ZPOP-115）の前に、共通の小さな作業として作った（2026-11-11 に人が決めた） |
| v1.13 | 2026-11-11 | ZPOP-121：エラー画面 S-19（11.10）を足し、見つからないときの仮の画面を置き換えた（11.2・11.7・11.8 の2・9） |
| v1.14 | 2026-11-11 | common.calendar の「今月確認済み」の判定（MonthlyConfirmationRule。3.11）を足した。C-01（ZPOP-68）の前に、共通の小さな作業として作った（2026-11-11 に人が決めた）。祝日・催促日は ZPOP-126 で足す |
| v1.15 | 2026-11-14 | 開発のPCの MySQL を、Docker で動かす形から、PC に直接入れる形に戻したので、4章の「開発のPCの MySQL」の行を直した（接続先の設定は変えない） |
| v1.16 | 2026-11-15 | パッケージ構成の変更で、お手本の種別（api.equipment.category）を作り直したときに、common.validation（ServiceInDtoChecker・ServiceCheckOrder・ServiceErrorType と種別のチェック用アノテーション）と common.text（TextInputs）を足した。5章を、RestInDto・ServiceInDto の2段のチェックと、返し方の決まりに書き直した |
| v1.17 | 2026-11-15 | A-01〜A-03・A-08・C-01・C-03・C-06 を新しい形に作り直したので、2.3（置き場所）を dao と API のパッケージの形に書き直した。3.10 に LoginUserRefresherImpl・LoginUserInfoAssembler（auth から移した）を足し、3.12 に common.equipment を足した |
| v1.18 | 2026-11-15 | テストの表の種類を「結合（API）」から「単体（API）」に、「結合（アプリを起動）」から「単体（アプリを起動）」にした（テスト方針 v1.5。2026-11-15 に人が決めた。機能をまたいだ結合はシナリオテストで確かめるため）。テストの中身は変えていない。証跡のフォルダ名は作ったときのまま |
| v1.19 | 2026-11-15 | ZPOP-123：Slack送信の部品（common.slack。3.13）を足した。送った結果を値で返す（SlackSender）、本物（SlackApiSender。Slack Java SDK）、偽物（FakeSlackSender）、送った内容を読み出すAPI（GET・DELETE /api/test-support/slack-messages）。SecurityConfig に test-support のアドレスを足した（3.2）。基本設計書 v1.5 のスコープ（users:read を足した）に合わせた。10章に 14〜20 を足した |
| v1.20 | 2026-11-15 | ZPOP-124：パスワード設定用のリンクを作る部品（common.passwordlink。3.14）と、Enum の PasswordLinkPurpose を足した（1章・2.1・9章・10章の21〜23）。A-01 のアカウントロック（auth/A-01_ログイン.md 4.1）から使う |
| v1.21 | 2026-11-15 | ZPOP-58：3.14 の申し送り「5分に1回の判定」を、A-04 で作成済みに直した（判定は用途 RESET のリンクだけを数える）。 |
| v1.22 | 2026-11-15 | ZPOP-59：3.14 に、合言葉を確かめる部品（PasswordLinkVerifier・VerifiedPasswordLink）を足した。A-05・A-06 が使う。 |
| v1.23 | 2026-11-15 | ZPOP-60：3.15「パスワードの決まりの部品」を足した（NewPasswordFormat・PasswordConfirmed・PasswordBlocklist・よく使われるパスワードの一覧・PasswordChangedNotifier）。3.10 の申し送り（session_valid_after と loggedInAt を秒にそろえて比べる）を、決めた形に直した。 |
| v1.24 | 2026-11-15 | ZPOP-61：3.16「パスワードの失敗を数える・ロックする部品」を足した。AuthLoginFailureRecorder・AuthLoginLockNotifier を common.security に移し、LoginFailureRecorder・AccountLockNotifier に名前を変えた。 |
| v1.25 | 2026-11-15 | ZPOP-104：3.14 に、テスト用のリンクを作る・消す API（PasswordLinkTestSupportController ほか）を足した（画面のテストが使う）。 |
| v1.26 | 2026-11-16 | ZPOP-106：11.4 の Header に、氏名を押したときの「パスワード変更」（S-04）を足した。 |
| v1.27 | 2026-11-16 | ZPOP-125：3.17「ログインしたままにする」を足した（RememberMeTokenRepository・RememberMeUserDetailsService・LoginRememberMe・RememberMeLoginFilter、LoginSession の変更）。3.10 の申し送りを、作成済みに直した。 |
| v1.28 | 2026-11-16 | ZPOP-125：3.17 に、合言葉を替えた直後（10秒以内）の古いクッキーを、盗まれたと見ない猶予を足した（判断 No.7）。 |
| v1.29 | 2026-11-16 | ZPOP-126：3.18「祝日と催促日の計算」を足した（HolidayCalendar・ReminderCalendar。Flyway の V3 で祝日を入れる）。3.11 の申し送りを、作成済みに直した。 |
| v1.30 | 2026-11-16 | ZPOP-63：3.19「自分が借りている備品の一覧を作る部品」（common.equipment の MyLoanList・MyLoanItem・MyLoanListAssembler）を足し、3.18 に ReminderCalendar#isReminderPassed を足した |
| v1.31 | 2026-11-23 | ZPOP-65：3.20「貸出履歴のチェックと 403 の返し方」を足した（ForbiddenException・ServiceErrorType.Forbidden・貸出履歴のチェック用アノテーション・LoanCustomMapper）。ServiceErrorType の表と、守れないものが2つ以上あるときの順に、Forbidden を足した |
| v1.32 | 2026-11-23 | ZPOP-65：3.20 に、2段目のチェックは貸出履歴を FOR UPDATE で読み直す、を足した（B-03 の独立レビューの指摘） |
| v1.33 | 2026-11-23 | ZPOP-66：3.19・3.20 の「写したもと」の画面設計の版を v1.7 に直した（内容は変えていない） |
| v1.34 | 2026-11-25 | ZPOP-107：3.19・3.20 の「写したもと」の画面設計の版を v1.8 に直した（内容は変えていない） |
| v1.35 | 2026-11-28 | 障害 ZPOP-443：3.3 と 11.3 の2に、合言葉がまだないとき、画面は、最初の1回の取得（GET /api/health）が終わるまで、どの呼び出しも（GET も）待つことを足した（同時に出た別の呼び出しの応答が、クッキーの合言葉を上書きして、POST が 403 になる不具合を直すため） |
| v1.36 | 2026-12-06 | ZPOP-72・ZPOP-197：3.21（親の ServiceInDto・警告・メッセージのコード）を足した。2.1 に、BaseServiceInDto・EquipmentNotLent・ErrorMessages・WarningException・WarningData・errormessage.properties を足した。3.6・5章・6章に、警告の返し方と Validator のメソッドの分け方を足した。ZPOP-447・ZPOP-448（ユーザID）：3.10 の LoginUserInfo に userCode、4章の開発用ユーザにユーザID、7.1 に app.initial-admin-id を足した。10章に No.24〜28 を足した。用語：コード側の「ユーザID」（users.id）を「内部ID」に書き直した（loginUserId・ログインの内部IDなど。意味は変えていない。1章に説明を足した）。入力欄ごとのエラー（errors の message）にも、コードを文に直す処理を使うと書いた（3.6・3.21）。ログに操作した人（userId）を付けることをやめた（3.4・2.1・2.2・3.1・8章・9章。2026-12-06 に人が決めた）。UserIdLogFilter・LogTestController・UserIdLogFilterTest は作らない（すでにあるものは別の作業で消す） |
| v1.37 | 2026-12-07 | ZPOP-198：3.22（DB の読み書きは Criteria クラス（dao.criteria）に書く）を足した。2.3 に dao.criteria の行、10章に No.29・30 を足した。人が決めた（C-05 の実装 #58 のあと）。C-05 の設計は同じ日に直した。独立レビューの指摘を直した：3.21 の EquipmentNotLent・5章の2段目の書き方、3.22 の「返す形」「deleted_at の条件」「markDeleted の version」「Server の決まりに足すこと」、10章 No.29 の言い方と No.31（AI の案）を足した |
| v1.38 | 2026-12-07 | ZPOP-452（ZPOP-451）：3.22 の「すでにある API・部品」を、実際の数（44クラス）に直し、criteria.md（Criteria クラスのメソッドの一覧と、44クラスの対応表）へのリンクを足した。10章に No.32〜34 を足した。詳細設計だけの変更で、common の部品は変えていない |
| v1.39 | 2026-12-12 | ZPOP-193：3.23（デッドロックは許さない：行を押さえる順番の決まり）を足した。3.20 の「行を押さえる順」に、B-02 の例外を書き足した。10章に No.35 を足した。3.6 に、デッドロックのときの返し方（503）を足した。C-04 の詳細設計と同じ MR で出す |
| v1.40 | 2026-12-13 | ZPOP-456：4章に、開発用の備品（R__dev_equipment.sql。開発（dev）だけ。26件）を足した。テスト・本番には入れない。API・画面の動きは変えていない |
| v1.41 | 2026-12-13 | ZPOP-456：開発用の備品の設計を、独立レビューの指摘で直した（管理番号を、画面設計のとおり、種別の頭文字に合わせた A001 などの形にした。R__ が動くのは「起動のたび」ではなく「初めてと中身が変わったとき」に直した。消された種別には備品を入れない。照合順序（COLLATE）・DevDataProfileTest の直し方・SQL の列を書いた。表の「試すこと」を直した）。設定の表に行、Jira 欄に ZPOP-456 を足した |
| v1.42 | 2026-12-14 | ZPOP-459：11.7（画面のテスト）で、証跡の書き方を、テスト方針 v1.8 の7章に合わせた（`playwright-report/` は evidence に写さない。`テスト結果.md` とスクリーンショットだけを写す） |
| v1.43 | 2026-12-14 | ZPOP-460：11.2 に、common/format の todayInJapanIso（日本時間の今日の日付。`2026-11-25` の形）を足した。S-06 の `mine/components/borrowDate.ts` から移す（S-09 も使うため）。API・画面の動きは変えない |
| v1.44 | 2026-12-19 | G-02・G-03 の実装の前の、common の小さな作業：5章に、ユーザのチェック用アノテーション（UserExists・UserCodeNotDuplicated・UserEmailNotDuplicated）と UserChecks を足した（Server の common.validation に足した分と同じ。G-02 の12章 No.2・G-03 の12章 No.17）。ほかの章の中身は変えていない |
| v1.45 | 2026-12-20 | ZPOP-467（障害：G-03 の LockTest でデッドロック）：3.14 の「リンクを作る流れ」の3を2段階に直し（普通の読みで調べ、あるときだけ主キー指定で書き換える）、呼ぶ側の決まりを足した。3.23 に決まり12を足し、「合っていない所」の表に PasswordLinkIssuer を足した。10章に No.36 を足した。11章の PasswordLinkIssuerApiTest の観点に、0件・複数・読んだあとに変わったリンクを足した。独立レビューの指摘を直した（確かめた範囲と推測を分けた。persistent_logins を「未点検」として表に残した）。API・画面の動きは変えていない |
| v1.46 | 2026-12-20 | ZPOP-470（障害 ZPOP-467 の単体テスト）：3.14 の3の「実機で確かめたこと」に、前のリンクがあるときの同時実行を確かめた結果を書いた。11章の PasswordLinkIssuerApiTest の観点を、実際のテストの置き場所に直し、PasswordLinkIssuerLockTest の行を足した。API・画面の動きは変えていない |
| v1.47 | 2026-12-25 | H-03 の実装の前の、common の小さな作業：5章に、権限のチェック用アノテーション（RoleExists・RoleNameNotDuplicated）と RoleChecks を足した（RoleExists は H-02 で足してあったが、一覧になかった）。ほかの章の中身は変えていない |
| v1.48 | 2026-12-25 | H-04 の実装の前の、common の小さな作業：5章に、権限のチェック用アノテーション（RoleVersionMatches・PermissionManagerRemains）を足した |
| v1.49 | 2026-12-25 | H-05 の実装の前の、common の小さな作業：5章に、権限のチェック用アノテーション（RoleNotDefault・RoleNotInUse）を足した |
| v1.50 | 2026-12-25 | G-06 の実装の前の、common の小さな作業（ZPOP-92）：リンクの用途に RESEND（総務が送る。有効期限は reset-validity）を足した（2章・3.13・3.14・3.23・7章・9章） |
| v1.51 | 2026-12-28 | E-01 の実装の前の、common の小さな作業（ZPOP-79）：CSV を作る部品 common.csv.CsvWriter を足した（1章・2.1・3.24・9章） |
| v1.52 | 2026-12-31 | E-02 の実装の前の、common の小さな作業（ZPOP-80）：アップロードした CSV を読む部品 CsvReader・CsvFormatException と、ファイルのチェック @CsvFile を足した。アップロードの上限の設定と、超えたときの返し方、E00045〜E00054 の文も足した（1章・2章・3.6・3.23・3.24・3.25・9章） |
| v1.53 | 2026-12-31 | S-11 の詳細設計（ZPOP-361）：11.3 に、ファイルを受け取る `apiDownload` を足した（部品は、S-11 の実装の前に作る） |
| v1.54 | 2026-12-31 | S-11 の実装の前の、common の小さな作業：11.3 の `apiDownload` を作った。見本の画面（/_dev/components）にボタン、11.7 の api.spec.ts にテストを足した |
| v1.55 | 2027-01-01 | I-01 の実装の前の、common の小さな作業（ZPOP-100）：一括登録の行のエラーの全体の文 `CSV_ENTRY_ERROR` と、文を渡せる CsvErrorException を足した（6章）。errormessage.properties に E00100〜E00103 を足した |
| v1.56 | 2027-01-01 | Slack催促の実装の前の、common の小さな作業（ZPOP-127）：3.23 の「行を押さえる順番」の表の equipment の「該当する処理」に、催促の定期実行を足した（備品の行を内部IDの順にまとめて押さえるため。2人で相談した） |
| v1.57 | 2027-01-01 | ZPOP-487：11.2 に、common/format の isRealIsoDate と DATE_INPUT_MAX を足した。equipment/management のフォルダから移す（S-12 も使うため）。画面・API の動きは変えない |
| v1.58 | 2027-01-01 | ZPOP-488：11.11 を足し、11.2 のファイルの一覧に csvFile.ts と CsvRowErrorTable.tsx を足した。S-11 の中にあったものを移す（S-18 も使うため）。画面・API の動きは変えない。2人で相談した |
| v1.59 | 2027-01-02 | I-02 の実装の前の、common の小さな作業（ZPOP-101）：CSV の日付を読む部品 CsvDates を足した（1章・2.1・3.26・9章。E-02 から移した）。3.23 の表に、K-02 と I-02 を足した。2人で相談した |
| v1.60 | 2027-01-02 | I-03 の実装の前の、common の小さな作業（ZPOP-102）：3.23 の表の備品の行と「守ること」8、CsvDates を使う API に、I-03 を足した。エラーの文は Server の errormessage.properties に足す。2人で相談した |
| v1.61 | 2027-01-02 | G-05 の実装の前の、common の小さな作業（ZPOP-274）：5章に、UserDeletable と PermissionManagerCounter を足した。PermissionManagerRemains も、数えるのにこの部品を使う。エラーの文（E00062〜E00064）は Server の errormessage.properties に足す。2人で相談した |
| v1.62 | 2027-01-03 | G-04 の実装の前の、common の小さな作業（ZPOP-270）：5章に、UserVersionMatches・UserEmailChangeAllowed・UserEmailNotDuplicatedExceptSelf・UserRoleChangeKeepsPermissionManager を足した。3.23 の表に、G-04 を足した。エラーの文（E00069）は Server の errormessage.properties に足す。PasswordLinkVerifier のログの理由に、メールアドレスが変わった場合を足した。2人で相談した |
