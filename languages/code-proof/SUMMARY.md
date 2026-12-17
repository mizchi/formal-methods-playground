# code-proof 試行 総括（2026-12-17）

Meta「Code Proof For Everybody」（12/14）の公開3リポジトリ（code-proof `cfc4616` / LHL / ProofCert）を、Keal プローブと同じ seat-limit 題材で全レーン試した。成果物は formal-methods-playground `languages/code-proof/`、PR #6（Phase 0–2 push 済み、Phase 3 はローカル4コミット未 push）。

## 結果一覧

| Phase | レーン | 題材 | 結果 | negative control |
|---|---|---|---|---|
| 0 | breeze 逐次 wp | Rust seat-limit | 4性質を証明、difftest 56/56、9/25 compiles | `<=` 変種: 反証＋native replay |
| 1 | breeze 並行 sc | write-skew | racy 反証（Reach 19段）＋replay 3/3、mutex 版 rely-guarantee 証明、stress 50k clean | （競合版自体が反例） |
| 2 | cert | C seat_limit.c | Csem で Post＋no UB、non-vacuity 3点、CERT GATE OK 94.6s | `<=` 変種: native replay で bug confirmed |
| 3B | flight | TS seat-limit | 8/8 obligations、audit/comparator OK、difftest agree | `<=` 変種: Lean 反証＋native 再現 |
| 3A | flight | monet quantiles カーネル | p50≤p90・要素性・添字範囲を証明 12/12、等価性 difftest 270/270 | off-by-one: Lean 反証＋native 再現 |

全フェーズで「証明が通る」と「壊すと落ちて native 再現する」の両側を確認した。主張範囲は各 REPORT に明記され、どれも spec 自体の正しさには届かない。

## レーンの使い分け（実測ベース）

- **breeze**: 開始コストほぼゼロ、分単位。手書きエンコーディング＋近似台帳（LEDGER）＋freeze hash＋native replay の証拠パッケージが強い。バグ探しの第一手。定理はエンコーディングについてのもので、対応関係は台帳と difftest が根拠
- **cert**: C 限定・Linux x86_64。CompCert Csem に対する最も強い主張（UB不在＋事後条件＋non-vacuity）。配管は数分、証明反復は数秒。ただし同梱 proofcert は trimmed 版で `libcMay_hides` 等が欠け、any-client 形に届かない。絶対パス残りも含め upstream issue 候補
- **flight**: 機械翻訳＋テスト済み意味論。TS slice は狭く（文字列・オブジェクト・closure・sort・乗除算・要素代入なし）、実モジュールはカーネル抽出が前提になる。コストの正体は翻訳でなく依存の重さ（初回 .lake 7.4GB、キャッシュ再利用で消滅）と JS/TS 用 symexec 補題の欠如（自作 lemma 約330行）。意味論拡張コストは未測定
- **Keal との比較**: 機械抽出（Charon/Aeneas）はモデル drift を工学的に消す分「出荷コードについて成り立つ」主張が強いが、ツールチェーンは重い。breeze は軽い代わりに対応関係が人の台帳に残る

## 学べた規律（idealis / monet に移植価値あり）

1. 証明前に encoding＋spec を freeze hash で固定し、仕様を弱めて通すことを禁止する
2. non-vacuity の3点セット（safety companion・到達 witness・domain coverage）で空虚な主張を名乗れなくする
3. 反例は native replay して初めて bug confirmed。証明失敗はバグの証拠にしない
4. outcome ラベルに主張範囲を埋め込む（"no bug found in the encoding, under assumptions" 等）。「verified」と単独で言わせない
5. 台帳の exact/over/under/divergent 分類で、近似の向き（見逃す側か誤報側か）を明示する

## 残課題・次手候補

- Phase 3 の4コミットを push して PR #6 を更新するか、マージ判断
- upstream issue: proofcert 同梱欠け（`libcMay_hides`、`check_native_decide.py`、docs/examples）、絶対パス、JS/TS Sym lemma 欠如、flight 依存の重さ
- 実務適用なら: breeze を monet/zeijack の数値・判定ロジックのバグ探しに、cert は C 資産がある場合のみ、flight は意味論拡張コストを測る別実験が要る
- 未測定: トークン量、意味論拡張（sort/乗算/要素代入）、test262 等の適合スイート、ThreadSanitizer 環境での並行 replay
