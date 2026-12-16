import 'package:flutter/foundation.dart';
import 'package:logistica/models/app_role.dart';

class RoleViewModel extends ChangeNotifier {
  AppRole? _selectedRole;

  AppRole? get selectedRole => _selectedRole;

  void selectRole(AppRole role) {
    if (_selectedRole == role) return;
    _selectedRole = role;
    notifyListeners();
  }

  void clearRole() {
    if (_selectedRole == null) return;
    _selectedRole = null;
    notifyListeners();
  }
}
