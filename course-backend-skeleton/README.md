# Course API backend

Laravel API project structure for the Flutter frontend. Initialize Laravel in this folder, then add the documented API routes and resources. Development database: MySQL or SQLite.

## API outline

- `POST /api/auth/login`, `POST /api/auth/register`, `POST /api/auth/logout`, `GET /api/me`
- `GET /api/courses`, `GET /api/courses/{course}`, `GET /api/me/courses`
- `POST /api/courses/{course}/enroll` (payment intent / enrollment)
- Instructor and admin course management under `/api/admin/courses`
