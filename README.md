## **Neo One Messaging Application**

**Repository:** [`neo_message_app`](https://gitlab.int.neonebula.com.au/arxlan40/neo_message_app/-/tree/windows_app?ref_type=heads)


## **1. Introduction**

The **Neo One Messaging Application** is built for **Neo One**, a pocket-sized hardware device that creates an **unbreachable, distributed private cloud**. Unlike conventional systems, Neo One enables **secure peer-to-peer messaging and storage without data centres** — keeping communication **off the grid and out of reach**.

This application provides the messaging layer of the Neo One ecosystem, supporting **real-time text, media, and file exchange** with defense-grade security, ensuring that user data remains **fully private and always under their control**.

***


## **2. Project Overview**

### **2.1 Purpose and Goals**

The primary goal of Neo One is to deliver a **secure messaging application** that allows private cloud users to exchange messages, files, and media without relying on public chat platforms.


### **2.2 Key Features**

- Secure **text messaging**.
- **Video messaging** with playback support
- **File sharing** (documents, images, videos, audio).
- Built-in **media viewer** for audio, video, and image files.
- **Contact list integration** for managing private communications.
- **Real-time messaging** support.
- **Offline message handling**
  - Messages are securely stored locally when the device is offline
  - Messages are automatically sent to the server once connectivity is restored
- **Audio messaging**
  - Fully developed feature
  - Currently works when **headphones are connected** due to OS-level audio handling behavior

***


## **3. Current Status**

- All major messaging, media, and file-sharing features are fully implemented.
- The application has been **upgraded from Android 14 to Android 16**.
- Full testing has been completed after the Android 16 upgrade.
- **Audio messaging is now available** (with headphone dependency).
- Backend integration is currently in progress:
  - **Database:** Firebase (temporary / dummy setup)
  - **Storage:** Supabase (temporary / dummy setup)
- Migration to a **dedicated backend server** is planned once backend development is finalized.

***


## **4. Technical Details**

### **4.1 Technology Stack**

- **Frontend Application:** Flutter (version 3+)
- **Programming Language:** Dart
- **Target Platform:** Android (other OS support will be added as required)
- **Backend (Temporary):** Firebase (database) + Supabase (storage)
- **Architecture Pattern:** MVVM (Model-View-ViewModel)
- **Version Control:** GitLab


### **4.2 Dependencies and Requirements**

- Flutter 3.0+
- Dart SDK
- Android Studio (or compatible IDE with Flutter support)
- Git (for repository management)

***


## **5. Installation and Configuration**

### **5.1 Installation Steps**

1. Install Flutter (version 3 or higher) and Dart SDK.
2. Install Android Studio or VS Code with Flutter/Dart extensions.
3. Clone the repository:

<!---->

    git clone https://gitlab.int.neonebula.com.au/[your-username]/neo_message_app.git

4. Navigate to the project directory and fetch dependencies:\
   &#x20;`flutter pub get`
5. Run the project on an Android emulator or physical device:\
   &#x20;`flutter run`


### **5.2 Configuration**

- Ensure Flutter and Dart paths are correctly set in the system environment.
- Connect an Android device or launch an emulator before execution.

***


## **6. Contribution and Workflow**

### **6.1 Branching Model**

- **Main Branch:** Contains the code for the linux application which we were doing in the past.
- **Windows\_App Branch:** Current active branch for the Android application.


### **6.2 Workflow**

- Direct code push to branches (Pull Request process not in use).


### **6.3 Code Guidelines**

- Naming convention: `abc_xyz` format.

***


## **7. Future Roadmap**

- Backend integration with dedicated server infrastructure.
- Support for **additional platforms** (iOS, Windows, Linux) as required.
- Activation of **audio messaging** feature after OS-level sound issue resolution.
- Continuous enhancements based on organizational and user requirements.

***


## **8. References**

- [Flutter Documentation](https://docs.flutter.dev/)
