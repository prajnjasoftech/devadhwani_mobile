# Devadhwani Mobile App
## Complete Documentation

---

## 1. Overview

**Devadhwani Mobile** is the companion mobile application for the Devadhwani Temple Management System. Designed for temple staff to manage daily operations from anywhere.

### Target Deployment
| Mode | Description |
|------|-------------|
| **Package Solution** | Tablet + Thermal Printer bundle for temples |
| **Staff Mobile** | Personal phones for temple employees |

### Key Highlights
- Fluid design adapts to phones and tablets
- Thermal printer integration for receipts
- Complete feature parity with web admin
- Offline-capable architecture
- Malayalam/Panchang support

---

## 2. Target Users

| User | Primary Tasks |
|------|---------------|
| **Temple Counter Staff** | Bookings, payments, receipts |
| **Priests** | Daily pooja list, mark completion |
| **Temple Manager** | Reports, donations, expenses |
| **Accountant** | Financial entries, payments |

---

## 3. Fluid Design System

### 3.1 Breakpoints

| Breakpoint | Screen Width | Device Type | Navigation |
|------------|--------------|-------------|------------|
| Compact | < 600dp | Phones | Bottom Navigation |
| Medium | 600-840dp | Tablet Portrait | Navigation Rail |
| Expanded | > 840dp | Tablet Landscape | Side Drawer + Split View |

### 3.2 Layout Adaptations

#### Phone (Compact)
```
┌─────────────────────────┐
│        App Bar          │
├─────────────────────────┤
│                         │
│    Single Column        │
│    Content Area         │
│                         │
│    - Full width cards   │
│    - Stacked forms      │
│    - Full screen dialogs│
│                         │
├─────────────────────────┤
│ [Tab] [Tab] [Tab] [Tab] │
└─────────────────────────┘
```

#### Tablet Landscape (Expanded)
```
┌─────────────────────────────────────────────────┐
│                    App Bar                       │
├────────┬────────────────┬───────────────────────┤
│        │                │                       │
│  Side  │    Master      │       Detail          │
│  Nav   │    List        │       View            │
│        │                │                       │
│  ────  │  ┌──────────┐  │  ┌─────────────────┐  │
│  Home  │  │ Item 1   │  │  │                 │  │
│  Book  │  ├──────────┤  │  │  Selected Item  │  │
│  Pooja │  │ Item 2 ● │  │  │  Details        │  │
│  Done  │  ├──────────┤  │  │                 │  │
│  More  │  │ Item 3   │  │  │  [Actions]      │  │
│        │  └──────────┘  │  └─────────────────┘  │
└────────┴────────────────┴───────────────────────┘
```

### 3.3 Adaptive Components

| Component | Phone | Tablet |
|-----------|-------|--------|
| Navigation | Bottom Bar (5 items max) | Side Drawer with labels |
| Lists | Full-width cards | Grid layout or split-view |
| Forms | Single column, scrollable | Two column layout |
| Dialogs | Full screen bottom sheet | Centered modal dialog |
| Tables | Horizontal scroll cards | Native data tables |
| Detail View | New screen (push) | Side panel (split) |

---

## 4. Feature Modules

### 4.1 Authentication
| Feature | Status | Description |
|---------|--------|-------------|
| Login | ✅ Done | Contact number + password |
| Logout | ✅ Done | Clear session, return to login |
| Password Reset | ✅ Done | First login force reset |
| Session Management | ✅ Done | Token refresh, expiry handling |

### 4.2 Dashboard
| Feature | Status | Description |
|---------|--------|-------------|
| Today's Stats | ✅ Done | Bookings, collections |
| Monthly Summary | ✅ Done | Revenue, pending |
| Quick Actions | ✅ Done | New booking, daily poojas |
| Outstanding | ✅ Done | Pending payments count |

### 4.3 Bookings
| Feature | Status | Description |
|---------|--------|-------------|
| Booking List | ✅ Done | Paginated, searchable |
| Create Booking | ✅ Done | Multi-item, beneficiaries |
| Booking Details | ✅ Done | Full information view |
| Add Payment | ✅ Done | Partial/full payment |
| Print Receipt | 🔲 Planned | Thermal printer output |
| Edit Booking | 🔲 Planned | Modify existing booking |

### 4.4 Daily Poojas
| Feature | Status | Description |
|---------|--------|-------------|
| Daily List | 🔲 Planned | Today's poojas with devotees |
| Date Filter | 🔲 Planned | View other dates |
| Mark Complete | 🔲 Planned | Individual/batch completion |
| Print Schedule | 🔲 Planned | Priest's daily list |
| Nakshatra Display | 🔲 Planned | Show devotee nakshatra |

### 4.5 Devotees
| Feature | Status | Description |
|---------|--------|-------------|
| Devotee List | 🔲 Planned | Search by name/phone |
| Quick Search | 🔲 Planned | Instant lookup |
| Add Devotee | 🔲 Planned | Name, phone, nakshatra |
| Devotee Details | 🔲 Planned | Booking history |

### 4.6 Donations
| Feature | Status | Description |
|---------|--------|-------------|
| Donation List | 🔲 Planned | All donations |
| Create Donation | 🔲 Planned | Cash/UPI/Bank/Cheque |
| Asset Donation | 🔲 Planned | Gold, silver, land |
| Donation Receipt | 🔲 Planned | Print receipt |
| Donation Heads | 🔲 Planned | Category selection |

### 4.7 Purchases
| Feature | Status | Description |
|---------|--------|-------------|
| Purchase List | ✅ Done | Totals, search and filters |
| Create/Edit Purchase | ✅ Done | Vendor, items, amount |
| Vendors | ✅ Done | List, add/edit, activate/deactivate |
| Payments | ✅ Done | Payment status, add payment |
| Categories | ✅ Done | Select or quick add |

### 4.8 Expenses
| Feature | Status | Description |
|---------|--------|-------------|
| Expense List | ✅ Done | Totals, search and filters |
| Create/Edit Expense | ✅ Done | Category, amount |
| Payments | ✅ Done | Payment status, add payment |
| Categories | ✅ Done | List, add/edit, activate/deactivate |

### 4.9 Calendar & Panchang
| Feature | Status | Description |
|---------|--------|-------------|
| Monthly Calendar | 🔲 Planned | Interactive view |
| Malayalam Dates | 🔲 Planned | Kolla Varsham display |
| Panchang Details | 🔲 Planned | Tithi, nakshatra, yoga |
| Auspicious Times | 🔲 Planned | Muhurat timings |
| Inauspicious Times | 🔲 Planned | Rahu kaal, etc. |

### 4.10 Reports
| Feature | Status | Description |
|---------|--------|-------------|
| Financial Report | ✅ Done | Income, expenses and net balance, with tables as on the web |
| Period Filter | ✅ Done | Today, Yesterday, This Week, This Month, Last Month, This Year, Custom Range |
| Charts | ✅ Done | Income vs Expenses, Category Breakdown, Paid vs Pending |
| Pending Summary | ✅ Done | Receivables and payables |
| PDF | ✅ Done | Full report on A4: print, save or share |
| Print Report | ✅ Done | Thermal receipt; pending amounts as totals only |

### 4.11 Employees
Found under Settings > Employees. Buttons follow the user's employee permissions.

| Feature | Status | Description |
|---------|--------|-------------|
| Employee List | ✅ Done | Totals, search, activate/deactivate |
| Add/Edit Employee | ✅ Done | Personal, salary, ID and bank details; optional app login when adding |
| Salaries | ✅ Done | View by month and status, generate for active employees, pay |
| Other Payments | ✅ Done | Bonus, advance, reimbursement, etc.: list, add, edit, delete |

**Known issue:** editing the amount of an "other payment", or deleting one, does not correct the account balance. This needs a server fix; the app shows a warning.

### 4.12 Settings & Profile
| Feature | Status | Description |
|---------|--------|-------------|
| Profile View | ✅ Done | User information |
| Change Password | 🔲 Planned | Update password |
| Printer Setup | 🔲 Planned | Bluetooth pairing |
| Font Size | 🔲 Planned | Accessibility |
| About | 🔲 Planned | Version, support |

---

## 5. Thermal Printer Integration

### 5.1 Supported Printers
| Type | Connection | Paper Width |
|------|------------|-------------|
| ESC/POS Compatible | Bluetooth | 80mm (standard) |
| ESC/POS Compatible | USB (OTG) | 58mm (mini) |

### 5.2 Receipt Types
| Receipt | Content |
|---------|---------|
| **Booking Receipt** | Booking number, items, beneficiaries, amount, date |
| **Payment Receipt** | Payment number, booking ref, amount, mode, date |
| **Donation Receipt** | Donation number, donor, amount, head, date |
| **Daily Pooja List** | Date, pooja name, devotees with nakshatra |
| **Financial Report** | Period, income and expense tables, net balance, pending totals |

### 5.3 Print Features
| Feature | Description |
|---------|-------------|
| Auto-connect | Remember last printer |
| Print Preview | On-screen preview before print |
| Reprint | Print again from history |
| Queue | Offline print queue |
| Status | Printer connection indicator |

### 5.4 Technical Implementation
```
Dependencies:
- flutter_blue_plus (Bluetooth)
- esc_pos_utils (ESC/POS commands)
- esc_pos_bluetooth (Bluetooth printing)

Structure:
lib/
├── core/
│   └── printing/
│       ├── printer_service.dart       # Bluetooth management
│       ├── esc_pos_generator.dart     # Command generation
│       └── receipt_templates/
│           ├── booking_receipt.dart
│           ├── payment_receipt.dart
│           ├── donation_receipt.dart
│           ├── financial_report_receipt.dart
│           └── daily_pooja_list.dart
```

---

## 6. Technical Architecture

### 6.1 Project Structure
```
lib/
├── config/
│   ├── api_config.dart           # API endpoints
│   ├── theme/
│   │   └── app_theme.dart        # Colors, typography
│   └── routes/
│       └── app_router.dart       # Navigation routes
│
├── core/
│   ├── api/
│   │   └── api_client.dart       # Dio HTTP client
│   ├── errors/
│   │   ├── failures.dart         # Failure types
│   │   └── exceptions.dart       # Exception types
│   ├── storage/
│   │   └── secure_storage.dart   # Token storage
│   ├── responsive/
│   │   ├── breakpoints.dart      # Screen breakpoints
│   │   ├── screen_type.dart      # Device type enum
│   │   └── responsive_builder.dart
│   └── printing/
│       ├── printer_service.dart
│       └── receipt_templates/
│
├── data/
│   ├── models/                   # Data models
│   ├── datasources/
│   │   └── remote/               # API data sources
│   └── repositories/             # Repository implementations
│
├── domain/
│   └── repositories/             # Repository interfaces
│
├── presentation/
│   ├── bloc/                     # BLoC state management
│   ├── pages/                    # Screen pages
│   └── widgets/
│       ├── adaptive/             # Responsive widgets
│       │   ├── adaptive_scaffold.dart
│       │   ├── split_view.dart
│       │   └── responsive_grid.dart
│       └── common/               # Shared widgets
│
├── shared/
│   ├── enums/
│   └── constants/
│
└── injection_container.dart      # Dependency injection
```

### 6.2 State Management
- **Pattern:** BLoC (Business Logic Component)
- **Library:** flutter_bloc ^8.1.3
- **Structure:** Event → BLoC → State

### 6.3 Navigation
- **Library:** GoRouter ^13.0.0
- **Auth Guard:** Redirect to login if unauthenticated
- **Deep Linking:** Support for direct navigation

### 6.4 Dependency Injection
- **Library:** GetIt ^7.6.4
- **Registration:** Lazy singletons for services

### 6.5 Error Handling
- **Pattern:** Either<Failure, Success> from dartz
- **Types:** ServerFailure, NetworkFailure, CacheFailure

---

## 7. API Integration

### 7.1 Base Configuration
```dart
Base URL: http://16.112.73.121/api
Auth: Laravel Sanctum (Bearer Token)
```

### 7.2 Endpoints by Module

#### Authentication
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | /auth/login | Login |
| POST | /auth/logout | Logout |
| PUT | /auth/password | Change password |
| GET | /auth/profile | Get profile |

#### Dashboard
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /dashboard/mobile | Mobile stats |

#### Bookings
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /bookings | List bookings |
| POST | /bookings | Create booking |
| GET | /bookings/{id} | Booking details |
| PUT | /bookings/{id} | Update booking |
| POST | /bookings/{id}/payments | Add payment |

#### Daily Poojas
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /daily-poojas | List daily poojas |
| POST | /daily-poojas/{id}/complete | Mark complete |
| POST | /daily-poojas/batch-complete | Batch complete |

#### Devotees
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /devotees | List devotees |
| POST | /devotees | Create devotee |
| GET | /devotees/{id} | Devotee details |

#### Donations
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /donations | List donations |
| POST | /donations | Create donation |
| GET | /donations/{id} | Donation details |
| GET | /donation-heads | List heads |
| GET | /asset-types | List asset types |

#### Purchases
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /purchases | List purchases |
| POST | /purchases | Create purchase |
| GET | /vendors | List vendors |
| POST | /vendors | Create vendor |
| GET | /purchase-categories | Categories |

#### Expenses
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /expenses | List expenses |
| POST | /expenses | Create expense |
| GET | /expense-categories | Categories |

#### Calendar
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /calendar/panchang | Panchang for date |
| GET | /calendar/month | Month panchang |

#### Reports
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /reports/daily | Financial Report (`start_date`, `end_date`) |

#### Employees
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /employees | List employees |
| POST | /employees | Create employee |
| PUT | /employees/{id} | Update employee |
| GET | /employees/stats | Employee totals |
| GET | /employee-salaries | List salaries |
| POST | /employee-salaries/generate | Generate a month's salaries |
| POST | /employee-salaries/{id}/pay | Pay a salary |
| GET | /employee-payments | List other payments |
| POST | /employee-payments | Create payment |
| PUT | /employee-payments/{id} | Update payment |
| DELETE | /employee-payments/{id} | Delete payment |
| GET | /employee-payments/stats | Payment totals |

---

## 8. Development Roadmap

### Phase 1: Foundation
| Task | Priority | Description |
|------|----------|-------------|
| Responsive Framework | Critical | Breakpoints, adaptive scaffold |
| Navigation Shell | Critical | Bottom nav ↔ Side nav |
| Printer Service | Critical | Bluetooth, ESC/POS |
| Receipt Templates | Critical | Booking, payment receipts |

### Phase 2: Core Modules
| Task | Priority | Description |
|------|----------|-------------|
| Daily Poojas | High | List, complete, print |
| Devotees | High | Search, add, view |
| Booking Print | High | Receipt printing |
| Booking Edit | Medium | Modify bookings |

### Phase 3: Financial
| Task | Priority | Description |
|------|----------|-------------|
| Donations | High | Create, receipt |
| Purchases | High | Create, vendor |
| Expenses | High | Create, categories |
| Reports | High | Daily summary, print |

### Phase 4: Reference
| Task | Priority | Description |
|------|----------|-------------|
| Calendar/Panchang | Medium | Monthly view, details |
| Employee Payments | Medium | Bonus, advance |
| Settings | Medium | Printer, preferences |

### Phase 5: Polish
| Task | Priority | Description |
|------|----------|-------------|
| Offline Mode | Medium | Local cache, sync |
| Kiosk Mode | Low | Lock to app |
| Accessibility | Medium | Font sizes, contrast |

---

## 9. Hardware Specifications

### 9.1 Recommended Tablets
| Model | Screen | RAM | Storage | Price (INR) |
|-------|--------|-----|---------|-------------|
| Samsung Tab A8 | 10.5" | 4GB | 64GB | ~₹17,000 |
| Lenovo Tab M10 Plus | 10.6" | 4GB | 64GB | ~₹16,000 |
| Redmi Pad | 10.6" | 4GB | 128GB | ~₹20,000 |
| Samsung Tab S6 Lite | 10.4" | 4GB | 64GB | ~₹23,000 |

### 9.2 Recommended Printers
| Model | Width | Connection | Price (INR) |
|-------|-------|------------|-------------|
| Generic 80mm BT | 80mm | Bluetooth | ~₹3,500 |
| TVS RP 3200 Star | 80mm | BT + USB | ~₹8,000 |
| Epson TM-m30 | 80mm | BT + WiFi | ~₹15,000 |

### 9.3 Accessories
| Item | Purpose | Price (INR) |
|------|---------|-------------|
| Tablet Stand | Counter mounting | ~₹500-1,500 |
| USB OTG Cable | Wired printing | ~₹200 |
| Power Bank | Backup power | ~₹1,500 |

---

## 10. Build & Deployment

### 10.1 Development Setup
```bash
# Clone and setup
cd C:\wamp64\www\kshethram\Devadhwani\mob_app

# Get dependencies
flutter pub get

# Run on device
flutter run
```

### 10.2 Build APK
```bash
# Debug build
flutter build apk --debug

# Release build
flutter build apk --release

# Output location
build\app\outputs\flutter-apk\app-release.apk
```

### 10.3 Build App Bundle (Play Store)
```bash
flutter build appbundle --release

# Output location
build\app\outputs\bundle\release\app-release.aab
```

---

## 11. Configuration

### 11.1 API URL
Edit `lib/config/api_config.dart`:
```dart
static const String baseUrl = 'http://16.112.73.121/api';
```

### 11.2 App Theme
Edit `lib/config/theme/app_theme.dart`:
- Primary: Saffron (#FF9933)
- Secondary: Maroon (#800000)
- Accent: Gold (#FFD700)

### 11.3 Android Manifest
`android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.BLUETOOTH"/>
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN"/>
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT"/>
<uses-permission android:name="android.permission.BLUETOOTH_SCAN"/>
<application android:usesCleartextTraffic="true">
```

---

## 12. Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | - | Initial release with bookings |
| 1.1.0 | Planned | Daily poojas, printer support |
| 1.2.0 | Planned | Donations, purchases, expenses |
| 1.3.0 | Planned | Calendar |
| Unreleased | December 2026 | Employees and Financial Report as on the web; API requests no longer written to the device log |
| 2.0.0 | Planned | Offline mode, full features |

---

## 13. Support

For technical support and issues:
- Check web admin at `../ui_api/`
- API documentation in backend routes
- Contact development team

---

*Document Version: 1.0*
*Last Updated: December 2026*
