# SC-DOS Roadmap

## V0.1（現行）

- [x] CPU / PPU 初期化
- [x] Groria フォント → CHR-RAM 転送
- [x] テキストコンソール + ソフトスクロール
- [x] Family BASIC Keyboard ドライバ
- [x] 行編集
- [x] コマンドパーサ
- [x] `HOME` / `HELP` / `VER`
- [x] Shell / Kernel 分離
- [x] Disk 抽象化 stub（ROM / SD 交換可能な骨格）
- [x] Makefile + GitHub Actions

## V0.2（予定）

- ROM Disk: カタログ / ロード
- ファイルコマンド骨格（`CATALOG`, `LOAD`, `SAVE` など UX のみ定義）
- ESP32 SD Disk バックエンドの実接続

## V0.3 以降（予定）

- SC-BASIC から `dos_exec_line` 呼び出し
- カセット / 追加ボリューム
- より豊かなシェル（履歴・編集）

## Phase 1–2 implementation branch

Read-only ROM disk and directory lookup, CATALOG, TYPE, BLOAD, BRUN. RAM disk and SD transport remain pending. Build and Mesen verification pending.
