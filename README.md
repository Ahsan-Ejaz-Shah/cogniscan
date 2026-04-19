# CogniScan - AI-Powered Learning Disability Detection App

<p align="center">
  <img src="assets/images/logo.png" alt="CogniScan Logo" width="200"/>
</p>

## 📱 About CogniScan

CogniScan is an AI-powered mobile application developed to detect early signs of dyslexia and dysgraphia through automated handwriting analysis. The app provides an affordable and intelligent screening solution that identifies writing-based learning challenges and supports early intervention through AI-based assessment and personalized learning support.

## ✨ Features

### 🔐 User & Role Management
- Self-registration for students, parents, and psychiatrists
- Role-based access control
- Child-parent linking system

### 🧠 AI-based Diagnostic Module
- Initial screening test
- Dyslexia test
- Dysgraphia test
- AI handwriting analysis via image/text input
- Instant results with severity level indicators

### 📚 Exercise Recommendation System
- AI-based recommendation model using Decision Tree classifier
- Personalized exercises based on detected difficulties
- Adaptive difficulty levels

### 📊 Progress Tracking & Analytics
- Regular retesting and progress input
- Visual analytics for parents and psychiatrists
- Weekly, monthly, and yearly progress views

### 📅 Appointment & Consultation Module
- Parents can schedule appointments with psychiatrists
- Psychiatrists can update treatment notes and feedback
- In-app communication

### 💳 Payment Gateway (Coming Soon)
- Bookings for psychiatrist sessions
- In-app purchases for advanced features

### ⚙️ Admin Panel
- Approve psychiatrists
- Manage users, exercises, tests, and reports

## 🛠️ Tech Stack

- **Frontend**: Flutter 3.x
- **Backend**: Firebase
  - Firebase Authentication
  - Cloud Firestore
  - Firebase Storage
- **State Management**: Provider
- **AI/ML**: TensorFlow Lite (for on-device inference)

## 📋 Prerequisites

Before running this project, make sure you have:

- Flutter SDK (3.10.0 or higher)
- Dart SDK (3.0.0 or higher)
- Android Studio / VS Code
- Firebase account

## 🚀 Getting Started

### 1. Clone the Repository

```bash
cd C:\FYP\cogniscan
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Configure Firebase

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Create a new project named "CogniScan"
3. Enable the following services:
   - Authentication (Email/Password)
   - Cloud Firestore
   - Storage

4. Install FlutterFire CLI:
```bash
dart pub global activate flutterfire_cli
```

5. Configure Firebase:
```bash
flutterfire configure --project=your-project-id
```

This will automatically generate the `firebase_options.dart` file.

### 4. Run the App

```bash
# For development
flutter run

# For release build
flutter build apk --release
```

## 📁 Project Structure

```
lib/
├── config/              # App configuration
├── core/
│   ├── constants/       # App colors, strings, assets
│   ├── theme/           # App theme
│   ├── utils/           # Utility functions
│   └── widgets/         # Reusable widgets
├── models/              # Data models
├── providers/           # State management
├── screens/
│   ├── auth/            # Authentication screens
│   ├── dashboard/       # Dashboard screens
│   ├── diagnostic/      # Diagnostic test screens
│   ├── exercises/       # Exercise screens
│   ├── progress/        # Progress tracking
│   ├── appointments/    # Appointment booking
│   ├── admin/           # Admin panel
│   └── profile/         # Profile screens
├── services/            # Firebase services
├── firebase_options.dart
└── main.dart
```

## 🎨 Design System

### Colors
- **Primary**: Teal (#0D9488) - Trust and calm
- **Secondary**: Coral (#F97316) - Energy and engagement
- **Accent**: Purple (#8B5CF6) - Creativity

### Typography
- **Font Family**: Poppins
- Weights: Light (300), Regular (400), Medium (500), SemiBold (600), Bold (700)

## 📱 Screenshots

| Login | Dashboard | Tests | Progress |
|-------|-----------|-------|----------|
| ![Login](screenshots/login.png) | ![Dashboard](screenshots/dashboard.png) | ![Tests](screenshots/tests.png) | ![Progress](screenshots/progress.png) |

## 🔒 Security

- All user data is encrypted
- Secure Firebase Authentication
- Role-based access control
- HIPAA-compliant data handling practices

## 📄 License

This project is developed as a Final Year Project (FYP) and is intended for educational purposes.

## 👥 Team

- **Project**: CogniScan
- **Type**: Final Year Project (FYP)
- **Institution**: [Your Institution Name]

## 🤝 Contributing

This is an academic project. Contributions are welcome for learning purposes.

## 📞 Support

For support, please contact the project team or raise an issue in the repository.

---

<p align="center">Made with ❤️ for children with learning difficulties</p>
