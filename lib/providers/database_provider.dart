import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:logger/logger.dart';
import '../data/local/app_database.dart';

part 'database_provider.g.dart';

// --- 1. Provider Logger (Ini yang kurang tadi) ---
@riverpod
Logger logger(LoggerRef ref) {
  return Logger(
    printer: PrettyPrinter(
      methodCount: 0, // Biar log-nya bersih tidak kebanyakan teks sistem
      errorMethodCount: 5,
      lineLength: 50,
      colors: true,
      printEmojis: true,
    ),
  );
}

// --- 2. Provider Database ---
@Riverpod(keepAlive: true)
AppDatabase appDatabase(AppDatabaseRef ref) {
  return AppDatabase();
}
