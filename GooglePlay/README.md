# Publishing ReadZen on Google Play

What is left to do, in order. It works the same way as for Blunder Guard and Cloudsit: the
developer account exists, and the app is signed on your own computer. Last changed on
30 December 2026; follow Play Console where it says something else.

## Already done

- App ID `com.itflyingstart.readzen`. It is fixed after the first upload.
- Version `1.10.0+15`, for Android 7 and later, made for Android 16 (API 36).
- Privacy policy: in the app under **Settings > About**, and in
  [docs/PRIVACY.md](../docs/PRIVACY.md) for the store link.
- Store texts, release notes, screenshots, icon and feature graphic in English and Dutch:
  the folder [store](../store).
- The licence, [GPL-3.0](../LICENSE), and the origin of everything in the app:
  [docs/ASSETS.md](../docs/ASSETS.md).

## 1. Create the signing key

ReadZen gets a key of its own. Run this in your own terminal. It asks for a password and a name:

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -v -keystore "$env:USERPROFILE\keys\readzen-upload.jks" -keyalg RSA -keysize 4096 -validity 10000 -alias upload
```

- [ ] Copy the example file, then open the copy in a text editor and fill in your user name in the
      path and the password, twice:

```powershell
Copy-Item android\key.properties.example android\key.properties
```

- [ ] Save the `.jks` file and the password in a second safe place, such as a password manager.

Git ignores both files. Never share them.

## 2. Build the signed app

```powershell
flutter build appbundle --release
```

- [ ] Check who signed it. "Owner" must show your name, not "Android Debug":

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -printcert -jarfile build\app\outputs\bundle\release\app-release.aab
```

Upload `build\app\outputs\bundle\release\app-release.aab`.

## 3. Create the app in Play Console

- [ ] Choose **Create app** and fill in:

| Question | Answer |
|---|---|
| App name | ReadZen: Calm Ebook Reader |
| Default language | English (United States) |
| App or game | App |
| Free or paid | Free. A free app can never become a paid app |

- [ ] Fill in the store listing in English, then add Dutch as a translation:

| Field | English | Dutch |
|---|---|---|
| App name | [title.txt](../store/en-US/title.txt) | [title.txt](../store/nl-NL/title.txt) |
| Short description | [short_description.txt](../store/en-US/short_description.txt) | [short_description.txt](../store/nl-NL/short_description.txt) |
| Full description | [full_description.txt](../store/en-US/full_description.txt) | [full_description.txt](../store/nl-NL/full_description.txt) |
| Phone screenshots, in order | [screenshots](../store/en-US/screenshots) | [screenshots](../store/nl-NL/screenshots) |
| Icon | [icon-512.png](../store/icon-512.png) | The same |
| Feature graphic | [feature-graphic.png](../store/feature-graphic.png) | The same |

- [ ] Choose the category **Books & Reference** and enter the public contact address.
- [ ] Fill in the forms on the **App content** page. These are suggestions: the developer declares
      them, so check each answer.

| Form | Suggested answer |
|---|---|
| Privacy policy | `https://github.com/ItFlyingStart/readzen/blob/main/docs/PRIVACY.md` |
| Ads | No |
| App access | Everything is available without signing in |
| Content rating | Reference or utility app. No violence, chat, purchases, gambling or location |
| Target audience | 18 and over is simplest, or 13 and over. Younger groups fall under the Families policy |
| Data safety | The app does not collect or share user data. Recordings stay on the phone, and that does not count as collecting |
| Health apps | The breaks and breathing exercises fit "Stress management, relaxation, mental acuity" |
| News, financial or government app | No |

## 4. Internal test

- [ ] Go to **Test and release > Testing > Internal testing** and create a release. Accept
      **Play App Signing** and upload the `.aab` file.
- [ ] Release notes: [English](../store/en-US/release_notes.txt) and
      [Dutch](../store/nl-NL/release_notes.txt).
- [ ] Add your own Google address as a tester, open the test link on your phone and install the app.
- [ ] Import a few books, listen, record a paragraph, and take a break with sound.

Versions of ReadZen from before 1.9.0 have another app ID. Android shows them as a second ReadZen,
with its own books. Remove the old one when the new one has everything you need: books, notes and
progress do not move by themselves.

## 5. Publish

- [ ] If the **Dashboard** shows **Apply for production**, Google first wants a closed test with at
      least 12 people for 14 days in a row. If you can create a release under **Production**, skip it.
- [ ] Go to **Production**, choose the countries, create a release with the tested build, and send it
      for review.
- [ ] Put the tag `v1.9.0` on the source, so that everyone can see which code belongs to the app.

## Every update

1. Raise `version` in `pubspec.yaml`. The number after `+` must go up with each upload.
2. Run all checks. After a change on the screen, make new pictures with an emulator:

```powershell
python tool/release/store_pictures.py emulator-5554 en
```

3. Build and upload as in step 2, first to internal testing and then to production.

## Google's own pages

- [Prepare your app for review](https://support.google.com/googleplay/android-developer/answer/9859455?hl=en)
- [Testing rules for new personal accounts](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
- [Health apps](https://support.google.com/googleplay/android-developer/answer/13996367?hl=en)
