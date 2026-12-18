# xs2a-react-native

Integrate XS2A from Tink Germany into your React Native App.
This React Native SDK is a wrapper of [xs2a-ios](https://github.com/FinTecSystems/xs2a-ios) and [xs2a-android](https://github.com/FinTecSystems/xs2a-android).

> [!IMPORTANT]
> **Upgrading to v4:** Requires React Native 0.89 or newer and migrates iOS integration from CocoaPods to Swift Package Manager. Existing CocoaPods apps must migrate with `npx react-native spm add --deintegrate`. See [Installation](#installation).

## Requirements

- iOS Version >= 15.1 (follows the minimum of your React Native version)
- React Native >= 0.89.0
- Android `minSdkVersion` >= 24
- Kotlin >= 2.3 (Android)
- Bundled native SDKs: `XS2AiOS` 2.3.4 and `com.fintecsystems:xs2awizard` 6.2.4

## Installation

```sh
npm install @fintecsystems/xs2a-react-native --save
```

### iOS (Swift Package Manager)
```sh
cd ios
npx react-native spm
```

For an existing CocoaPods app, use `npx react-native spm add --deintegrate` from its `ios` directory to remove the CocoaPods integration and set up Swift packages.

### Android

#### Kotlin version

The bundled Android SDK (`com.fintecsystems:xs2awizard`) is built with Kotlin 2.4, so your app has to compile with **Kotlin 2.3 or newer**. Older compilers fail with `Module was compiled with an incompatible version of Kotlin`.

In your root `android/build.gradle`, set the Kotlin version and pin the Kotlin Gradle plugin to it. The React Native Gradle plugin otherwise resolves its own, older Kotlin version:

```groovy
buildscript {
    ext {
        kotlinVersion = "2.4.10" // 2.3.0 or newer
    }
    dependencies {
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:${kotlinVersion}")
    }
}
```

If you use other Kotlin compiler plugins (KSP, kapt, Hilt, Compose, ...), update them to versions that match your Kotlin version.

#### SDK versions

Make sure that your app's `minSdkVersion` is **24 or higher**, `compileSdkVersion` is **37 or higher**, and `targetSdkVersion` is **37 or higher**. The Android SDK also requires a current Android Gradle Plugin (the library itself is built with AGP 9.3). Remove a legacy `buildToolsVersion` pin if it is older than your `compileSdkVersion` requires.

`android/build.gradle`
```groovy
buildscript {
    ext {
        minSdkVersion = 24 // Upgrade if needed
        compileSdkVersion = 37 // Upgrade if needed
        targetSdkVersion = 37 // Upgrade if needed
        kotlinVersion = "2.4.10"
    }
}
```

Since Android 12 (API Level 31) you need to add `android:exported` to the activity in your `AndroidManifest.xml`, and the app needs the `INTERNET` permission. The wizard needs a current `Activity`, so it must be rendered inside your `MainActivity` (a `FragmentActivity`/`ComponentActivity`, as in the default React Native template).

`android/app/src/main/AndroidManifest.xml`
```xml
<uses-permission android:name="android.permission.INTERNET" />

<activity
  android:name=".MainActivity"
  android:exported="true" <!--Add this line-->
  android:launchMode="singleTask"
  android:windowSoftInputMode="adjustResize">
```

Multiple wizard views can be used in one app; each view keeps its own session state.

## Usage

```jsx
import Xs2aReactNativeViewManager from "@fintecsystems/xs2a-react-native";

// ...

<Xs2aReactNativeViewManager
  style={{ width: '100%', height: '100%' }}
  wizardSessionKey="YOUR_WIZARD_SESSION_KEY"
  language="de | en | fr | it | es"
  onSuccess={({ nativeEvent: { credentials } }) => {
    // e.g. redirect to success screen

    // 'credentials' is only provided for XS2A.API sessions
    // with sync_mode = shared
    console.log('Success');
  }}
  onAbort={() => {
    // e.g. redirect to abort screen
    console.log('Abort');
  }}
  onNetworkError={() => {
    // e.g. redirect to error screen
    console.log('Network error');
  }}
  onStep={({ nativeEvent: { newStep } }) => {
    // Called whenever the wizard moves to a new step. Optional to implement.
    console.log(newStep);
  }}
  onBackButtonTapped={({ nativeEvent: { currentStep } }) => {
    // Called when the back button was tapped. Optional to implement.
    // currentStep can be any of "login", "tan", "account", "bank" or empty string ("")
  }}
  onSessionError={({ nativeEvent: { errorCode, recoverable } }) => {
    /**
    Session errors occur during a session.
    Implementation of the different cases below is optional.
    No action needs to be taken for them, in fact we recommend
    to let the user handle the completion of the session until one of the above .success or .failure cases is called.
    You can however use below cases for measuring purposes.
    NOTE: Should you decide to do navigation to different screens based on below cases, you should only do so
    in case of the recoverable parameter being false, otherwise the user can still finish the session.
    */
    // Detailed error descriptions can be found here: https://github.com/FinTecSystems/xs2a-ios#configure-and-present-the-view
    console.log(errorCode, recoverable);
  }}
  // All styles are optional. For all available properties, refer to Xs2aReactNativeStyleProvider.
  // Android only: onTintColor, errorColor, surfaceColor, onSurfaceColor,
  // loadingIndicatorBackgroundColor, connectionStatusBannerBackgroundColor,
  // connectionStatusBannerTextColor.
  styleProvider={{
    tintColor: '#ff0000',
    logoVariation: 'STANDARD',
    backgroundColor: '#ffffff',
    textColor: '#000000',
    inputBackgroundColor: '#059392',
    inputBorderRadius: 15,
    inputTextColor: '#000000',
    placeholderColor: '#dddddd',
    buttonBorderRadius: 9,
    submitButtonStyle: {
      textColor: '#000000',
      backgroundColor: '#dddddd',
    },
    backButtonStyle: {
      textColor: '#000000',
      backgroundColor: '#dddddd',
    },
    abortButtonStyle: {
      textColor: '#000000',
      backgroundColor: '#dddddd',
    },
    restartButtonStyle: {
      textColor: '#000000',
      backgroundColor: '#dddddd',
    },
    alertBorderRadius: 12,
    errorStyle: {
      textColor: '#000000',
      backgroundColor: '#dddddd',
    },
    warningStyle: {
      textColor: '#000000',
      backgroundColor: '#dddddd',
    },
    infoStyle: {
      textColor: '#000000',
      backgroundColor: '#dddddd',
    },
  }}
/>
```

### Encryption Export Compliance Information

When uploading your app to App Store Connect, Apple typically wants to know some information on whether your app uses encryption and if it qualifies for an exemption
under Category 5, Part 2 of the U.S. Export Administration Regulations. This SDK *does* qualify for such exemption, namely article `(d)`:

> Specially designed and limited for banking use or "money transactions"

Please note, that this only applies to this SDK and the corresponding `XS2AiOSNetService`, but not to any other parts of your app, which might not qualify
for such exemptions and you might have to reconsider how to answer that dialog.

### License

Please note that this mobile SDK is subject to the MIT license. MIT license does not apply to the logo of Tink Germany GmbH, the terms of use and the privacy policy of Tink Germany GmbH. The license terms of the logo of Tink Germany GmbH, the terms of use and the privacy policy of Tink Germany GmbH are included in the LICENSE as Tink Germany LICENSE.
