/// Firebase Configuration Guide for CogniScan
/// 
/// Follow these steps to configure Firebase for your project:
/// 
/// 1. Go to https://console.firebase.google.com/
/// 2. Create a new project named "CogniScan" or similar
/// 3. Enable the following Firebase services:
///    - Authentication (Email/Password)
///    - Cloud Firestore
///    - Storage (for handwriting images)
/// 
/// 4. Install FlutterFire CLI:
///    ```
///    dart pub global activate flutterfire_cli
///    ```
/// 
/// 5. Configure Firebase for your Flutter project:
///    ```
///    flutterfire configure --project=your-project-id
///    ```
///    This will generate the proper firebase_options.dart file
/// 
/// 6. For Android:
///    - Download google-services.json from Firebase Console
///    - Place it in android/app/
///    - Add the following to android/build.gradle:
///      ```
///      dependencies {
///        classpath 'com.google.gms:google-services:4.4.0'
///      }
///      ```
///    - Add to android/app/build.gradle at the bottom:
///      ```
///      apply plugin: 'com.google.gms.google-services'
///      ```
/// 
/// 7. For iOS:
///    - Download GoogleService-Info.plist from Firebase Console
///    - Add it to ios/Runner/ using Xcode
/// 
/// 8. For Web:
///    - Copy the Firebase config from Firebase Console
///    - Update the web/index.html file
/// 
/// Firestore Security Rules:
/// ```
/// rules_version = '2';
/// service cloud.firestore {
///   match /databases/{database}/documents {
///     // Users collection
///     match /users/{userId} {
///       allow read: if request.auth != null;
///       allow write: if request.auth.uid == userId;
///     }
///     
///     // Test results
///     match /testResults/{resultId} {
///       allow read: if request.auth != null && 
///         (resource.data.userId == request.auth.uid ||
///          get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'parent' ||
///          get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'psychiatrist' ||
///          get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin');
///       allow create: if request.auth != null;
///       allow update, delete: if request.auth.uid == resource.data.userId;
///     }
///     
///     // Exercises
///     match /exercises/{exerciseId} {
///       allow read: if request.auth != null;
///       allow write: if get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
///     }
///     
///     // Exercise progress
///     match /exerciseProgress/{progressId} {
///       allow read, write: if request.auth != null && 
///         (resource.data.userId == request.auth.uid ||
///          get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role in ['parent', 'psychiatrist', 'admin']);
///     }
///     
///     // Appointments
///     match /appointments/{appointmentId} {
///       allow read: if request.auth != null &&
///         (resource.data.parentId == request.auth.uid ||
///          resource.data.psychiatristId == request.auth.uid ||
///          get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin');
///       allow create: if request.auth != null;
///       allow update: if request.auth != null &&
///         (resource.data.parentId == request.auth.uid ||
///          resource.data.psychiatristId == request.auth.uid);
///     }
///   }
/// }
/// ```
/// 
/// Storage Security Rules:
/// ```
/// rules_version = '2';
/// service firebase.storage {
///   match /b/{bucket}/o {
///     match /handwriting/{userId}/{fileName} {
///       allow read: if request.auth != null;
///       allow write: if request.auth.uid == userId;
///     }
///     match /profiles/{userId}/{fileName} {
///       allow read: if request.auth != null;
///       allow write: if request.auth.uid == userId;
///     }
///   }
/// }
/// ```

class FirebaseConfig {
  // Collection names
  static const String usersCollection = 'users';
  static const String testResultsCollection = 'testResults';
  static const String exercisesCollection = 'exercises';
  static const String exerciseProgressCollection = 'exerciseProgress';
  static const String appointmentsCollection = 'appointments';
  
  // Storage paths
  static const String handwritingStoragePath = 'handwriting';
  static const String profilesStoragePath = 'profiles';
}


