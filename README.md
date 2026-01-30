# AgroConnect 🌾

A comprehensive Flutter-based agricultural marketplace and management platform connecting farmers, workers, equipment owners, and buyers. AgroConnect provides a unified solution for buying/selling crops, hiring workers, renting equipment, posting jobs, and managing farm operations with real-time interactions and reviews.

## 📋 Table of Contents

- [Features](#features)
- [Project Structure](#project-structure)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Database Setup](#database-setup)
- [Configuration](#configuration)
- [Running the App](#running-the-app)
- [Key Components](#key-components)
- [Troubleshooting](#troubleshooting)
- [Documentation](#documentation)

## ✨ Features

### Core Functionality
- **User Roles**: Farmer, Buyer, Worker, Equipment Owner with role-based access control
- **Marketplace**: Buy and sell agricultural products with real-time listings
- **Equipment Rental**: Rent and lend farming equipment
- **Job Management**: Post jobs and apply for work opportunities
- **Reviews & Ratings**: Rate users and provide detailed feedback
- **Messaging**: Real-time conversations between users
- **Weather Integration**: Get weather updates for agricultural planning
- **Offline Support**: Local storage fallback for network disruptions

### Advanced Features
- Real-time notifications
- Daily status updates
- Network diagnostics and health checks
- Activity feed and interactions tracking
- Equipment booking system
- Job application management

## 📁 Project Structure

```
agro_connect/
├── lib/
│   ├── main.dart                      # App entry point
│   ├── core/
│   │   ├── config/                    # Supabase, weather, market configuration
│   │   ├── models/                    # Data models (User, Product, Review, etc.)
│   │   ├── providers/                 # State management (Auth, Theme, Weather)
│   │   ├── services/                  # Supabase service, local storage
│   │   ├── routes/                    # App routing
│   │   ├── theme/                     # App theme and styling
│   │   ├── enums/                     # User roles and enums
│   │   └── utils/                     # Utilities and helpers
│   ├── features/
│   │   ├── auth/                      # Authentication screens
│   │   ├── home/                      # Home screen
│   │   ├── marketplace/               # Product buying/selling
│   │   ├── reviews/                   # Review system integration
│   │   ├── equipment/                 # Equipment rental features
│   │   ├── farmer/                    # Farmer-specific features
│   │   ├── worker/                    # Worker-specific features
│   │   ├── buyer/                     # Buyer order history
│   │   ├── shop/                      # Store management
│   │   ├── profile/                   # User profile
│   │   ├── weather/                   # Weather information
│   │   └── diagnostics/               # Network diagnostics
│   └── shared/
│       └── widgets/                   # Reusable UI components
├── database/
│   └── *.sql                          # Database schema and migration scripts
├── assets/
│   ├── icons/                         # App icons
│   └── images/                        # App images
├── android/                           # Android-specific code
├── ios/                               # iOS-specific code
├── web/                               # Web build files
├── linux/, macos/, windows/           # Desktop platform files
├── pubspec.yaml                       # Dependencies
└── docs/
    └── AGROCONNECT_OPTIMIZED_DOC.md  # Detailed technical documentation
```

## 📦 Prerequisites

- **Flutter**: Version 3.0 or higher
- **Dart**: Version 3.0 or higher
- **Supabase Account**: For backend services
- **Git**: For version control
- **Android Studio** or **Xcode**: For mobile development

## 🚀 Installation

### 1. Clone the Repository

```bash
git clone https://github.com/ChandraMohan1012/Intelligent-Trading-System.git
cd agro_connect
```

### 2. Install Dependencies

```bash
flutter pub get
```

### 3. Set Up Environment

Create or update the Supabase configuration in `lib/core/config/supabase_config.dart` with your credentials.

## 🗄️ Database Setup

### Critical: Initialize Database Tables

The app requires several tables to function properly. Run SQL scripts from the `database/` folder in your Supabase dashboard:

#### Step 1: Open Supabase Dashboard
Navigate to: `https://nptnisllrrylrfoboyuw.supabase.co`

#### Step 2: Run Setup Scripts (in this order)

1. **Products Table** - Choose ONE:
   - `database/FIX_DATABASE_NOW.sql` (Comprehensive)
   - `database/create_products_table_NOW.sql` (Alternative)
   - `database/ULTRA_SIMPLE_products.sql` (Minimal)

2. **Reviews System**:
   - `database/COMPREHENSIVE_REVIEW_FIX.sql` or
   - `database/reviews_schema.sql`

3. **Other Schemas** (if needed):
   - `database/clean_schema.sql`
   - `database/fix_rls_policies.sql`

#### Step 3: Execute Scripts

1. Go to SQL Editor → New Query
2. Copy and paste script content
3. Click RUN
4. Verify tables appear in Table Editor

#### Step 4: Verify & Restart

Confirm all required tables exist and restart the app.

### Required Tables

- `products` - Agricultural products catalog
- `users` - User profiles and authentication
- `reviews` - User reviews and ratings
- `user_ratings_summary` - Aggregated rating data
- `job_posts` - Job listings
- `job_applications` - Job applications
- `equipment` - Equipment listings
- `orders` - Purchase orders
- `interactions` - User interactions tracking

## ⚙️ Configuration

### Supabase Configuration

Edit `lib/core/config/supabase_config.dart`:

```dart
const String supabaseUrl = 'YOUR_SUPABASE_URL';
const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
```

### Weather Configuration

Edit `lib/core/config/weather_config.dart` with your weather API credentials.

### Market Configuration

Edit `lib/core/config/market_config.dart` for market-specific settings.

## ▶️ Running the App

### Development

```bash
flutter run
```

### Run on Specific Device

```bash
flutter run -d <device-id>
```

### List Available Devices

```bash
flutter devices
```

### Clean Build (if issues occur)

```bash
flutter clean
flutter pub get
flutter run
```

## 🔧 Key Components

### Supabase Service

Location: `lib/core/services/supabase_service.dart`

Handles all Supabase operations:
- Authentication
- CRUD operations
- Real-time subscriptions
- File uploads

### Review System Integration

Location: `lib/features/reviews/`

**Usage Example:**

```dart
import 'package:agro_connect/features/reviews/reviews.dart';

// Compact rating widget
ReviewIntegration.buildCompactRating(userId: 'user123')

// Full rating with details
ReviewIntegration.buildFullRating(userId: 'user123')

// Review submission button
ReviewIntegration.buildReviewButton(targetUserId: 'user123')
```

### Authentication Provider

Location: `lib/core/providers/auth_provider.dart`

Manages user authentication and session state.

### Theme Provider

Location: `lib/core/providers/theme_provider.dart`

Handles app theming and appearance settings.

## 🐛 Troubleshooting

### Database Errors

**Problem**: Reviews or products not working
- **Solution**: Run appropriate SQL script from `database/` folder
- Check Supabase RLS policies are enabled
- Verify table structure in Supabase dashboard

### Network Errors

**Problem**: "Network error" or offline mode
- **Solution**: 
  - Check device/emulator internet connection
  - Run in-app diagnostics: My Store → Run Diagnostics
  - Verify Supabase credentials in config
  - Check firewall/VPN settings

### App Won't Start

**Problem**: Build or runtime errors
- **Solution**:
  ```bash
  flutter clean
  flutter pub get
  flutter run
  ```

### Emulator Issues

**Problem**: Android emulator won't connect to Supabase
- **Solution**:
  ```bash
  flutter emulators --launch <emulator-name>
  flutter run
  ```

### RLS Policy Errors

**Problem**: "Permission denied" in reviews or products
- **Solution**:
  - Run `database/fix_rls_policies.sql`
  - Check RLS policies in Supabase dashboard
  - Verify user authentication status

## 📚 Documentation

### Comprehensive Guide

See `docs/AGROCONNECT_OPTIMIZED_DOC.md` for:
- Detailed database setup
- RLS and security configuration
- Testing and debugging steps
- Integration examples
- Advanced troubleshooting

### Code Documentation

Key service files have inline documentation:
- `lib/core/services/supabase_service.dart` - Backend service
- `lib/features/reviews/services/review_service.dart` - Review operations
- `lib/core/utils/database_health_check.dart` - Database diagnostics

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/YourFeature`)
3. Commit changes (`git commit -m 'Add YourFeature'`)
4. Push to branch (`git push origin feature/YourFeature`)
5. Open a Pull Request

## 📄 License

This project is open source and available under the MIT License.

## 👤 Author

**Chandra Mohan**
- GitHub: [@ChandraMohan1012](https://github.com/ChandraMohan1012)
- Email: chandruselvam1012@gmail.com

## 📞 Support

For issues, questions, or suggestions:
- Open an issue on GitHub
- Check existing documentation in `docs/`
- Review database scripts in `database/`

---

**Last Updated**: January 30, 2026

**Repository**: [Intelligent-Trading-System](https://github.com/ChandraMohan1012/Intelligent-Trading-System)
