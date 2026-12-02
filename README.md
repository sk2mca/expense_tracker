# Expense Tracker (Flutter + SQLite)

Screens: Transactions (home), Add Transaction, Report, Tags, Add Tag, Settings.
Data is stored locally in SQLite (`sqflite`): tables `tags`, `transactions`, `settings`.

## Run
```
flutter create . --project-name expense_tracker --platforms=android,ios
flutter pub get
flutter run
```
`flutter create .` only adds the android/ios folders; it keeps lib/ and pubspec.yaml.
