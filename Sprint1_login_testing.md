# Testing Login Screen - Quick Start

## What to Test (Sprint 1)

### 1. UI Test
Visit `http://localhost:8080/` to preview the login screen. Look for:
- ✅ Email field
- ✅ Password field  
- ✅ Login button
- ✅ Loading indicator (during auth)
- ✅ Error messages (when login fails)

### 2. Functional Test
```bash
cd /Users/prave/Desktop/repogent
flutter pub get  # Install dependencies
flutter run       # Launch app with login screen
```

### 3. Firebase Auth Test

#### Prerequisites:
1. **Create Firebase Project**: https://console.firebase.google.com
2. **Add test users** to Firestore `users` collection:

   **Teacher (T001):**
   ```json
   {
     "name": "Prof. Sarah Johnson",
     "role": "teacher",
     "employeeId": "T001",
     "department": "Computer Science",
     "section": "CS301",
     "deviceId": "device_001"
   }
   ```

   **Student (S001):**
   ```json
   {
     "name": "Student A",
     "role": "student",
     "rollNo": "S001",
     "department": "Computer Science",
     "section": "CS301",
     "deviceId": "device_002"
   }
   ```

#### Test Steps:
1. **Test 1 - Valid Login:**
   - Current: Add "user1@student.com" / "password" (will fail without Firebase)
   - Expected: Should login and navigate to student dashboard
   
2. **Test 2 - Invalid Login:**
   - Use any wrong credentials
   - Expected: Show error message "Login failed: Invalid credentials"

3. **Test 3 - Loading State:**
   - Enter valid credentials
   - Expected: Show circular progress indicator

### 4. Auto-Scroll Test
Quick test: Enter invalid credentials and verify error appears.

### 5. Connection Test
**Interface Check:**
```
/* The UI should render quickly without errors */
```

### 6. Viewport Test
**Mobile/Phone orientation:**
```
/* Should be responsive on mobile devices */
```

## Current Implementation

The login screen is fully built with:
- ✅ Email/password input with validation
- ✅ Loading state handling
- ✅ Error message display
- ✅ Firebase Auth integration
- ✅ Role detection (student vs teacher)
- ✅ Navigation to appropriate dashboard

## Firebase Setup

**What's missing:**
- Firebase project configuration (google-services.json)
- Firestore permissions
- Authentication rules
- Firebase Cloud Functions (for later sprints)

**Workaround for pilot:**
Use mock Firebase or skip actual login to test UI navigation.

## Launch Instructions

### Command Line:
```bash
flutter run -d chrome  # Desktop browser preview
flutter run -d android-debug  # Android emulator
flutter run -d ios  # iOS simulator
```

### Flutter Docs:
Add `flutter_lints` for code quality

### Phone Testing:
1. Install Android Studio or VS Code
2. Connect USB device
3. Enable "Developer Options" on device
4. Allow USB debugging
5. Run `flutter run -d <device-id>`
