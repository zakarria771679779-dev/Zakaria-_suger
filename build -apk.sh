name: Build APK

on:
  push:
    branches: [ "main" ]
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: actions/setup-java@v4
        with:
          distribution: 'temurin'
          java-version: '17'

      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.24.5'
          channel: 'stable'

      - name: Build APK
        run: bash build_apk.sh

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: Zakaria-Sugar-APK
          path: build/app/outputs/flutter-apk/app-release.apk
