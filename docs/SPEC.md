# SC-DOS Spec

## 概要

Apple DOS 3.3 の操作体系（プロンプト・コマンド感）を参考にした、RP2A03 ネイティブの独自 DOS。  
Apple DOS のソースコードは使用しない。

## ハードウェア

| 項目 | 値 |
|------|-----|
| Assembler | ca65 / ld65 |
| Mapper | NES 2.0 Mapper 0 |
| PRG-ROM | 32 KB |
| PRG-RAM | 8 KB（`$6000–$7FFF`） |
| CHR | CHR-RAM 8 KB（起動時に Groria を転送） |
| Keyboard | Family BASIC Keyboard（HVC-007） |
| System font | Groria.fnt（tile == ASCII for `$20–$7E`） |

## アーキテクチャ

```
┌─────────────┐     ┌──────────────────┐     ┌─────────────────┐
│   Shell     │────▶│   DOS Kernel     │────▶│ Disk backend    │
│  ] prompt   │     │  dos_exec_line   │     │ ROM Disk / SD   │
│  line edit  │     │  HOME HELP VER…  │     │ (swappable)     │
└─────────────┘     └──────────────────┘     └─────────────────┘
                              ▲
                              │ 将来: SC-BASIC から直接呼び出し
```

- **Shell** — バナー、`]` プロンプト、行編集。対話専用。
- **Kernel** — `dos_init` / `dos_exec_line`。コマンド実装。SC-BASIC から呼ぶ想定。
- **Disk** — バックエンド交換可能。V0.1 は stub（`romdisk` 既定。`sddisk` は ESP32 SD 用プレースホルダ）。

## 起動表示

```
SC-DOS V0.1
©SPAGHETTI COMPUTER
]
```

## V0.1 コマンド

| コマンド | 動作 |
|----------|------|
| `HOME` | 画面クリア、カーソルを左上へ |
| `HELP` | 実装済みコマンド一覧 |
| `VER` | `SC-DOS V0.1` を表示 |

未実装コマンドは `SYNTAX ERROR`。

## ストレージ（V0.2 以降）

- ROM Disk と ESP32 経由 SD Disk をリンク時に交換できる設計
- V0.1 では `disk_init` / `disk_status` のみ（常に not ready）

## 著作権

- 製品クレジット: `©SPAGHETTI COMPUTER`（Groria タイル `$A9`）
- AI 共著表記は付けない
- ライセンスは別途決定（本リポジトリでは独断で定めない）

## V0.2 read-only ROM disk

`disk_entry`: X index; A=0 success, nonzero end/error. Returns disk_name, disk_type, disk_data, disk_size, disk_load. `disk_find`: A/X filename pointer. All pointers and lengths are little endian. `CATALOG`, `TYPE filename`, `BLOAD filename`, `BRUN filename`. Names are exact uppercase, no spaces, up to 32 bytes. Binaries must fit in $6000–$7FFF and return with RTS. ROM format is internal, not Apple disk-compatible. No writes or SD access. Build and emulator testing pending.
