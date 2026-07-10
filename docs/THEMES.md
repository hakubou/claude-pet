# テーマの作り方（例：猫にする）🐈

ペットの見た目は「画像テーマ」を差し替えるだけで大きく変えられます。
組み込みの手描きクマ（`builtin`）を、AI生成した猫などの画像に置き換えられます。

> 仕組み：状態ごとの PNG を Dock アイコンとして表示します。**動き（跳ねる・呼吸・Dockバウンス・クリック反応）はコード側が付与**するので、用意するのは静止画1枚／状態でOKです。足りない状態は自動で手描きにフォールバックします。

---

## 手順

### 1. 画像を生成する
[PROMPTS.md](PROMPTS.md) の「共通キャラ設定ブロック」を猫用に書き換え（体型 cat、三角の耳、しっぽ等）、
6状態（`idle` / `thinking` / `working` / `done` / `waiting` / `sleep`）を作ります。

- **正方形・透過背景・中央配置**、推奨 512〜1024px。
- 1枚を参照（Midjourney `--cref`、SD img2img）にして残りを派生させ、キャラを固定。

### 2. 位置を揃える（重要）
AI画像は毎回サイズ・立ち位置がズレます。そのまま並べると切替時にガクつきます。
**全画像を同じキャンバス・同じ足元ライン**に正規化してください（ImageMagick 例）:

```bash
magick in.png -trim +repage -background none -gravity south -extent 1024x1024 out.png
```

### 3. 配置する
状態名のファイル名で置きます。反映方法は2通り。

**A. 再ビルド不要（試作向き）**
```bash
mkdir -p ~/.claude/pet/pets/cat
cp *.png ~/.claude/pet/pets/cat/     # idle.png, thinking.png, ... sleep.png
./set-theme.sh cat
```
アプリは約0.35秒ごとに読み直すので、上書き保存すれば即反映されます。微調整に便利。

**B. リポジトリ同梱（配布向き）**
```
pets/cat/idle.png ... sleep.png
```
に置いて `./build.sh`。`.app` にバンドルされ、`sleep.png` はアプリ（終了時）アイコンにもなります。

### 4. 確認する
```bash
./set-theme.sh cat
for s in idle thinking working done waiting sleep; do ./hooks/pet-state.sh "$s" < /dev/null; sleep 1; done
```
Dock を見て「跳ねてもズレない・小さくても判別できる」かをチェック → ズレたら手順2を微調整。

### 5. 戻す
```bash
./set-theme.sh builtin
```

---

## 補足

- **付帯演出**（`!`吹き出し・`Zzz`・キラキラ）は画像に描き込む前提です。組み込みの手描きのようにコードで重ねたい場合は `Sources/main.swift` の画像描画分岐に追記できます。
- **まばたき・しっぽ振りなどのフレームアニメ**を入れたい場合は、状態ごとに複数フレームを持たせる拡張が必要です（現状は状態ごと1枚）。要望があれば対応します。
- テーマの優先順位：`$CLAUDE_PET_THEME` → `~/.claude/pet/theme` → `builtin`。
