# COSLIB — Login Screen (Step 1)

This is the authentication screen only, per today's scope. No other
screens have been built yet.

## Setup before running

### 1. Connect Firebase
`lib/firebase_options.dart` in this scaffold is a **placeholder** —
it will not compile against a real Firebase project as-is.

Run:
```
dart pub global activate flutterfire_cli
flutterfire configure
```
Pick (or create) your Firebase project and select Android/iOS. This
overwrites `firebase_options.dart` with real values and drops in
`google-services.json` / `GoogleService-Info.plist` automatically.

### 2. Enable Email/Password auth
In Firebase Console → Authentication → Sign-in method → enable
**Email/Password**.

### 3. Add a KNUST logo (optional)
Place a PNG at `assets/images/knust_logo.png`. If it's missing, the
login screen falls back to a grey placeholder circle so it still
renders.

### 4. Create test users
Since there's no sign-up page, create dummy users by hand for now:

**a) Firebase Console → Authentication → Add user**
- Email: `cos001@coslib.knust`, Password: anything ≥6 chars
- Email: `coord001@coslib.knust`, Password: anything ≥6 chars

**b) Firestore → create `users` collection → one doc per UID above**

Supervisor doc (use the UID from the `cos001@...` user):
```json
{
  "referenceNumber": "COS001",
  "name": "John Mensah",
  "role": "supervisor",
  "isActive": true
}
```

Coordinator doc (use the UID from the `coord001@...` user):
```json
{
  "referenceNumber": "COORD001",
  "name": "Mary Asante",
  "role": "coordinator",
  "isActive": true
}
```

### 5. Install & run
```
flutter pub get
flutter run
```

## Logging in
On the login screen, type the reference number **without** the
domain — e.g. `COS001` or `coord001` (case-insensitive). The app
converts it to the hidden email internally; the user never sees
`@coslib.knust`.

- `COS001` + its password → redirects to `SupervisorHomeScreen`
- `COORD001` + its password → redirects to `CoordinatorHomeScreen`

## File map
```
lib/
  main.dart                                   – Firebase init, Provider, named routes
  firebase_options.dart                       – placeholder, regenerate via flutterfire CLI
  controllers/authenticator/auth_controller.dart  – login business logic (ChangeNotifier)
  services/firebase_auth_service.dart         – Firebase Auth + Firestore calls, error mapping
  core/widgets/custom_button.dart             – reusable primary button
  core/widgets/custom_textfield.dart          – reusable text field w/ password toggle
  screens/authentication/login_screen.dart    – the login UI
  screens/supervisor/supervisor_home_screen.dart  – placeholder redirect target
  screens/coordinator/coordinator_home_screen.dart – placeholder redirect target
```