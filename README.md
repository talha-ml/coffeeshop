# Talha's Premium Cafe ☕

A sophisticated, feature-rich Coffee Shop application built with **Flutter**, integrated with **Google Gemini AI** for a personalized barista experience and **Firebase** for robust backend services.

---

## 👤 Developer Profile
*   **Name:** M. Talha
*   **Registration Number:** SP23-BCS-086
*   **Program:** BS Computer Science

---

## 🌟 Key Features

### 🤖 "Alex" - AI Executive Barista
Powered by **Google Gemini AI**, Alex provides an elite customer service experience:
*   **Sophisticated Interaction:** Professional and welcoming tone tailored for a premium cafe.
*   **Expert Recommendations:** Suggests items from our curated menu including *Zafrani Saffron Coffee* and *Kashmiri Pink Tea*.
*   **Smart Filtering:** Custom logic to ensure clean, human-like responses by stripping AI reasoning/thought tags.

### ☕ Premium Menu & Experience
*   **Curated Selection:** Includes Signature Milk Tea, Kashmiri Pink Tea, Zafrani Saffron Coffee, Cardamom Latte, Kahwa, Cappuccino, Macchiato, and Affogato.
*   **Interactive Mini-Apps:**
    *   **Chai Brew Simulator:** A fun, interactive way to experience the brewing process.
    *   **Saffron Spin Wheel:** Gamified rewards system to earn loyalty points.
    *   **Order Tracking:** Real-time monitoring of your beverage preparation.

### 🔐 Backend & Security
*   **Authentication:** Secure Login and Sign-up via **Firebase Auth**.
*   **Real-time Database:** Order management and user profiles powered by **Cloud Firestore**.
*   **Digital Wallet:** Integrated transaction history and balance management.

---

## 🛠 Tech Stack

*   **Framework:** [Flutter](https://flutter.dev/) (v3.11.0+)
*   **AI Engine:** [Google Generative AI (Gemini)](https://ai.google.dev/)
*   **Backend:** [Firebase](https://firebase.google.com/) (Auth, Firestore)
*   **State Management:** [Provider](https://pub.dev/packages/provider)
*   **UI Components:** Google Fonts, Font Awesome, Lottie Animations, Shimmer.

---

## 📁 Project Structure

```text
lib/
├── models/         # Data models for Orders, Users, and Products
├── screens/        # UI Layers (AI Assistant, Rewards, Home, etc.)
├── services/       # Core Logic (GeminiService, DatabaseService)
├── providers/      # Application State Management
├── widgets/        # Custom Reusable UI Components
└── utils/          # Theme data and Constants
```

---

## 🚀 Installation & Setup

1.  **Clone the Repository:**
    ```bash
    git clone https://github.com/your-username/coffeeshop.git
    ```
2.  **Dependencies:**
    ```bash
    flutter pub get
    ```
3.  **Firebase Configuration:**
    *   Place your `google-services.json` in `android/app/`.
4.  **API Configuration:**
    *   Obtain a Gemini API Key from [Google AI Studio](https://aistudio.google.com/).
    *   Update the `_apiKey` in `lib/services/gemini_service.dart`.
5.  **Run Application:**
    ```bash
    flutter run
    ```

---

## 📜 License
Developed as part of the BCS Academic Project. All rights reserved.
