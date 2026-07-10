# image themes（画像テーマ）

このフォルダに「1ペット＝1フォルダ」で画像を置くと、Dockのペットを差し替えられます。

## フォルダ構成

```
pets/
└── <テーマ名>/              例: cat
    ├── idle.gif  or idle.png     静止PNG か アニメGIF のどちらでも
    ├── thinking.gif/.png
    ├── working.gif/.png
    ├── done.gif/.png
    ├── waiting.gif/.png
    └── sleep.gif/.png            ← アプリ（終了時）アイコンにも使われる
```

- **静止PNG**：正方形・透過、推奨 512〜1024px。
- **アニメGIF**：4〜8フレーム/約5fps、透過、縦長でもOK（例 192×208）。→ [../docs/PROMPTS.md](../docs/PROMPTS.md) の「アニメーションペット」章。
- 優先順位は `<state>.gif` → `<state>.png` → 組み込みの手描き（フォールバック）。**一部だけ**でも動きます。
- 連番PNG → GIF 変換はリポジトリの `make-gif.sh`（外部ツール不要）。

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
