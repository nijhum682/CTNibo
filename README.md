# CTNibo 📚

### Classroom and CT Room Booking Application

CTNibo is a SwiftUI-based iOS application designed to simplify classroom and CT room booking at **Khulna University of Engineering & Technology (KUET)**. It is developed for Class Representatives (CRs) and Assistant Class Representatives (ACRs) of CSE batches 2k22, 2k23, 2k24, and 2k25.

The application allows authorized users to reserve one or multiple CT rooms, schedule recurring weekly classes, check room availability, and manage bookings through a simple and interactive interface.

---

## ✨ Features

### 1. User Authentication
- User registration with Name, Username, Roll Number, Role, Batch, Email, and Password.
- Login using Username and Password.
- Password visibility toggle (Show/Hide).
- Unique username validation.
- Persistent login session.
- Batch-based user information and access control.

### 2. Dashboard
- Personalized welcome screen.
- Displays user's name, batch, and role.
- Quick access to booking features.
- Navigation to My Bookings, Room Availability, Profile, and Logout.

### 3. CT Room Booking
- Select booking date, start time, and end time.
- View the availability of all nine rooms.
- Select one or multiple available rooms.
- Display selected room count and booking summary.
- Confirm bookings through a secure booking process.

### 4. Multiple Room Booking
- Reserve multiple rooms for a single CT session.
- All selected rooms share the same date and time.
- All rooms are grouped under one booking ID.
- Atomic booking: either all selected rooms are booked or none are booked.
- Prevents partial reservations when a room becomes unavailable.

### 5. Regular Class Booking
- Schedule recurring weekly classes.
- Enter course code, course name, teacher, batch, semester, day, and time.
- Select one classroom for each schedule.
- Automatically applies the booking throughout the selected semester.
- Prevents conflicting CT and regular class reservations.

### 6. Room Availability
- Check room availability for a selected date and time.
- Displays all rooms in a 3×3 grid.
- Considers both CT bookings and regular class schedules.

### 7. My Bookings
- View all bookings belonging to the user's batch.
- View bookings created by both CR and ACR.
- Separate CT bookings and regular class schedules.
- View booking details and status.
- Cancel eligible reservations.

### 8. Booking Cancellation
- Only the CR or ACR of the owning batch can cancel a booking.
- CT bookings can be cancelled before their starting time.
- Multiple-room CT bookings are cancelled together.
- Cancelled records are preserved for booking history.

### 9. Conflict Prevention
- Prevents CT vs CT conflicts.
- Prevents CT vs regular class conflicts.
- Prevents regular class vs regular class conflicts.
- Supports adjacent bookings without overlap.
- Revalidates availability before booking confirmation.
- Uses backend validation to prevent simultaneous double bookings.

### 10. Profile
- View personal information.
- Display username, roll number, email, batch, and role.
- View account information.

---

## 🏫 Available Rooms

CTNibo supports nine classrooms:

| Room | Room | Room |
|:---:|:---:|:---:|
| B-101 | B-102 | B-105 |
| B-306 | B-505 | B-501 |
| B-502 | D-401 | D-402 |

### Room Status Indicators

| Color | Meaning |
|---|---|
| 🟢 Green | Available |
| ⚫ Dark Grey/Black | Already Booked |
| 🔵 Blue | Selected |
| ⚪ Light Grey | Disabled |

---

## 🛠️ Technologies Used

| Technology | Purpose |
|---|---|
| Swift | Programming Language |
| SwiftUI | iOS User Interface |
| Firebase Authentication | User Registration and Login |
| Cloud Firestore | Database Management |
| Firebase Cloud Functions | Secure Booking Validation |
| MVVM | Application Architecture |

### Mobile Computing Lab Concepts

The project applies the following concepts covered in the Mobile Computing Lab:

- SwiftUI State Management
- `@State` and `@Binding`
- `ObservableObject` and `@Published`
- `@ObservedObject` and `@StateObject`
- `@EnvironmentObject`
- MVVM Architecture
- View Lifecycle and State Preservation
- `Codable`, `Decodable`, and `JSONDecoder`
- JSON Parsing and API Response Handling

---

## 🏗️ Application Architecture

CTNibo follows the **Model-View-ViewModel (MVVM)** architecture.

```text
CTNibo
│
├── Models
│   ├── User
│   ├── Room
│   ├── CTBooking
│   ├── ClassBooking
│   └── Semester
│
├── Views
│   ├── Authentication
│   ├── Dashboard
│   ├── CTBooking
│   ├── ClassBooking
│   ├── MyBookings
│   ├── RoomAvailability
│   └── Profile
│
├── ViewModels
│   ├── AuthViewModel
│   ├── CTBookingViewModel
│   ├── ClassBookingViewModel
│   ├── RoomAvailabilityViewModel
│   └── MyBookingsViewModel
│
├── Services
│   ├── FirebaseService
│   ├── AuthenticationService
│   └── BookingService
│
└── Components
    ├── CustomTextField
    ├── PasswordField
    ├── RoomCard
    ├── BookingCard
    └── CustomButton
```

---

## 🔥 Firebase Integration

Firebase is used for authentication, database storage, and secure booking operations.

### Firebase Services
- **Firebase Authentication:** Handles user accounts and authentication.
- **Cloud Firestore:** Stores user profiles, rooms, semesters, and bookings.
- **Cloud Functions:** Validates booking requests, checks conflicts, and handles secure booking operations.

### Main Firestore Collections

| Collection | Description |
|---|---|
| `users` | User profiles and account information |
| `usernames` | Unique username mapping |
| `rooms` | Classroom information |
| `ctBookings` | CT room reservations |
| `classBookings` | Recurring class schedules |
| `semesters` | Semester information and date boundaries |

Security rules and backend validation ensure that users can only perform authorized operations.

---

## ⚙️ Installation and Setup

### Prerequisites

- macOS
- Xcode
- Swift
- An Apple development environment
- A Firebase project

### 1. Clone the Repository

```bash
git clone <repository-url>
```

### 2. Open the Project

Open the CTNibo `.xcodeproj` or `.xcworkspace` file using Xcode.

### 3. Configure Firebase

1. Create a Firebase project in the Firebase Console.
2. Register the iOS application using its Bundle Identifier.
3. Download the `GoogleService-Info.plist` file.
4. Add the file to the CTNibo project in Xcode.
5. Enable Firebase Authentication.
6. Enable Cloud Firestore.
7. Configure the required Firebase Security Rules.
8. Deploy the required Cloud Functions.

### 4. Install Firebase SDK

In Xcode:

1. Open **File → Add Package Dependencies**.
2. Enter the Firebase iOS SDK repository:

   `https://github.com/firebase/firebase-ios-sdk`

3. Select the required Firebase packages, including Authentication and Firestore.
4. Add the packages to the CTNibo target.

### 5. Build and Run

Select an iPhone simulator or connected iOS device and click **Run** in Xcode.

---

## 🔐 Booking Rules

1. Only registered CRs and ACRs can create bookings.
2. Users can manage bookings belonging to their own batch.
3. Multiple CT rooms can be reserved under one booking group.
4. All selected rooms must be available for a booking to succeed.
5. Regular classes repeat weekly throughout the selected semester.
6. A room cannot have overlapping CT or regular class reservations.
7. Adjacent bookings are allowed when one booking ends exactly when another starts.
8. CT bookings stop blocking availability after their end time.
9. Only authorized users can cancel bookings.
10. Backend validation is responsible for preventing double bookings.

---

## 🎨 UI Design

CTNibo follows a clean and modern iOS design.

- Whitish background with light-grey surfaces.
- Deep blue/indigo primary accent color.
- Soft teal secondary accents.
- Rounded cards and interactive buttons.
- SF Pro/system font.
- Minimal icons and subtle animations.
- Color-coded room availability.

---

## 🚀 Future Improvements

- Push notifications for booking confirmation and cancellation.
- Admin dashboard for managing rooms and semesters.
- Booking history and activity tracking.
- Calendar-based class schedule visualization.
- Improved booking reminders.
- Additional room management features.

---

## 👥 Target Users

**Department:** Computer Science and Engineering (CSE), KUET

**Eligible Batches:**
- CSE 2k22
- CSE 2k23
- CSE 2k24
- CSE 2k25

**Authorized Roles:**
- Class Representative (CR)
- Assistant Class Representative (ACR)

---

## 📌 Project Status

**Development:** In Progress

CTNibo aims to provide a centralized, secure, and convenient classroom booking system for KUET CSE batches.

---

## 📄 License

This project is developed as an academic project for the Mobile Computing course. Licensing and distribution terms can be added according to the project requirements.
