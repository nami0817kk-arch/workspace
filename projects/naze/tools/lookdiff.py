"""見た目を数字で見比べる(2026-12-09)。手本の動画と新しい動画を渡すと、色・輪郭・ぼけ・絵の動きを並べた表と、コマを並べた絵を出す。

python tools/lookdiff.py 手本.mp4 新しい.mp4 [出力.png]     … どちらも、コマの画像を入れたフォルダでもよい(動きと切り替えは出ない)

見るだけの道具。qc の関門には入れていない。手本はうちで OK をもらった動画を使う(他チャンネルの見た目はまねない)。
数字は目で確かめる: 出た絵を必ず見る(測る道具のほうが間違うことがある)。
"""
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

FPS = 6          # qc と同じ間隔。ゆっくりした寄りも 1/6 秒ぶんたまるので拾える
W = 480
MOVE = 1.0       # 1 コマ(1/6 秒)で画面のこれ%以上が変わったら「絵が動いている」
ROWS = ("明るさ", "コントラスト", "彩度", "真っ黒%", "輪郭%", "鮮明さ", "動いている%", "動きの広さ", "切り替え/分")


def frames(video: Path) -> np.ndarray:
    if video.is_dir():                                        # コマの画像のフォルダ(他チャンネルの回は、再生した画面を撮ったコマで測る)
        imgs = [cv2.imdecode(np.fromfile(str(q), np.uint8), cv2.IMREAD_COLOR) for q in sorted(video.glob("*.png")) + sorted(video.glob("*.jpg"))]
        if not imgs:
            raise SystemExit(f"コマの画像が無い: {video}")
        h = round(imgs[0].shape[0] * W / imgs[0].shape[1] / 2) * 2
        return np.stack([cv2.resize(x, (W, h), interpolation=cv2.INTER_AREA) for x in imgs])
    from naze.config import ffmpeg
    p = subprocess.run([ffmpeg(), "-loglevel", "error", "-i", str(video), "-vf", f"fps={FPS},scale={W}:-2", "-f", "rawvideo", "-pix_fmt", "bgr24", "-"],
                       capture_output=True, check=True)
    h = len(p.stdout) // (W * 3)
    for hh in range(2, 2000, 2):                              # 高さは出力の長さから割り出す(縦横どちらでも)
        if h % hh == 0 and abs(hh / W - _ratio(video)) < 0.02:
            return np.frombuffer(p.stdout, np.uint8).reshape(-1, hh, W, 3)
    raise SystemExit(f"コマの大きさが読めない: {video}")


def _ratio(video: Path) -> float:
    cap = cv2.VideoCapture(str(video))
    r = cap.get(cv2.CAP_PROP_FRAME_HEIGHT) / max(cap.get(cv2.CAP_PROP_FRAME_WIDTH), 1)
    cap.release()
    return r


def measure(f: np.ndarray) -> dict:
    """f: (コマ数, 高さ, 幅, 3) の BGR。"""
    gray = np.stack([cv2.cvtColor(x, cv2.COLOR_BGR2GRAY) for x in f]).astype(np.float32)
    sat = np.mean([cv2.cvtColor(x, cv2.COLOR_BGR2HSV)[..., 1].mean() for x in f])
    edge = np.mean([(cv2.Canny(x, 80, 160) > 0).mean() for x in gray.astype(np.uint8)])
    sharp = np.median([cv2.Laplacian(x, cv2.CV_32F).var() for x in gray])
    d = np.abs(np.diff(gray, axis=0)).mean(axis=(1, 2)) if len(f) > 1 else np.zeros(0)
    cut = d > 12                                              # qc.picture と同じ線
    # 絵の動き = 切り替え以外のコマで、目に見えて変わった画素の割合。
    # 画面全体のずれ(位相の相関)は使わない: 字幕や札が止まっていると、下の絵が動いていても「ほぼ 0」と出た(2026-12-09 に実測。76% のコマで動いているのに 2%)
    moved = (np.abs(np.diff(gray, axis=0)) > 8).mean(axis=(1, 2))[~cut] * 100 if len(f) > 1 else np.zeros(0)
    return {
        "明るさ": gray.mean() / 2.55,
        "コントラスト": gray.std(axis=(1, 2)).mean() / 2.55,
        "彩度": sat / 2.55,
        "真っ黒%": (gray < 8).mean() * 100,
        "輪郭%": edge * 100,
        "鮮明さ": float(sharp),
        "動いている%": (moved > MOVE).mean() * 100 if len(moved) else 0.0,
        "動きの広さ": float(np.median(moved[moved > MOVE])) if (moved > MOVE).any() else 0.0,   # 動いているコマで、画面の何%が変わるか
        "切り替え/分": cut.sum() / max(len(f) / FPS / 60, 1e-6),
    }


def sheet(a: np.ndarray, b: np.ndarray, out: Path, n: int = 6) -> None:
    """同じ進み具合(頭から何割)のコマを上下に並べる。上=手本、下=新しい。"""
    def row(f):
        tiles = [cv2.resize(f[int(i * (len(f) - 1) / (n - 1))], (320, 180 if f.shape[1] < f.shape[2] else 568)) for i in range(n)]
        return np.hstack(tiles)
    ra, rb = row(a), row(b)
    h = max(ra.shape[0], rb.shape[0])
    pad = lambda r: cv2.copyMakeBorder(r, 0, h - r.shape[0], 0, 0, cv2.BORDER_CONSTANT)
    cv2.imencode(".png", np.vstack([pad(ra), pad(rb)]))[1].tofile(str(out))   # imwrite は日本語のパスで失敗する


def main(ref: str, new: str, out: str = "lookdiff.png") -> None:
    a, b = frames(Path(ref)), frames(Path(new))
    ma, mb = measure(a), measure(b)
    still = [k for k in ROWS[6:] if Path(ref).is_dir() or Path(new).is_dir()]   # 飛び飛びのコマでは動きと切り替えは測れない
    print(f"{'':<10}{'手本':>9}{'新しい':>9}{'差':>9}")
    for k in ROWS:
        if k in still:
            print(f"{k:<10}{'コマの画像では測れない':>20}")
            continue
        print(f"{k:<10}{ma[k]:>10.1f}{mb[k]:>10.1f}{mb[k] - ma[k]:>+10.1f}")
    sheet(a, b, Path(out))
    print(f"並べた絵: {out}(上=手本 下=新しい)。数字は絵を見て確かめる")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    main(*sys.argv[1:4])
