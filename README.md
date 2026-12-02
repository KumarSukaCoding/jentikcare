# JentikCare

Flutter application for recording mosquito-larvae inspections by region, RT
group, house, and inspection history.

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
