<div align="center">

# Claude ペット 🐾

**macOS の Dock に住み、Claude Code の状態にリアルタイムで反応するデスクトップペット。**

<img src="assets/icon-sleep.png" width="140" alt="sleeping pet"> <img src="assets/icon-done.png" width="140" alt="happy pet">

Dock アイコンそのものをアニメーション描画し、表情・仕草・通知で「いま何をしているか」を教えてくれます。

</div>

---

## 何をするの？

Claude Code の [hooks](https://docs.claude.com/en/docs/claude-code/hooks) を使って、セッションの状態に合わせてペットの表情が変わります。

| 状態 | きっかけ | 見た目 |
|------|----------|--------|
| 😌 待機中 (`idle`) | セッション開始 / 完了後 | ゆっくり呼吸、時々まばたき、ほっぺ |
| 🤔 考え中 (`thinking`) | プロンプト送信 | 上を見て「…」が浮かぶ |
| ⚙️ 作業中 (`working`) | ツール実行中 | 忙しくジャンプ、スピナーが回る |
| 🎉 完了 (`done`) | 応答完了 | 笑顔・キラキラ・Dockバウンス＋通知＋✓バッジ |
| ❗ 入力待ち (`waiting`) | 許可待ちなどの通知 | 「!」の吹き出し・要注目バウンス＋通知 |
| 😴 おやすみ (`sleep`) | セッション終了 | 目を閉じて「Zzz」（＝アプリのアイコン） |

- Dock アイコンを **クリック** すると嬉しそうに跳ねます。
- **右クリック** で現在の状態と実行中のツール名を表示します。

## 動作環境

- macOS 13 以降
- Xcode Command Line Tools（`swiftc` が使えれば OK）
- [Claude Code](https://docs.claude.com/en/docs/claude-code)

## インストール

```bash
git clone https://github.com/hakubou/claude-pet.git
cd claude-pet
./install.sh
```

`install.sh` は次を行います。

1. `ClaudePet.app` をビルド（アイコンはおやすみポーズ）
2. `~/.claude/settings.json` にペット用の hooks を追記（既存設定は保持）
3. アプリを起動

インストール後、**新しい Claude Code セッションを開始**するとペットが反応し始めます。
Dock のペットを右クリック → オプション → **「Dock に追加」** で常駐させられます。

### ログイン時に自動起動（任意）

```bash
osascript -e "tell application \"System Events\" to make login item at end with properties {path:\"$(pwd)/ClaudePet.app\", hidden:false}"
```

## 手動で試す

```bash
./hooks/pet-state.sh working   # idle | thinking | working | done | waiting | sleep
```

状態は `~/.claude/pet/state.json` を介して連携します（hook が書き込み、アプリが約 0.35 秒ごとに読み取り）。

## 構成

```
claude-pet/
├── Sources/main.swift     ペット本体（AppKit で Dock タイル & アイコンを描画）
├── Info.plist             アプリバンドル情報
├── build.sh               ビルド（.app・アイコン・同梱テーマを生成）
├── install.sh             ビルド + hooks 設定 + 起動
├── set-theme.sh           テーマ切替（例: ./set-theme.sh cat）
├── sprites/               テキストのドット絵（owl-*.txt）
├── grid-to-gif.sh         テキストのドット絵 → アニメGIF
├── sheet-to-gif.sh        横一列シート → 透過 → アニメGIF（一発変換）
├── make-gif.sh            連番PNG → アニメGIF 変換（外部ツール不要）
├── hooks/pet-state.sh     Claude Code hook → 状態ファイルを書き出す
├── pets/                  テーマ置き場（pets/<名前>/<状態>.gif|png）
├── docs/                  THEMES.md / PROMPTS.md
└── assets/                README 用の画像
```

## 見た目を差し替える（テーマ）

ペットは**テーマ**で丸ごと変えられます。状態ごとに **静止PNG** か **アニメーションGIF**（ドット絵風の動くペット）を置くだけ。

```bash
mkdir -p ~/.claude/pet/pets/cat
cp *.gif ~/.claude/pet/pets/cat/    # idle/thinking/working/done/waiting/sleep（.gif か .png）
./set-theme.sh cat                  # 戻すなら ./set-theme.sh builtin
```

- 優先順位は `<state>.gif` → `<state>.png` → 組み込みの手描き（フォールバック）。**一部だけ**でもOK。
- 静止PNGは動き（跳ね・呼吸・バウンス）をコードが付与。GIFはフレームをそのまま再生。
- 連番PNG → GIF 変換は `./make-gif.sh out.gif 5 f1.png f2.png ...`（外部ツール不要）。
- 詳しい作り方：[docs/THEMES.md](docs/THEMES.md)、生成プロンプト（静止画/アニメ両対応）：[docs/PROMPTS.md](docs/PROMPTS.md)。

### 画像生成AIを使わない方法：テキストのドット絵 🎨

`sprites/owl-*.txt` のように、**文字を並べてペットを描く**こともできます。テキストAIにも書けますし、1ドット単位で自分で直せます。

```
........o......o........      o = 輪郭   B = 茶色
.......oBo....oBo.......      C = クリーム
......oooooooooooo......      . = 透明
```

```bash
./grid-to-gif.sh sprites/owl-idle.txt 5 ~/.claude/pet/pets/owl-txt/idle.gif
./set-theme.sh owl-txt
```

フレーム間でキャラがブレず・透過の抜き作業も不要で、1状態あたり 12〜20KB と軽量です。
同梱のフクロウ（7状態）はこの方式で作られています → [docs/PIXEL-GRID.md](docs/PIXEL-GRID.md)

### サンプル：フクロウのペットを作る 🦉

画像生成AIにそのまま渡せる、フクロウ版のサンプルプロンプトです。**状態ごとに「横一列・単色背景」のシートを生成 → `sheet-to-gif.sh` で透過GIF化 → 配置**の流れで動くフクロウになります（画像AIは透過が苦手なので単色背景で出力させ、こちらで抜きます）。

**共通スタイルブロック**（毎回この後ろに各状態の一文を足す）

```
Pixel art sprite sheet of a chubby round owl, cute chibi 2-head-tall proportions,
big round eyes, small ear tufts, warm brown and cream feathers, tiny beak,
little stubby wings. Front view, thick clean outlines, limited flat palette,
soft cel shading, wise and friendly. Show N frames in a SINGLE HORIZONTAL ROW,
evenly spaced, each the same square size, character centered with the FEET on the
same baseline in every frame. Background: a SOLID FLAT magenta (#FF00FF) fill.
No transparency checkerboard, no watermark, no text, no drop shadow.
```

**状態別の一文**（共通ブロックに追記）

| 状態 | 追記する一文（EN） |
|------|--------------------|
| `idle` 待機 | `Animation: perched calmly, feathers settle, slow blink. 6 frames, subtle bob.` |
| `thinking` 考え中 | `Animation: head tilts and rotates slightly, one wing raised to chin, curious. 6 frames.` |
| `working` 作業中 | `Animation: flapping wings and hopping in place, busy and energetic. 6-8 frames.` |
| `done` 完了 | `Animation: both wings thrown up, a happy little hop, cheerful hoot. 5 frames.` |
| `waiting` 入力待ち | `Animation: huge eyes staring straight at viewer, blinking, waiting eagerly. 6 frames.` |
| `error` エラー | `Animation: feathers droop, head lowers, sad and defeated. 8 frames easing down.` |
| `sleep` おやすみ | `Animation: eyes closed, head tucked into feathers, small "Zzz". 6 frames, very slow.` |

上の `N` を各状態のフレーム数（idle=6, done=5, error=8 等）に置き換えて生成してください。

**組み立てて反映**（シート → 透過GIF → 配置を1コマンドで）

```bash
# <シート> <フレーム数> <fps> <出力先>
./sheet-to-gif.sh owl_working.png 6 5 ~/.claude/pet/pets/owl/working.gif
# ...各状態ぶん繰り返したら
./set-theme.sh owl        # 戻すなら ./set-theme.sh builtin
```

`sheet-to-gif.sh` が **スライス → 背景を透過（四隅から色を自動検出）→ GIF化** を自動で行います（外部ツール不要）。

> フレームの一貫性のコツ・単色背景の指定などは [docs/PROMPTS.md](docs/PROMPTS.md) を参照。

## カスタマイズ

- 色・表情（手描き）：`Sources/main.swift` の `PetView.draw` を編集 → `./build.sh` で再ビルド。
- アニメ速度：`applicationDidFinishLaunching` のタイマー間隔（既定 1/20 秒）。
- 状態の割り当て：`~/.claude/settings.json` の hooks。

## しくみ

ペットは 128×128 の論理座標で Core Graphics により描画され、Dock タイル（`NSApp.dockTile.contentView`）にそのまま流し込まれます。同じ描画コードを 1024px にスケールしてアプリアイコン（`.icns`）も生成しています。通知は unsigned なローカルアプリでも確実に出るよう `osascript` 経由で表示します。

## ライセンス

MIT
