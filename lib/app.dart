import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/customers/data/repositories/customer_repository.dart';
import 'features/customers/data/services/customer_api_service.dart';
import 'features/customers/data/services/customer_cache_service.dart';
import 'features/customers/presentation/providers/customer_list_provider.dart';
import 'features/customers/presentation/screens/customer_list_screen.dart';

/// Root widget that wires up theming and Provider-based dependency injection.
class CustomerDirectoryApp extends StatefulWidget {
  const CustomerDirectoryApp({super.key, this.repository});

  /// Allows tests to inject a fake [CustomerRepository].
  final CustomerRepository? repository;

  @override
  State<CustomerDirectoryApp> createState() => _CustomerDirectoryAppState();
}

class _CustomerDirectoryAppState extends State<CustomerDirectoryApp> {
  CustomerApiService? _apiService;
  late final CustomerRepository _repository;

  @override
  void initState() {
    super.initState();
    if (widget.repository != null) {
      _repository = widget.repository!;
    } else {
      _apiService = CustomerApiService();
      _repository = ApiCustomerRepository(
        apiService: _apiService!,
        cacheService: CustomerCacheService(),
      );
    }
  }

  @override
  void dispose() {
    _apiService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<CustomerRepository>.value(value: _repository),
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider()..loadSavedTheme(),
        ),
        ChangeNotifierProvider<CustomerListProvider>(
          create: (context) => CustomerListProvider(
            repository: context.read<CustomerRepository>(),
          )..loadInitial(),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'Customer Directory',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeProvider.themeMode,
            home: const CustomerListScreen(),
          );
        },
      ),
    );
  }
}
