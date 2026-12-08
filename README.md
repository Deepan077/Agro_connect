# AgroConnect

AgroConnect is a Flutter app for agricultural trade, equipment rentals, and farm work. It gives farmers, buyers, workers, equipment holders, and shop owners a place to manage listings and bookings, connect with other users, and check local weather.

[Features](#features) · [Academic project report](#academic-project-report) · [Getting started](#getting-started) · [Database setup](#database-setup) · [Project structure](#project-structure) · [Troubleshooting](#troubleshooting)

## Features

| Role | What you can do |
| --- | --- |
| Farmer | Post crops for sale, hire workers, review job applications, and book equipment. |
| Worker | Browse available jobs, apply, and track applications. |
| Equipment holder | List equipment for rent, manage incoming bookings, and view rental history. |
| Shop owner | Manage products and store listings, and review orders. |
| Buyer | Browse crops and shop products and view past orders. |

- **Profiles and access:** Email and password sign-in, profile management, and a dashboard that shows actions for the user's role.
- **Marketplace and communication:** Crop and product listings, order history, and conversations between users.
- **Reviews:** Write reviews, view ratings on profiles, and see aggregated rating summaries.
- **Updates:** Notifications, an activity feed, and daily farm status posts.
- **Weather:** Current conditions and forecasts from OpenWeather, with location access where available.
- **Network interruptions:** If a product write to the Supabase products table fails, the app attempts to save to the user's profile and can fall back to local Hive storage. Network diagnostics are available in the app.

## Technology

| Layer | Tools |
| --- | --- |
| App | Flutter and Dart, with Material widgets |
| State | Provider for authentication, theme, and weather state |
| Backend | Supabase Auth and PostgreSQL with row level security (RLS) |
| Local storage | Hive for local product storage |
| Weather and location | OpenWeather and Geolocator |

The repository includes Flutter platform folders for Android, iOS, web, Windows, macOS, and Linux. Build support depends on the host tools and any platform permissions that each feature requires.

## Academic project report

AgroConnect grew out of the B.E. project *Multi-User Digital Platform for Enhancing Agricultural Collaboration and Employment*. The team studied how farmers and rural businesses find seasonal workers, negotiate produce sales, and locate available equipment. The project brought these activities into a role-based marketplace so users could discover listings, coordinate directly, and build a record of completed work and peer reviews.

### Design and repository implementation

The report describes a mobile client connected to a Node.js application layer and a MySQL database. The implementation in this repository uses Flutter with Supabase Auth and PostgreSQL. Follow the setup below to run this checkout.

| Area | Design described in the report | Implementation in this repository |
| --- | --- | --- |
| Accounts and discovery | Role dashboards for farmers, workers, buyers, sellers, and equipment owners | Email and password sign-in, role dashboards, listings, applications, and bookings |
| Match Score | Ranks nearby candidates using distance (40%), availability (35%), and how well skills or resources match the request (25%) | Users can browse and apply through the existing screens. The ranking algorithm is a design reference from the report. |
| Honour Score | Combines peer ratings, transaction completion, and feedback quality into four trust tiers | The review service calculates an Honor Score from ratings, review volume, and recent activity. The SQL schema defines its own levels, from Bronze to Diamond. |
| Sales and market information | Describes sales totals, active listings, units sold, prices per kilogram, and a market price reference | The repo includes crop and product listings, orders, and optional market data configuration. |

### Evaluation reported by the project team

The report describes a four-week evaluation involving 140 participants and 288 transactions across three agricultural districts. Chapter 5 reports these results for the evaluated system:

| Measure | Reported result |
| --- | ---: |
| Functional accuracy | 96.9% |
| Transaction success rate | 98.3% |
| Mean response time | 1.87 seconds |
| Net Promoter Score | 78 |

These figures describe the study in the project report. The figures have not been reproduced for this GitHub checkout.

### Future work described in the report

The report proposes regional language voice access, UPI payments, IoT sensor data, crop price forecasting, tamper-resistant transaction records, and links to agricultural support schemes.

## Getting started

You need Git, a Flutter SDK that includes Dart **3.7 or newer, below 4.0**, a target device or browser, and a Supabase development project. Use Android Studio and the Android SDK for Android development, or Xcode on macOS for iOS.

### 1. Clone and install

~~~bash
git clone https://github.com/Deepan077/Agro_connect.git
cd Agro_connect
flutter doctor
flutter pub get
~~~

The checkout does not contain the asset directories declared in [pubspec.yaml](pubspec.yaml). Restore the intended assets under `assets/images/` and `assets/icons/`, or adjust those declarations to match the assets your build includes.

### 2. Configure the app

| Setting | Where to configure it |
| --- | --- |
| Supabase project URL and client key | Set `SupabaseConfig.url` and `SupabaseConfig.anonKey` in [supabase_config.dart](lib/core/config/supabase_config.dart). Use your project's publishable or legacy anon key and enable email sign-in in Supabase Auth. |
| OpenWeather key | Configure `WeatherConfig.apiKey` in [weather_config.dart](lib/core/config/weather_config.dart) to enable weather forecasts. |
| Market data | Review [market_config.dart](lib/core/config/market_config.dart) before using the optional market data configuration. |

Keep service role keys and other private credentials out of Flutter client code and version control. Use your own development backend and keep RLS enabled.

### 3. Run the app

Once your database and local configuration are ready:

~~~bash
flutter devices
flutter run
# Web development, if Chrome is installed:
flutter run -d chrome
~~~

## Database setup

1. Start with an empty Supabase development project. Review [updated_clean_schema.sql](database/updated_clean_schema.sql), then use the Supabase SQL Editor to set up the base tables for profiles, jobs and applications, equipment and bookings, crops, products, orders, notifications, and activity.
2. To enable ratings, review and apply the relevant definitions in [reviews_schema.sql](database/reviews_schema.sql). Verify that `reviews`, `user_ratings_summary`, and their policies and triggers are present.
3. Check the schema against the features you plan to use. The service also references `interactions` and `marketplace_items`, which the base schema does not define. Verify their schema and access policies before relying on those features.
4. Sign in with development accounts for the roles you need. Check that each session can read and write only the records its role is meant to access.

**Existing databases:** The base schema and several repair scripts in [database/](database/) contain `DROP TABLE` statements. Review them before applying changes. For a database with data, back it up and use targeted migrations. The [technical notes](docs/AGROCONNECT_OPTIMIZED_DOC.md) describe the legacy repair scripts and product storage fallback.

## Project structure

| Path | Purpose |
| --- | --- |
| [lib/main.dart](lib/main.dart) | App entry point and initialization for Supabase, Hive, and providers |
| [lib/core/](lib/core/) | Configuration, models, routes, providers, and backend services |
| [lib/features/](lib/features/) | Screens and logic for authentication, jobs, equipment, marketplace, reviews, and weather |
| [lib/shared/widgets/](lib/shared/widgets/) | Shared UI for forms, job listings, notifications, and activity |
| [database/](database/) | Base schemas, review setup, and SQL repair scripts |
| [docs/](docs/) | Setup notes and technical reference |
| [test/](test/) and [test_scripts/](test_scripts/) | Integration checks and targeted diagnostic scripts |

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| The build reports missing assets | Check the asset directories and entries in [pubspec.yaml](pubspec.yaml). |
| Sign-in fails | Check the Supabase URL and client key, the project's email authentication settings, and any required email confirmation. |
| A listing, booking, or review fails to save | Check the table and column names, signed-in user role, and RLS policy for that operation. |
| Weather is unavailable | Check the OpenWeather key, location permission, and device connection. |
| The emulator or device cannot connect | Check its internet access and run the app's network diagnostics. |

For bugs and feature requests, use the repository's [Issues page](https://github.com/Deepan077/Agro_connect/issues). Include your platform, Flutter version, and steps to reproduce the problem. Remove credentials from any logs you share.

## Credits and license

**Academic project report:** Abinaya S, Ajmal Adhif A, and Deepan R. Department of Computer Science and Engineering, Velalar College of Engineering and Technology, April 2026.

**Repository maintainer:** Deepan R. The original documentation identifies the project as MIT licensed. A standalone license file is not present in this checkout.
