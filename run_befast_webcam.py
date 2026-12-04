"""Standalone OpenCV webcam runner for AI-Assisted B.E.F.A.S.T. Screening.

Run:
    .\.venv\Scripts\python.exe run_befast_webcam.py

Controls:
    [1] Mode: Face + Arms (default)
    [2] Mode: Face Only (Smile Check)
    [3] Mode: Arms Only (Arm Drift Check)
    [q] Quit
"""

from __future__ import annotations

import cv2
from ai_service.befast import get_befast_analyzer


def main() -> None:
    analyzer = get_befast_analyzer()
    cap = cv2.VideoCapture(0)
    if not cap.isOpened():
        print("Error: Tidak dapat membuka webcam (index 0).")
        return

    mode = "both"
    print("B.E.F.A.S.T. Webcam Demo berjalan. Tekan [1]=Both, [2]=Face, [3]=Arms, [q]=Quit.")

    try:
        while True:
            ok, frame = cap.read()
            if not ok:
                break

            frame = cv2.flip(frame, 1)
            res = analyzer.analyze_bgr_frame(frame, mode=mode, return_annotated=True)

            # Decode annotated overlay or draw directly on frame
            face = res["face_analysis"]
            arm = res["arm_analysis"]
            dec = res["decision"]

            # Re-draw HUD banner
            h, w = frame.shape[:2]
            banner_color = (30, 30, 180) if dec["suggest_sos"] else (30, 120, 40)
            cv2.rectangle(frame, (0, 0), (w, 78), banner_color, -1)
            cv2.putText(
                frame,
                f"B.E.F.A.S.T. AI Screening [{mode.upper()}] - BUKAN DIAGNOSIS MEDIS",
                (12, 24),
                cv2.FONT_HERSHEY_SIMPLEX,
                0.55,
                (255, 255, 255),
                2,
            )
            cv2.putText(
                frame,
                f"Face: {face['status']} | Arms: {arm['status']}",
                (12, 50),
                cv2.FONT_HERSHEY_SIMPLEX,
                0.52,
                (230, 240, 255),
                1,
            )
            cv2.putText(
                frame,
                f"Lighting: {res['quality']['lighting_note']} | Keys: [1]Both [2]Face [3]Arms [q]Quit",
                (12, 70),
                cv2.FONT_HERSHEY_SIMPLEX,
                0.45,
                (220, 220, 220),
                1,
            )

            cv2.imshow("Hackvidia 11.0 - B.E.F.A.S.T. AI Screening", frame)
            key = cv2.waitKey(1) & 0xFF
            if key == ord("q"):
                break
            elif key == ord("1"):
                mode = "both"
            elif key == ord("2"):
                mode = "face"
            elif key == ord("3"):
                mode = "arms"
    finally:
        cap.release()
        cv2.destroyAllWindows()


if __name__ == "__main__":
    main()
