# Course Project

Flutter course marketplace frontend and Laravel API backend.

## Frontend

Open `course_app/` in Flutter tooling. The app uses Riverpod for auth, course catalog, and enrollment state. It currently uses local sample data so the screens can be explored without a running backend.

```sh
cd course_app
flutter pub get
flutter run
```

## Backend

`course-backend/` contains the API contract and Laravel structure for the matching backend. Configure `course_app/.env` from `.env.example` with the API base URL before connecting it.

Start the local admin server with `composer run serve` from `course-backend/`. This starts Laravel at `http://127.0.0.1:8000` with support for a 100 MB lesson video and a 5 MB thumbnail in the same form. If uploaded media is unavailable, run `php artisan storage:link` once.

On the Android Studio emulator, open the Flutter app and sign in with the verified Firebase email of an active Laravel instructor. Open **Profile → Instructor dashboard** to manage that instructor's courses. To enable **Admin dashboard** for a super admin, set `ADMIN_EMAIL` in `course-backend/.env` to that account's verified Firebase email. The emulator defaults to `http://10.0.2.2:8000/api`. For a physical Android device connected with ADB, use `adb reverse tcp:8000 tcp:8000` and start Flutter with `--dart-define=API_BASE_URL=http://127.0.0.1:8000/api`. For a deployed backend, set `API_BASE_URL` to its HTTPS API URL.
