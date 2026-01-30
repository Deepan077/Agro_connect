import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:agro_connect/core/providers/auth_provider.dart';
import 'package:agro_connect/core/enums/user_role.dart';

/// Utility class for role-based access control
class RoleAccess {
  /// Check if current user has required role(s)
  static bool hasRole(BuildContext context, List<UserRole> allowedRoles) {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.currentUser;
    return user != null && allowedRoles.contains(user.role);
  }

  /// Check if current user has specific role
  static bool hasSpecificRole(BuildContext context, UserRole role) {
    return hasRole(context, [role]);
  }

  /// Get access denied widget
  static Widget accessDeniedWidget(BuildContext context, String requiredRole) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Access Denied'),
        backgroundColor: Colors.red,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Access Denied',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This feature is only available for $requiredRole.',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }

  /// Wrap widget with role check
  static Widget withRoleCheck(
    BuildContext context,
    List<UserRole> allowedRoles,
    String requiredRoleMessage,
    Widget child,
  ) {
    if (hasRole(context, allowedRoles)) {
      return child;
    }
    return accessDeniedWidget(context, requiredRoleMessage);
  }
}
