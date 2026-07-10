# image themes（画像テーマ）

このフォルダに「1ペット＝1フォルダ」で画像を置くと、Dockのペットを差し替えられます。

## フォルダ構成

```
pets/
└── <テーマ名>/          例: cat
    ├── idle.png         必須ではないが揃えるのが推奨
    ├── thinking.png
    ├── working.png
    ├── done.png
    ├── waiting.png
    └── sleep.png        ← アプリ（終了時）アイコンにも使われる
```

- **正方形・透過PNG**。推奨 512〜1024px。
- ファイル名は状態名そのまま（`idle` / `thinking` / `working` / `done` / `waiting` / `sleep`）。
- **足りない状態は組み込みの手描きクマにフォールバック**するので、一部だけでも動きます。

## 反映のさせ方（2通り）

### A. 再ビルドせず即反映（試作向き）
```bash
mkdir -p ~/.claude/pet/pets/cat
cp path/to/*.png ~/.claude/pet/pets/cat/
./set-theme.sh cat        # または: echo cat > ~/.claude/pet/theme
```
アプリは約0.35秒ごとに読み直すので、画像を上書き保存すると**そのまま反映**されます。

### B. リポジトリに同梱（配布向き）
このリポジトリの `pets/<テーマ名>/` に置いて `./build.sh`。`.app` にバンドルされます。

## テーマの選び方
優先順位: 環境変数 `CLAUDE_PET_THEME` → `~/.claude/pet/theme` の中身 → `builtin`（組み込みの手描き）。

画像の作り方は [../docs/THEMES.md](../docs/THEMES.md) と [../docs/PROMPTS.md](../docs/PROMPTS.md) を参照。
