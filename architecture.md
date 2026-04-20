# Clean Architecture Overview

This document summarizes the current architecture of the Flutter project, focusing on the separation of concerns and the swappable data client system.

## 🏛️ Core Principles
- **Separation of Concerns**: Business logic (Domain) is isolated from technical implementation (Data/Infrastructure).
- **Inversion of Control**: Components depend on interfaces, not implementations.
- **Swappability**: Easy to switch between Turso, Supabase, or REST backends.

---

## 🏗️ Folder Structure (lib/)

```text
├── core/                        # Shared components across all features
│   ├── constants/               # API URLs, Error Messages, Keys
│   ├── domain/                  # Global Interfaces & Failures
│   │   └── services/
│   │       ├── i_data_client.dart       # Stateless CRUD (REST/Supabase)
│   │       ├── i_database_client.dart   # Stateful SQL (Connect, Query, Exec)
│   │       ├── i_local_data_client.dart # Standalone Local/Offline Data (Sync)
│   │       └── i_storage_client.dart    # File Storage Interface
│   ├── infrastructure/          # Technical Implementations
│   │   ├── services/
│   │   │   ├── turso_client.dart        # libsql (Local/Remote/Replica)
│   │   │   ├── supabase_client.dart     # Supabase (Remote + Storage)
│   │   │   └── database_migration_service.dart # Handles Table Creation
│   └── utils/                   # Logger, Formatters, etc.
│
├── features/                    # Modular feature-based structure
│   └── auth/
│       ├── data/                # Data Layer (Models, DataSources, Repos)
│       ├── domain/              # Domain Layer (Entities, UseCases, Repo Contracts)
│       └── presentation/        # UI Layer (Pages, Widgets, BLoC/Providers)
│
└── main.dart                     # Entry point
└── injection_container.dart      # Dependency Injection setup
```

---

## 📡 Data Client Hierarchy

We use a tiered interface system to handle different backend capabilities:

1. **`IDataClient`**: Stateless CRUD (`get`, `post`, `put`, `delete`). Used by `DioClient`.
2. **`IDatabaseClient`**: Extends `IDataClient`. Adds `init()`, `query()`, and `execute()`. Used for remote SQL like Supabase RPC.
3. **`ILocalDataClient`**: Standalone interface. Optimized for local storage and `sync()`. Used for `libsql` local databases and offline sync.
4. **`IStorageClient`**: Standalone interface for file operations (`uploadFile`, `deleteFile`).

---

## 🛠️ Feature Flow (Example: Auth)

1. **Presentation**: `SignupPage` calls `SignUp` UseCase.
2. **Domain (UseCase)**: `SignUp` handles business logic (UUID generation, validation, finding existing users).
3. **Domain (Repository Contract)**: `AuthRepository` defines generic data methods.
4. **Data (Repository Implementation)**: `AuthRepositoryImpl` bridges domain to data.
5. **Data (DataSource)**: `AuthDataSource` uses `IDataClient` to perform pure CRUD.
6. **Infrastructure**: `TursoClient` (or `SupabaseClient`) executes the actual request.

---

## 🚀 Swapping Backends

To swap backends, only the `injection_container.dart` needs modification. 

**Scenario: REST for Remote + LibSQL for Local**
```dart
// Register REST as remote data client
serviceLocator.registerLazySingleton<IDataClient>(() => DioClient());

// Register LibSQL as standalone local client
serviceLocator.registerLazySingleton<ILocalDataClient>(() => TursoClient(url: 'local.db'));
```

**Scenario: Turso Cloud for Everything**
```dart
// Register Turso as both remote and database client
serviceLocator.registerLazySingleton<IDataClient>(() => tursoClient);
serviceLocator.registerLazySingleton<IDatabaseClient>(() => tursoClient);
```
