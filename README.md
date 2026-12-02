# JentikCare

Flutter application for recording mosquito-larvae inspections by region, RT
group, house, and inspection history.

## Firebase configuration

The Android app uses Firebase Authentication (email/password), Cloud
Firestore, and Firebase Storage. `android/app/google-services.json` must
belong to Firebase project `jentikcare` and match the Android application ID.

Before using photo transfer:

1. In Firebase Console, open **Build → Storage** and click **Get started** to
   create the project's Storage bucket. Choose its location carefully.
2. From the project root, deploy the owner-only Storage rules:

   ```powershell
   firebase deploy --project jentikcare --only storage
   ```

   The signed-in user can read and write only objects under their own
   `users/{uid}/` path. Uploads are limited to image files up to 10 MB.

Firebase Storage may require a billing plan for the project's bucket. Review
the current Firebase pricing and project plan in Firebase Console before
enabling it.

## Photo transfer

RT and house photos are retained as Base64 in local SQLite. When **Kirim data
dan foto ke Firebase** is run from Settings, the app uploads those images to
Firebase Storage and stores each Storage path in the corresponding Firestore
document. On another device, **Unduh data baru dari Firebase** downloads the
image bytes into that device's SQLite database so the existing photo UI can
display them.

This transfer is manual; changes are not synchronized automatically.
