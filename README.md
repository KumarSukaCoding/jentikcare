# JentikCare

Flutter application for recording mosquito-larvae inspections by region, RT
group, house, and inspection history.

## Features

- Local CRUD for regions, RT groups, houses, and inspection history using
  SQLite.
- Inspection records include container counts, positive container types,
  actions taken, inspecting cadre, date, and optional notes.
- Dashboard summaries and RT recaps calculate the larva-free index (ABJ) from
  the latest status of each house:

  `ABJ = houses with no positive containers / inspected houses * 100`

  ABJ is shown as 0% when no houses have been inspected. The target is at least
  95%; the dashboard uses green for values at or above the target and orange
  otherwise.
- Profile and display preferences are stored locally. Firebase transfer and
  photo sharing are optional, manually started additional features.

## Firebase configuration

The Android app uses Firebase Authentication (email/password) and Cloud
Firestore. `android/app/google-services.json` must
belong to Firebase project `jentikcare` and match the Android application ID.

Firestore Security Rules can be deployed from the project root:

```powershell
firebase deploy --project jentikcare --only firestore:rules
```

## Photo transfer

RT and house photos are retained as Base64 in local SQLite. When **Kirim data
dan foto ke Firebase** is run from Settings, the app compresses each image to
at most 650 KiB and stores its Base64 data in the corresponding Firestore
document. This stays below Firestore's 1 MiB per-document limit. On another
device, **Unduh data baru dari Firebase** copies the image into that device's
SQLite database so the existing photo UI can display it.

No Firebase Storage bucket or Storage billing plan is needed. Firestore
reads/writes and stored photo data still count toward Firestore quotas and
pricing. Photo transfer is manual; changes are not synchronized automatically.

## Run and test

```powershell
flutter pub get
flutter run
flutter test
flutter analyze
```

Core application code is under `lib/`; focused model, widget, storage, and
photo-transfer tests are under `test/`.
