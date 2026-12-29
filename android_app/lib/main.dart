import 'package:material_ui/material_ui.dart';

import 'bill_list_page.dart';
import 'bill_store.dart';
import 'reminders.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final reminders = Reminders();
  await reminders.init();
  final store = BillStore(onSaved: reminders.reschedule);
  await store.load();
  runApp(NhacHanApp(store: store, reminders: reminders));
}

class NhacHanApp extends StatelessWidget {
  const NhacHanApp({super.key, required this.store, required this.reminders});

  final BillStore store;
  final Reminders reminders;

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF0D8075);
    return MaterialApp(
      title: 'Nhắc Hạn',
      debugShowCheckedModeBanner: false,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: seed)),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
      ),
      home: BillListPage(store: store, reminders: reminders),
    );
  }
}
