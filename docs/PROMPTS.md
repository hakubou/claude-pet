# オリジナルペット画像 生成プロンプト集 🐾

画像生成AI（Midjourney / DALL·E・ChatGPT画像 / Stable Diffusion など）で、
Dock ペット用のオリジナルキャラを作るためのプロンプト集です。

Dock アイコンやアプリアイコンとして使うため、**正方形・中央配置・透過背景・小さくても判別できる**ことを重視しています。

---

## 一貫性を出す3つのコツ

1. **基本設定ブロックを固定する** — 下の「共通キャラ設定」を毎回そのまま貼り、**表情の一文だけ**差し替える。
2. **参照画像 / seed を固定** — 気に入った1枚を reference（Midjourney は `--cref`、SDは img2img / IP-Adapter）にして残り5枚を派生させる。
3. **キャラクターシートで一括生成** — まず「6つの表情を並べた character sheet」を1枚作り、切り出す方法もおすすめ。

---

## 現行アプリと色を揃える場合のパレット

| 用途 | 色 | HEX |
|------|----|-----|
| 体（メイン） | クレイオレンジ | `#D97D57` |
| 体の輪郭・影 | ダークテラコッタ | `#B55C3B` |
| 顔・お腹 | クリーム | `#FCF5E8` |
| 目・口 | ダークブラウン（黒に近い） | `#2E2621` |
| ほっぺ | サーモンピンク | `#F29980` |

> 独自配色にしたい場合はこの表を無視してOK。プロンプト内の色名を置き換えてください。

---

## 1. 共通キャラ設定（毎回貼る基本ブロック）

**English（推奨）**

```
A cute round mascot creature, chubby ball-shaped body with two small rounded
ears, wearing a soft terracotta-orange fuzzy suit with a big cream-colored face
patch, tiny stubby limbs, simple minimal kawaii design, thick clean outlines,
flat pastel shading, warm friendly vibe. Centered, front view, isolated on a
transparent background, generous margin around the character. Sticker / app-icon
style, crisp and readable at small sizes.
Color palette: body #D97D57, outline #B55C3B, face #FCF5E8, eyes #2E2621.
```

**日本語**

```
丸くて可愛いマスコットキャラ。ボール型のぽっちゃりした体に小さくて丸い耳が2つ。
テラコッタオレンジのもこもこ着ぐるみを着て、大きなクリーム色の顔パーツがある。
短い手足、シンプルでミニマルなカワイイデザイン、太くて綺麗な輪郭線、フラットな
パステル塗り、あたたかく親しみやすい雰囲気。正面・中央配置、透過背景、周囲に余白。
ステッカー／アプリアイコン風、小さくても判別しやすい。
配色: 体 #D97D57 / 輪郭 #B55C3B / 顔 #FCF5E8 / 目 #2E2621。
```

この後ろに、下の各状態の「表情の一文」を足して使います。

---

## 2. 状態別プロンプト（6種）

上の共通ブロックに続けて、下の一文を追加してください。

| 状態 | 追加する一文（EN） | 日本語 |
|------|--------------------|--------|
| 😌 **待機 (idle)** | `Expression: calm and content, gentle closed-mouth smile, dot eyes, soft blush on cheeks, relaxed.` | 穏やかで満足そう、口を閉じたやさしい微笑み、点目、ほっぺ、リラックス |
| 🤔 **考え中 (thinking)** | `Expression: curious and thoughtful, eyes looking up to one side, small "..." dots floating above its head, slight head tilt.` | 好奇心・思案顔、視線を斜め上に、頭の上に小さな「…」、少し首をかしげる |
| ⚙️ **作業中 (working)** | `Expression: focused and busy, small determined eyes, tiny sweat drop, a little spinning gear or motion lines beside its head.` | 集中して忙しそう、小さな真剣な目、汗のしずく、頭の横に回る歯車やモーション線 |
| 🎉 **完了 (done)** | `Expression: joyful, happy closed "^ ^" eyes, big open smile, sparkles around it, celebratory little jump pose.` | 大喜び、閉じた「^ ^」の目、大きな笑顔、周りにキラキラ、跳ねるお祝いポーズ |
| ❗ **入力待ち (waiting)** | `Expression: attentive and eager, wide round eyes looking straight at viewer, a white speech bubble with a bold "!" beside its head.` | 注目・わくわく、まん丸の目で正面を見る、頭の横に「!」の白い吹き出し |
| 😴 **おやすみ (sleep)** | `Expression: peacefully asleep, eyes closed with soft downward curves, tiny "Zzz" floating up, cozy and calm.` | 気持ちよさそうに就寝、下向きカーブの閉じ目、小さな「Zzz」、穏やかで居心地良さそう |

---

## 3. アプリアイコン専用（Dock最適化）

Dock/Finder のアイコンにするなら、以下を末尾に足すと綺麗になります。

```
macOS app icon, square 1:1, single character centered, transparent background,
bold silhouette, high contrast, no text, no drop shadow, no background scenery,
clean vector-like finish, 1024x1024.
```

**アプリアイコンは「おやすみ (sleep)」表情がおすすめ**（現行アプリの仕様と一致）。

---

## 4. ネガティブプロンプト（Stable Diffusion 等）

```
realistic, photo, 3d render, human, complex background, scenery, text, watermark,
signature, extra limbs, deformed, blurry, low contrast, harsh shadow, drop shadow,
multiple characters, cropped, cut off, busy details, noisy background
```

---

## 5. ツール別テンプレ

### Midjourney
```
<共通ブロック> <状態の一文> --ar 1:1 --style cute --niji 6
```
- 2枚目以降は 1枚目を `--cref <URL> --cw 80` で参照するとキャラが揃います。

### ChatGPT / DALL·E（画像生成）
> 「次の6つの表情を、同じキャラクター・同じ画風で、透過背景の正方形アイコンとして作って」
> と指示し、共通ブロック＋6状態の一文を箇条書きで渡す。1枚参照させて残りを揃えると安定します。

### Stable Diffusion
- Positive: `<共通ブロック> <状態の一文>, masterpiece, clean lineart, flat color`
- Negative: 上の「4. ネガティブプロンプト」
- 一貫性: 1枚生成 → IP-Adapter または img2img（denoise 0.4〜0.6）で表情差分を作る。

---

## 6. 生成後の使い方

透過PNG（正方形・できれば1024px）が用意できたら、そのまま `.icns` にして差し替えられます。

```bash
# your-pet.png（正方形・透過）から macOS アイコンを作る例
mkdir Pet.iconset
for sz in 16 32 128 256 512; do
  sips -z $sz $sz  your-pet.png --out Pet.iconset/icon_${sz}x${sz}.png
  sips -z $((sz*2)) $((sz*2)) your-pet.png --out Pet.iconset/icon_${sz}x${sz}@2x.png
done
iconutil -c icns Pet.iconset -o ClaudePet.app/Contents/Resources/AppIcon.icns
```

アニメーション（GIF）で動かしたい場合は、次章を参照してください。

---

# アニメーションペットのプロンプト（ドット絵風）🐧

ドット絵の着ぐるみキャラのような**動くペット**を作るためのプロンプト集です。
アプリは状態ごとに **アニメーションGIF**（または連番PNGフレーム）を再生できます。

**素材の目安**
- サイズ **192×208 前後の縦長**、透過背景、中央配置。
- **4〜8フレーム / 約5fps**（1フレーム約0.18〜0.25秒）の短いループ。
- ドット絵（ピクセルアート）、太めの輪郭、限定パレット、2頭身くらいのチビキャラ。

## 状態 → 動きのマッピング

| Claude状態 | 動き | ループ内容の例 |
|------------|------------------|----------------|
| `idle` 待機 | idle | 立ってゆらゆら＋時々まばたき |
| `thinking` 考え中 | review | 顎に手を当てて首をかしげる／目を細める |
| `working` 作業中 | running | その場でトコトコ足踏み（歩行サイクル） |
| `done` 完了 | jumping | 万歳してジャンプ |
| `waiting` 入力待ち | waiting | こちらを見てソワソワ／まばたき |
| `error` エラー | failed | しょんぼり崩れ落ちる／うなだれる |
| `sleep` おやすみ | （新規） | 座って船を漕ぐ＋Zzz |

## 共通スタイルブロック（毎回貼る）

**出力形式は「横一列のスプライトシート＋単色ベタ背景」に固定**します。画像生成AIは「透過」を無視して市松模様やロゴを描き込むことが多いため、**透過ではなく単色（マゼンタ #FF00FF 推奨）**で出力させ、こちらのプログラムで透過に抜きます。

`{CHARACTER}` を差し替えれば別キャラになります（例：フクロウ、猫の着ぐるみ、Claude風マスコット等）。

```
Pixel art sprite sheet of {CHARACTER}, cute chibi 2-head-tall proportions,
front view, thick clean outlines, limited flat color palette, soft cel shading.
Show N animation frames in a SINGLE HORIZONTAL ROW, evenly spaced, each frame
the same square size with the character centered and the FEET on the same
baseline in every frame (consistent size and position, no drifting).
Background: a SOLID FLAT magenta (#FF00FF) fill behind everything.
No transparency checkerboard, no grid lines, no watermark, no text, no drop shadow.
Retro game sprite / kigurumi mascot style.

{CHARACTER} 例:
  a chubby round owl with big round eyes and small ear tufts
  a small cat wearing a shark onesie
  a round mascot in a hooded orange onesie
```

> `N`（フレーム数）は状態ごとに下表の通り。1コマは正方形〜縦長（例 192×208 相当）でOK。

## 状態別プロンプト（各ループのフレーム内容）

共通ブロックの `N` を置き換えつつ、下の一文を続けて足します。

| 状態 | フレーム数 | 追加プロンプト（EN） |
|------|:--:|----------------------|
| `idle` | 6 | `Animation: gentle idle sway with occasional blink. subtle up-down bob, eyes blink on one frame.` |
| `thinking` | 6 | `Animation: thoughtful pose, one hand/wing on chin, head tilts slightly, eyes narrow.` |
| `working` | 6–8 | `Animation: marching/flapping in place, a lively cycle with limbs alternating, energetic.` |
| `done` | 5 | `Animation: happy celebration, arms/wings thrown up, a little hop off the ground and back.` |
| `waiting` | 6 | `Animation: waiting eagerly, looking straight at viewer, shifting weight, blinking.` |
| `error` | 8 | `Animation: sad and defeated, slumping down, head drooping, eyes closed, easing downward.` |
| `sleep` | 6 | `Animation: sitting and dozing, head nodding, small "Zzz" floating up, very slow.` |

## 作り方（推奨フロー）

1. 上のプロンプトで各状態を **1枚の横一列シート（単色マゼンタ背景）** として生成。
2. `figs/` などに保存（例：`owl_working.png`）。
3. リポジトリの **`sheet-to-gif.sh`** に渡すだけ。**スライス → 背景を透過（クロマキー）→ GIF化** を自動で行います（外部ツール不要）。

```bash
# <シート> <フレーム数> <fps> <出力先>
./sheet-to-gif.sh figs/owl_working.png 6 5 ~/.claude/pet/pets/owl/working.gif
```

4. 全状態を揃えたらテーマを切り替え：
```bash
./set-theme.sh owl        # 戻すなら ./set-theme.sh builtin
```
状態名のファイル名（`idle.gif` / `thinking.gif` / …）にすれば即反映されます。

### 補足
- **単色背景のコツ** … 背景色はキャラに使われていない色（マゼンタ #FF00FF、または緑 #00FF00）に。`sheet-to-gif.sh` は**四隅から背景色を自動検出**して抜きます。
- **位置合わせ** … 「同じサイズ・同じ足元ライン」をプロンプトで強調するほど再生が安定します（ズレるとガタつく）。
- すでに透過のフレームPNGが手元にある場合は、GIF化だけ行う `./make-gif.sh out.gif 5 f1.png f2.png ...` も使えます。

## ネガティブプロンプト（Stable Diffusion 等）
```
3d, realistic, photo, blurry, anti-aliased edges, background, ground shadow, text,
watermark, extra limbs, inconsistent size, off-center, cropped, motion blur
```

## ツール別メモ
- **Midjourney / Niji** — ドット絵は `--niji 6` が相性良。`--cref` でキャラ固定、`--ar 192:208` 近似で `--ar 12:13`。
- **Stable Diffusion** — ピクセルアート系LoRA＋`pixel art, sprite sheet`。連番は img2img で微差分。
- **gpt-image / Nano Banana 等** — 参照画像を渡して「同じキャラで、このポーズの各フレームを透過で」。

