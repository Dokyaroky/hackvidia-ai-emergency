"""Zero-Gradle native Android APK builder for Medifirst (aapt2 + javac + d8 + zipalign + apksigner)."""

from __future__ import annotations

import os
import pathlib
import shutil
import subprocess
import zipfile

import cv2
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parent.parent
APK_DIR = ROOT / "android_apk"
BUILD_DIR = APK_DIR / "build"
DIST_DIR = APK_DIR / "dist"
RES_DIR = APK_DIR / "res"
SRC_DIR = APK_DIR / "src"

SDK_DIR = pathlib.Path(r"C:\Users\user\dev\android-sdk")
ANDROID_JAR = SDK_DIR / "platforms" / "android-35" / "android.jar"
BT_DIR = SDK_DIR / "build-tools" / "35.0.1"
AAPT2 = BT_DIR / "aapt2.exe"
D8_JAR = BT_DIR / "lib" / "d8.jar"
ZIPALIGN = BT_DIR / "zipalign.exe"
APKSIGNER_JAR = BT_DIR / "lib" / "apksigner.jar"

JDK_BIN = pathlib.Path(r"C:\Program Files\Java\jdk-26.0.2\bin")
JAVA = JDK_BIN / "java.exe"
JAVAC = JDK_BIN / "javac.exe"
KEYTOOL = JDK_BIN / "keytool.exe"

KEYSTORE_PATH = pathlib.Path(r"C:\Users\user\dev\medifirst-release.jks")
KEY_ALIAS = "medifirst"
KEY_PASS = "Medifirst2026!"


def run(cmd: list[str], cwd: pathlib.Path | None = None) -> None:
    print(">>", " ".join(str(c) for c in cmd), flush=True)
    res = subprocess.run([str(c) for c in cmd], cwd=cwd, capture_output=True, text=True)
    if res.stdout.strip():
        print(res.stdout.strip(), flush=True)
    if res.returncode != 0:
        if res.stderr.strip():
            print(res.stderr.strip(), flush=True)
        raise RuntimeError(f"Command failed ({res.returncode}): {cmd[0]}")


def generate_medifirst_icons() -> None:
    """Render crisp anti-aliased Medifirst medical shield + cross + ECG pulse launcher icons."""
    size = 512
    # RGBA canvas
    img = np.zeros((size, size, 4), dtype=np.uint8)

    # Rounded square background (#0369A1 in BGRA)
    bg_mask = np.zeros((size, size), dtype=np.uint8)
    r = 112
    cv2.rectangle(bg_mask, (r, 0), (size - r, size), 255, -1)
    cv2.rectangle(bg_mask, (0, r), (size, size - r), 255, -1)
    for cx, cy in [(r, r), (size - r, r), (r, size - r), (size - r, size - r)]:
        cv2.circle(bg_mask, (cx, cy), r, 255, -1)

    # Subtle vertical gradient (#0284C7 top -> #0369A1 bottom in BGR)
    for y in range(size):
        t = y / float(size - 1)
        b = int(round(199 * (1 - t) + 161 * t))
        g = int(round(132 * (1 - t) + 105 * t))
        red = int(round(2 * (1 - t) + 3 * t))
        img[y, :, 0] = b
        img[y, :, 1] = g
        img[y, :, 2] = red
    img[:, :, 3] = bg_mask

    # Crisp white medical cross
    cross_w = 104
    cross_l = 310
    cx, cy = size // 2, size // 2 - 14
    cv2.rectangle(
        img,
        (cx - cross_w // 2, cy - cross_l // 2),
        (cx + cross_w // 2, cy + cross_l // 2),
        (255, 255, 255, 255),
        -1,
    )
    cv2.rectangle(
        img,
        (cx - cross_l // 2, cy - cross_w // 2),
        (cx + cross_l // 2, cy + cross_w // 2),
        (255, 255, 255, 255),
        -1,
    )

    # Vivid emergency red heartbeat ECG line across cross center (#DC2626 in BGRA)
    pts = np.array(
        [
            [86, cy],
            [176, cy],
            [206, cy - 68],
            [244, cy + 74],
            [282, cy - 42],
            [310, cy],
            [426, cy],
        ],
        dtype=np.int32,
    )
    cv2.polylines(img, [pts], isClosed=False, color=(38, 38, 220, 255), thickness=22, lineType=cv2.LINE_AA)

    densities = [
        ("mipmap-mdpi", 48),
        ("mipmap-hdpi", 72),
        ("mipmap-xhdpi", 96),
        ("mipmap-xxhdpi", 144),
        ("mipmap-xxxhdpi", 192),
    ]
    for folder, px in densities:
        out_dir = RES_DIR / folder
        out_dir.mkdir(parents=True, exist_ok=True)
        resized = cv2.resize(img, (px, px), interpolation=cv2.INTER_AREA)
        cv2.imwrite(str(out_dir / "ic_launcher.png"), resized)
    print("Generated Medifirst launcher icons across all 5 densities.", flush=True)


def ensure_keystore() -> None:
    if KEYSTORE_PATH.exists():
        return
    KEYSTORE_PATH.parent.mkdir(parents=True, exist_ok=True)
    run(
        [
            KEYTOOL,
            "-genkeypair",
            "-v",
            "-keystore",
            KEYSTORE_PATH,
            "-storetype",
            "PKCS12",
            "-alias",
            KEY_ALIAS,
            "-keyalg",
            "RSA",
            "-keysize",
            "2048",
            "-validity",
            "10000",
            "-storepass",
            KEY_PASS,
            "-keypass",
            KEY_PASS,
            "-dname",
            "CN=Medifirst Hackvidia, OU=Medical AI, O=Medifirst, L=Bandung, S=West Java, C=ID",
        ]
    )


def build_apk() -> pathlib.Path:
    generate_medifirst_icons()
    ensure_keystore()

    if BUILD_DIR.exists():
        shutil.rmtree(BUILD_DIR)
    BUILD_DIR.mkdir(parents=True, exist_ok=True)
    DIST_DIR.mkdir(parents=True, exist_ok=True)

    compiled_dir = BUILD_DIR / "compiled_res"
    gen_dir = BUILD_DIR / "gen"
    obj_dir = BUILD_DIR / "obj"
    dex_dir = BUILD_DIR / "dex"
    for d in (compiled_dir, gen_dir, obj_dir, dex_dir):
        d.mkdir(parents=True, exist_ok=True)

    # 1. Compile resources with aapt2
    res_zip = BUILD_DIR / "res.zip"
    run([AAPT2, "compile", "--dir", RES_DIR, "-o", res_zip])

    # 2. Link resources + AndroidManifest.xml -> unsigned base APK + R.java
    base_apk = BUILD_DIR / "base.apk"
    run(
        [
            AAPT2,
            "link",
            "-o",
            base_apk,
            "-I",
            ANDROID_JAR,
            "--manifest",
            APK_DIR / "AndroidManifest.xml",
            "--java",
            gen_dir,
            "--auto-add-overlay",
            res_zip,
        ]
    )

    # 3. Compile Java sources (MainActivity.java + generated R.java) with Java 11 target
    java_files = list(SRC_DIR.rglob("*.java")) + list(gen_dir.rglob("*.java"))
    run(
        [
            JAVAC,
            "--release",
            "11",
            "-classpath",
            ANDROID_JAR,
            "-d",
            obj_dir,
            *java_files,
        ]
    )

    # 4. Convert .class files -> classes.dex with official Android d8
    class_files = list(obj_dir.rglob("*.class"))
    run(
        [
            JAVA,
            "-cp",
            D8_JAR,
            "com.android.tools.r8.D8",
            "--release",
            "--min-api",
            "24",
            "--lib",
            ANDROID_JAR,
            "--output",
            dex_dir,
            *class_files,
        ]
    )

    # 5. Add classes.dex into APK
    unaligned_apk = BUILD_DIR / "unaligned.apk"
    shutil.copyfile(base_apk, unaligned_apk)
    with zipfile.ZipFile(unaligned_apk, "a", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.write(dex_dir / "classes.dex", arcname="classes.dex")

    # 6. Zipalign on 4-byte boundary (required for Android 11+)
    aligned_apk = BUILD_DIR / "aligned.apk"
    run([ZIPALIGN, "-f", "-p", "4", unaligned_apk, aligned_apk])

    # 7. Sign APK with v1+v2+v3 signature scheme using apksigner
    final_apk = DIST_DIR / "Medifirst-v1.0.apk"
    run(
        [
            JAVA,
            "-jar",
            APKSIGNER_JAR,
            "sign",
            "--ks",
            KEYSTORE_PATH,
            "--ks-key-alias",
            KEY_ALIAS,
            "--ks-pass",
            f"pass:{KEY_PASS}",
            "--key-pass",
            f"pass:{KEY_PASS}",
            "--out",
            final_apk,
            aligned_apk,
        ]
    )

    # 8. Verify APK signature
    run([JAVA, "-jar", APKSIGNER_JAR, "verify", "--verbose", final_apk])

    # Copy into static/downloads/ so Railway serves direct download at /download too
    dl_dir = ROOT / "static" / "downloads"
    dl_dir.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(final_apk, dl_dir / "Medifirst-v1.0.apk")

    size_kb = final_apk.stat().st_size / 1024.0
    print(f"SUCCESS: Built & verified {final_apk} ({size_kb:.1f} KB)", flush=True)
    return final_apk


if __name__ == "__main__":
    build_apk()
