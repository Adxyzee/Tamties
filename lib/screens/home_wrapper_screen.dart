import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../models/user.dart';
import 'home_screen.dart';
import 'admin_home_screen.dart';


class HomeWrapperScreen extends StatelessWidget {
  const HomeWrapperScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final user = authService.currentUser;

    // Admin → admin home
    if (user?.role == UserRole.admin) {
      return const AdminHomeScreen();
    }

    // User biasa → home screen
    return const HomeScreen();
  }
}
