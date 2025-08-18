# ExploreDAO Firebase Setup Guide

**Founded January 8th, 2022**

This guide will help you deploy the ExploreDAO website to Firebase Hosting and configure the iOS app to connect to your Firebase project "exploredao".

## 🚀 Quick Start

1. **Install Firebase CLI**: `npm install -g firebase-tools`
2. **Login to Firebase**: `firebase login`
3. **Set Project**: `firebase use exploredao`
4. **Deploy Website**: `./website/deploy.sh`
5. **Configure iOS App**: Add your Firebase configuration files

## 📋 Prerequisites

- Firebase project "exploredao" created
- Firebase CLI installed
- Node.js and npm
- Python 3.8+
- Xcode 15+ (for iOS development)

## 🔧 Firebase Project Setup

### 1. Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Create a project"
3. Enter project name: `exploredao`
4. Enable Google Analytics (optional)
5. Click "Create project"

### 2. Enable Services

#### Firebase Hosting
1. In Firebase Console, go to "Hosting"
2. Click "Get started"
3. Choose "Use an existing project" if prompted
4. Set public directory to `public`
5. Configure as single-page app: `Yes`
6. Don't overwrite `index.html` if it exists

#### Firestore Database
1. Go to "Firestore Database"
2. Click "Create database"
3. Choose "Start in test mode" (we'll secure it later)
4. Select location closest to your users
5. Click "Done"

#### Firebase Storage
1. Go to "Storage"
2. Click "Get started"
3. Choose "Start in test mode"
4. Select location closest to your users
5. Click "Done"

#### Firebase Authentication
1. Go to "Authentication"
2. Click "Get started"
3. Go to "Sign-in method"
4. Enable "Anonymous" authentication
5. Enable "Custom" authentication for Web3 wallets

## 🌐 Website Deployment

### 1. Configure Environment Variables

1. Copy `website/env.template` to `website/.env`
2. Fill in your Firebase API keys:

```bash
# Firebase Configuration
FIREBASE_API_KEY=your_actual_api_key_here
FIREBASE_AUTH_DOMAIN=exploredao.firebaseapp.com
FIREBASE_PROJECT_ID=exploredao
FIREBASE_STORAGE_BUCKET=exploredao.appspot.com
FIREBASE_MESSAGING_SENDER_ID=your_messaging_sender_id_here
FIREBASE_APP_ID=your_firebase_app_id_here
FIREBASE_MEASUREMENT_ID=your_measurement_id_here

# Website Configuration
FLASK_SECRET_KEY=your_secure_secret_key_here
FLASK_ENV=production
FLASK_DEBUG=false
```

### 2. Install Dependencies

```bash
cd website
pip install -r requirements.txt
```

### 3. Deploy to Firebase

```bash
# Make deploy script executable
chmod +x deploy.sh

# Run deployment
./deploy.sh
```

The script will:
- Install Firebase CLI if needed
- Authenticate with Firebase
- Deploy to Firebase Hosting
- Deploy Firestore security rules
- Deploy Storage security rules

### 4. Verify Deployment

After deployment, your website will be available at:
- **Primary URL**: https://exploredao.web.app
- **Alternative URL**: https://exploredao.firebaseapp.com

## 📱 iOS App Configuration

### 1. Download Firebase Configuration

1. In Firebase Console, go to Project Settings
2. Click "Add app" → iOS
3. Enter Bundle ID: `com.exploredao.ios`
4. Download `GoogleService-Info.plist`

### 2. Configure Xcode Project

1. Open your Xcode project
2. Drag `GoogleService-Info.plist` into your Xcode project
3. Make sure it's added to your target
4. Add Firebase SDK dependencies to your project

### 3. Install Firebase iOS SDK

Add these to your Xcode project dependencies:

```swift
// In your Package.swift or via SPM
dependencies: [
    .package(url: "https://github.com/firebase/firebase-ios-sdk.git", from: "10.0.0")
]

// Target dependencies
targets: [
    .target(
        name: "ExploreDAO",
        dependencies: [
            .product(name: "FirebaseAuth", package: "firebase-ios-sdk"),
            .product(name: "FirebaseFirestore", package: "firebase-ios-sdk"),
            .product(name: "FirebaseStorage", package: "firebase-ios-sdk"),
            .product(name: "FirebaseAnalytics", package: "firebase-ios-sdk")
        ]
    )
]
```

### 4. Initialize Firebase in iOS App

1. Add `FirebaseManager.swift` to your project
2. Update `ExploreDAOApp.swift` to initialize Firebase:

```swift
import SwiftUI
import Firebase

@main
struct ExploreDAOApp: App {
    init() {
        FirebaseApp.configure()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(FirebaseManager.shared)
        }
    }
}
```

### 5. Update NetworkManager

Replace the mock backend calls with Firebase calls:

```swift
// In NetworkManager.swift, replace HTTP calls with Firebase calls
func discoverLocations(latitude: Double, longitude: Double, radius: Double) async throws -> [Location] {
    return try await FirebaseManager.shared.discoverLocations(
        latitude: latitude,
        longitude: longitude,
        radius: radius
    )
}
```

## 🔐 Security Configuration

### 1. Firestore Security Rules

The deployment script will deploy the security rules from `firestore.rules`. These rules ensure:

- Users can only read/write their own profiles
- Locations are publicly readable but only authenticated users can create
- NFTs are publicly readable but only owners can modify
- Discovery sessions are private to users

### 2. Storage Security Rules

Storage rules from `storage.rules` ensure:

- Profile images are publicly readable
- Location and NFT images are publicly readable
- Only authenticated users can upload files
- File size and type validation

### 3. Environment Variables

**IMPORTANT**: Never commit your `.env` file to version control. It contains sensitive API keys.

Add to `.gitignore`:
```gitignore
# Environment variables
.env
*.env
.env.local
.env.production

# Firebase service account keys
serviceAccountKey.json
GoogleService-Info.plist
```

## 🧪 Testing

### 1. Test Website

1. Visit your deployed website
2. Test location discovery
3. Test NFT generation
4. Verify Firebase integration

### 2. Test iOS App

1. Run the app in Xcode simulator
2. Test Firebase authentication
3. Test location discovery
4. Test NFT creation and storage

## 📊 Monitoring

### 1. Firebase Console

Monitor your app in Firebase Console:
- **Analytics**: User engagement and app performance
- **Crashlytics**: App crashes and errors
- **Performance**: App performance metrics
- **Firestore**: Database usage and performance

### 2. Logs

Check Firebase Functions logs for backend operations:
```bash
firebase functions:log
```

## 🚨 Troubleshooting

### Common Issues

1. **Firebase not initialized**
   - Ensure `GoogleService-Info.plist` is in your Xcode project
   - Check that `FirebaseApp.configure()` is called

2. **Permission denied errors**
   - Verify Firestore security rules are deployed
   - Check user authentication status

3. **Website not loading**
   - Verify Firebase Hosting deployment
   - Check Firebase Console for errors

4. **iOS app crashes**
   - Check Xcode console for error messages
   - Verify Firebase SDK versions are compatible

### Getting Help

- Check [Firebase Documentation](https://firebase.google.com/docs)
- Review [Firebase iOS SDK Guide](https://firebase.google.com/docs/ios/setup)
- Check Firebase Console for error logs

## 🔄 Updates and Maintenance

### 1. Update Website

```bash
cd website
git pull origin main
./deploy.sh
```

### 2. Update iOS App

1. Pull latest changes
2. Update Firebase SDK if needed
3. Test thoroughly before release

### 3. Monitor Costs

- Firestore: Monitor read/write operations
- Storage: Monitor storage usage
- Hosting: Monitor bandwidth usage

## 📈 Next Steps

1. **Custom Domain**: Set up a custom domain for your website
2. **SSL Certificate**: Firebase provides automatic SSL
3. **CDN**: Firebase Hosting includes global CDN
4. **Analytics**: Enable Firebase Analytics for insights
5. **Push Notifications**: Add Firebase Cloud Messaging
6. **A/B Testing**: Use Firebase Remote Config

## 📞 Support

For technical support:
- Check Firebase Console logs
- Review this setup guide
- Consult Firebase documentation
- Contact the ExploreDAO development team

---

**Remember**: Keep your API keys secure and never commit them to version control. The `.env` file and `GoogleService-Info.plist` contain sensitive information that should be kept private.
