import 'package:flutter/material.dart';

import 'app.dart';
import 'data/db_factory.dart';
import 'services/firebase_auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDatabaseFactory();
  await FirebaseAuthService.instance.ensureInitialized();
  runApp(const ManikAksesorisApp());
}
