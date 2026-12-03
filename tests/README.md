# Pruebas

No forman parte de la app de FlutterFlow. Sirven para verificar el código fuera de FF.

- `custom_actions_test.dart`: pruebas unitarias de las Custom Actions con `fake_cloud_firestore`.
  Para correrlas, copia `custom_code/actions/*.dart` en un proyecto Flutter con
  `cloud_firestore` y `fake_cloud_firestore` (dev) y ajusta los imports `package:`.
- `firestore_rules_test.mjs`: pruebas de `firebase/firestore.rules` en el emulador:
  ```bash
  npm i firebase-tools @firebase/rules-unit-testing firebase
  npx firebase emulators:exec --only firestore --project demo-mp "node tests/firestore_rules_test.mjs"
  ```
