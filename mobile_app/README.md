# Medifirst Mobile App (Flutter)

Official **Flutter** mobile application (`Android`, `iOS`, `Web`) for **Medifirst — Hackvidia Arkavidia 11.0**, built with a clean **MVVM + Repository** architecture aligned 1:1 with the 16-screen FigCraft design system (`100/100` WCAG audit) and all 5 user flowcharts.

## Architecture (`lib/`)
- `lib/domain/models/` — Strongly-typed immutable models (`MedicalProfile`, `HolisticAssessmentResult`, `BefastSessionReport`, `WearableScenarioResult`, `SosDispatchResult`, `TrainedModelEntry`).
- `lib/data/services/medifirst_api_service.dart` — Stateless `package:http` client communicating with the FastAPI Dual-AI backend (`/api/ai/holistic-assessment`, `/api/befast/session/*`, `/api/wearable/scenario/*`, `/api/emergency/sos`, `/api/ai/models`).
- `lib/data/repositories/medifirst_repository.dart` — Single source of truth combining API requests and `shared_preferences` local medical-profile persistence.
- `lib/routing/app_router.dart` — Declarative `go_router` with `StatefulShellRoute.indexedStack` for the 4 persistent bottom tabs (`Beranda`, `Edukasi`, `Komunitas`, `Profil`) and all 16 Medifirst screens.
- `lib/ui/core/` — WCAG `100/100` Medifirst tokens (`medifirst_tokens.dart`), Material 3 light medical theme, `ChangeNotifier` state (`MedifirstAppState`), reusable widgets, and custom `CustomPainter` charts (Smartwatch IsolationForest timeline & 1 km Emergency SOS radar map).
- `lib/ui/features/` — Feature-grouped screens (`auth`, `home`, `emergency`, `education`, `community`, `profile`).

## Running Locally

1. Start the FastAPI Dual-AI backend from the repository root:
   ```powershell
   .\.venv\Scripts\uvicorn.exe main:app --host 127.0.0.1 --port 8000
   ```
2. Run the Flutter app (replace `API_BASE_URL` with `http://10.0.2.2:8000` for Android Emulator or your live Hugging Face Spaces HTTPS URL):
   ```bash
   cd mobile_app
   flutter pub get
   flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
   ```
3. Run static analysis and widget tests:
   ```bash
   flutter analyze
   flutter test
   ```
