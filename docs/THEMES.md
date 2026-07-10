# テーマの作り方（静止画 / アニメGIF）🐈🐧

ペットの見た目は「テーマ」を差し替えるだけで大きく変えられます。
状態ごとに **静止PNG** か **アニメーションGIF**（Codex "guga" 風の動くペット）を置けます。

- **静止PNG** … 1枚/状態。動き（跳ねる・呼吸・Dockバウンス）はコードが付与。
- **アニメGIF** … 4〜8フレーム/約5fpsの短いループをそのまま再生（動きは画像側が持つ）。

> 仕組み：`<state>.gif` があればGIFを優先再生、無ければ `<state>.png`、それも無ければ組み込みの手描きにフォールバック。だから**一部だけ**でも動きます。
>
> 動くペットの作り方・生成プロンプトは [PROMPTS.md](PROMPTS.md) の「アニメーションペット」章を参照。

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

## アニメGIFの作り方（動くペット）

1. [PROMPTS.md](PROMPTS.md) の「アニメーションペット」章で、状態ごとに**連番フレーム**を生成（透過・同じ足元ライン）。
2. リポジトリの `make-gif.sh` で連番PNG → GIF（**外部ツール不要**、ImageIO使用）:
   ```bash
   ./make-gif.sh working.gif 5 w1.png w2.png w3.png w4.png w5.png w6.png
   ```
3. `~/.claude/pet/pets/<名前>/<状態>.gif` に置いて `./set-theme.sh <名前>`。

- フレーム数・fps は自由（guga は 4〜8フレーム/約5fps）。
- 縦長（例 192×208）でOK。アスペクト比を保って接地表示されます。

---

## 補足

- **付帯演出**（`!`吹き出し・`Zzz`・キラキラ）は画像に描き込む前提です。組み込みの手描きのようにコードで重ねたい場合は `Sources/main.swift` の画像描画分岐に追記できます。
- **まばたき・しっぽ振りなどのフレームアニメ**を入れたい場合は、状態ごとに複数フレームを持たせる拡張が必要です（現状は状態ごと1枚）。要望があれば対応します。
- テーマの優先順位：`$CLAUDE_PET_THEME` → `~/.claude/pet/theme` → `builtin`。
