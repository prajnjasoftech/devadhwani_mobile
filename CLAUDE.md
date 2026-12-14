# Devadhwani Mobile App - Claude Instructions

## Project Context
This is the Flutter mobile app for **Devadhwani** - a temple management and pooja booking system.
- **Target Users:** Temple staff who manage bookings, daily poojas, and payments
- **Backend:** Laravel 11 API at `http://16.112.73.121/api` (Sanctum auth)
- **Related Project:** Web admin UI at `../ui_api/`

## Current Modules

| Module | Status | Description |
|--------|--------|-------------|
| Authentication | Done | Login with contact_number + password |
| Dashboard | Done | Monthly financial stats (Income, Expense, Net, Pending) |
| Bookings | Done | List, create, view details, add payments |
| Daily Poojas | Done | Today's poojas list |
| Transactions | Done | Groups Bookings, Donations, Purchases, Expenses |
| Accounts | Placeholder | Accounts & Ledger |
| Calendar | Placeholder | Calendar with date selection |
| Reports | Done | Daily reports |
| Settings | Done | Master data, user management, app settings |
| Deities | Done | Settings > Deities: list, search, type filter, add/edit with image, delete |

## Navigation Structure

### Bottom Navigation (5 tabs)
| Tab | Route | Description |
|-----|-------|-------------|
| Home | `/` | Dashboard with stats + menu grid |
| Transactions | `/transactions` | Bookings, Donations, Purchases, Expenses |
| Accounts | `/accounts` | Accounts & Ledger |
| Reports | `/reports` | Daily reports |
| Settings | `/settings` | All settings |

### Home Screen Layout
```
┌─────────────────────────────────────────┐
│  AppBar: Temple Name                    │
│          Welcome, User        [Profile] │
├─────────────────────────────────────────┤
│  This Month                    June 2026│
│  ┌───────────┬───────────┐              │
│  │  Income   │  Expense  │              │
│  │   ₹1.5L   │   ₹45K    │              │
│  ├───────────┼───────────┤              │
│  │    Net    │  Pending  │              │
│  │  ₹1.05L   │   ₹15K    │              │
│  └───────────┴───────────┘              │
├─────────────────────────────────────────┤
│  Menu                                   │
│  ┌──────────┬───────────┬─────────────┐ │
│  │ Bookings │  Today's  │ Transactions│ │
│  │          │   Pooja   │             │ │
│  ├──────────┼───────────┼─────────────┤ │
│  │ Accounts │ Calendar  │   Reports   │ │
│  │          │           │             │ │
│  └──────────┴───────────┴─────────────┘ │
│                                    [+]  │ ← FAB: Add Booking
├─────────────────────────────────────────┤
│ Home │ Trans │ Accounts │Reports│ ⚙️    │
└─────────────────────────────────────────┘
```

### Home Menu Grid (6 items)
| Icon | Label | Route | Description |
|------|-------|-------|-------------|
| book | Bookings | `/bookings` | Create/view bookings |
| temple_hindu | Today's Pooja | `/daily-poojas` | Today's scheduled poojas |
| swap_horiz | Transactions | `/transactions` | Donations, Purchases, Expenses |
| account_balance_wallet | Accounts | `/accounts` | Accounts & Ledger |
| calendar_month | Calendar | `/calendar` | Calendar with daily details |
| bar_chart | Reports | `/reports` | View reports |

### Transactions Page (4 items)
| Label | Route | Description |
|-------|-------|-------------|
| Bookings | `/bookings` | Pooja bookings |
| Donations | `/donations` | Manage donations |
| Purchases | `/purchases` | Temple purchases |
| Expenses | `/expenses` | Track expenses |

### Accounts Page (2 items)
| Label | Route | Description |
|-------|-------|-------------|
| Accounts | `/accounts/list` | Manage accounts |
| Ledger | `/accounts/ledger` | View ledger entries |

### Settings Page Sections
**Master Data:**
- Deities (`/settings/deities`)
- Poojas (`/settings/poojas`)
- Employees (`/settings/employees`)

**User Management:**
- Users (`/settings/users`)
- Roles (`/settings/roles`)

**App Settings:**
- Temple Settings (`/settings/temple`)
- Printer Settings (`/settings/printer`)
- Devotees (`/devotees`)

**Account:**
- Profile (`/profile`)
- Logout

## Architecture
- **State Management:** BLoC pattern (flutter_bloc)
- **Navigation:** GoRouter with ShellRoute for bottom nav
- **DI:** GetIt service locator
- **Error Handling:** Either<Failure, T> from dartz

## Code Organization
```
lib/
├── config/          # API endpoints, theme, routes
├── core/            # API client, storage, errors, utils
├── data/            # Models, datasources, repository implementations
├── domain/          # Repository interfaces (abstractions)
├── presentation/    # BLoCs, pages, widgets
│   ├── bloc/        # All BLoCs
│   └── pages/
│       ├── home/           # HomePage with stats + menu grid
│       ├── shell/          # MainShell with bottom nav + FAB
│       ├── transactions/   # TransactionsPage (grouped)
│       ├── accounts/       # AccountsPage
│       ├── calendar/       # CalendarPage
│       ├── settings/       # SettingsPage
│       └── ...
└── shared/          # Enums, constants
```

## Key API Endpoints
- `POST /auth/login` - Login
- `GET /dashboard/summary` - Monthly financial summary (Income, Expense, Net, Pending)
- `GET /dashboard/mobile` - Mobile dashboard stats (today/monthly/outstanding)
- `GET /bookings` - List bookings with pagination
- `POST /bookings` - Create booking
- `GET /bookings/{id}` - Booking details
- `POST /bookings/{id}/payments` - Add payment
- `GET /daily-poojas` - Today's pooja schedule
- `GET /calendar/month` - Calendar month data

## Dashboard Stats API Response
`GET /dashboard/summary` returns:
```json
{
  "data": {
    "financial": {
      "total_income": 150000.00,
      "total_expense": 45000.00,
      "net_balance": 105000.00,
      "pending_receivables": 15000.00
    },
    "counts": {
      "bookings": 45,
      "donations": 12,
      "today_poojas": 8
    }
  }
}
```

## Booking Model Field Mappings
The mobile app uses these field names matching the backend:

| Field | Description |
|-------|-------------|
| `booking_number` | Booking reference number |
| `contact_name` | Booker's name |
| `contact_number` | Booker's phone |
| `booking_status` | pending/confirmed/completed/cancelled |
| `payment_status` | unpaid/partially_paid/paid |
| `start_date` | Pooja start date |
| `frequency` | once/daily/weekly/monthly |
| `beneficiary_count` | Number of persons |
| `unit_amount` | Price per person |

## Conventions
- **Models:** Suffix with `Model` (e.g., `UserModel`, `BookingModel`)
- **BLoCs:** Event/State in separate part files
- **Pages:** Suffix with `Page` (e.g., `LoginPage`)
- **Widgets:** Place reusable widgets in `presentation/widgets/`

## Running the App

### Development
```bash
cd C:\wamp64\www\kshethram\Devadhwani\mob_app
C:\Users\rdvar\flutter\bin\flutter pub get
C:\Users\rdvar\flutter\bin\flutter run -d chrome
```

### Build APK
```bash
cd C:\wamp64\www\kshethram\Devadhwani\mob_app
C:\Users\rdvar\flutter\bin\flutter build apk --release
```

APK output: `build\app\outputs\flutter-apk\app-release.apk`

## Configuration

### API URL
Edit `lib/config/api_config.dart`:
```dart
static const String baseUrl = 'http://16.112.73.121/api';
```

### HTTP Traffic
Android requires cleartext traffic enabled in `android/app/src/main/AndroidManifest.xml`:
```xml
<application android:usesCleartextTraffic="true">
```

## Key Files
- `lib/config/api_config.dart` - All API endpoints
- `lib/injection_container.dart` - Dependency registration
- `lib/config/routes/app_router.dart` - All routes and guards
- `lib/config/theme/app_theme.dart` - App theming (saffron/temple theme)
- `lib/presentation/pages/home/home_page.dart` - Home screen with stats + menu
- `lib/presentation/pages/shell/main_shell.dart` - Bottom nav + FAB
- `lib/data/models/dashboard_stats_model.dart` - Dashboard stats models

## Pending Implementation
1. **Accounts Page** - Currently placeholder, needs actual accounts list and ledger
2. **Calendar Page** - Has calendar widget, needs API integration for pooja schedule
3. **Settings Sub-pages** - Poojas, Employees, Users, Roles, Temple Settings are placeholders (Deities is done)

## Adding New Features
1. Create model in `data/models/`
2. Add datasource in `data/datasources/remote/`
3. Define repository interface in `domain/repositories/`
4. Implement repository in `data/repositories/`
5. Create BLoC in `presentation/bloc/`
6. Add pages in `presentation/pages/`
7. Register in `injection_container.dart`
8. Add route in `config/routes/app_router.dart`

## API Reference
Check `../ui_api/routes/api.php` for available endpoints.
Check `../ui_api/app/Http/Resources/` for JSON response structures.
