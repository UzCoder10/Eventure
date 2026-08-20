import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  
  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String _selectedRole = 'Student'; // Default role
  String _errorMessage = '';
  bool _isUsernameValid = true;
  bool _checkingUsername = false;
  Timer? _debounce;

  String? _validateUsername(String username, BuildContext context) {
    final l = AppLocalizations.of(context);
    final trimmedLower = username.toLowerCase();
    if (trimmedLower.isEmpty) {
      return l.get('usernameEmpty');
    }
    if (trimmedLower.length < 3) {
      return l.get('usernameShort');
    }
    if (trimmedLower.contains('@')) {
      return l.get('usernameAtSymbol');
    }
    if (trimmedLower.contains(' ')) {
      return l.get('usernameSpaces');
    }
    final validCharacters = RegExp(r'^[a-zA-Z0-9_.]+$');
    if (!validCharacters.hasMatch(trimmedLower)) {
      return l.get('usernameSpecialChars');
    }
    return null; // Valid
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    if (!_isLogin) {
      final usernameVal = _usernameController.text;
      final validationError = _validateUsername(usernameVal, context);
      if (validationError != null) {
        setState(() {
          _isUsernameValid = false;
          _errorMessage = validationError;
        });
        HapticFeedback.vibrate();
        return;
      }
      if (!_isUsernameValid) {
        setState(() => _errorMessage = _errorMessage.isNotEmpty ? _errorMessage : l.get('pleaseChooseValidUsername'));
        HapticFeedback.vibrate();
        return;
      }
    }

    HapticFeedback.mediumImpact();
    setState(() { _isLoading = true; _errorMessage = ''; });

    final authService = Provider.of<FirebaseAuthService>(context, listen: false);
    try {
      if (_isLogin) {
        await authService.signIn(_emailController.text.trim(), _passwordController.text);
        if (mounted) context.go('/explore');
      } else {
        await authService.signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          fullName: _nameController.text.trim(),
          username: _usernameController.text.trim().toLowerCase(),
          role: _selectedRole, 
          userCategory: _selectedRole,
          phoneNumber: _phoneController.text.trim(),
        );
        if (mounted) {
          context.go('/interests-onboarding');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().contains(']')
              ? e.toString().split(']').last.trim()
              : e.toString();
        });
        HapticFeedback.vibrate();
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onUsernameChanged(String value) {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    
    final l = AppLocalizations.of(context);
    final validationError = _validateUsername(value, context);
    if (validationError != null) {
      setState(() {
        _isUsernameValid = false;
        _errorMessage = validationError;
      });
      return;
    }

    setState(() {
      _checkingUsername = true;
      _errorMessage = '';
    });

    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final authService = Provider.of<FirebaseAuthService>(context, listen: false);
      final isAvailable = await authService.checkUsernameAvailability(value.trim().toLowerCase());
      if (mounted) {
        setState(() {
          _isUsernameValid = isAvailable;
          _checkingUsername = false;
          if (!isAvailable) _errorMessage = l.get('usernameTaken');
        });
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final inputBg = isDark ? theme.colorScheme.surface : Colors.grey.shade100;
    final borderSide = isDark ? BorderSide.none : BorderSide(color: Colors.grey.shade300);
    final textColor = isDark ? Colors.white : Colors.black87;
    final labelColor = isDark ? Colors.grey.shade400 : Colors.grey.shade700;

    return Scaffold(
      body: SafeArea(
        child: IgnorePointer(
          ignoring: _isLoading,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            children: [
              const SizedBox(height: 40),
              Center(
                child: Hero(
                  tag: 'app_logo',
                  child: Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withAlpha(25),
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => 
                          Icon(LucideIcons.rocket, size: 40, color: colorScheme.primary),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
                child: Text(
                  _isLogin ? l.get('welcomeBack') : l.get('joinEventure'),
                  key: ValueKey<bool>(_isLogin),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: textColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l.get('unlockOpportunities'),
                style: theme.textTheme.bodyLarge?.copyWith(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),

              // Name + Username + Phone + Role (register only)
              AnimatedSize(
                duration: const Duration(milliseconds: 300), curve: Curves.easeInOut,
                child: _isLogin ? const SizedBox.shrink() : Column(children: [
                  TextField(
                    controller: _usernameController,
                    onChanged: _onUsernameChanged,
                    textInputAction: TextInputAction.next,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      labelText: l.get('username'),
                      labelStyle: TextStyle(color: labelColor),
                      prefixIcon: Icon(LucideIcons.atSign, color: _isUsernameValid ? Colors.grey.shade400 : Colors.red),
                      suffixIcon: _checkingUsername 
                        ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))
                        : (_usernameController.text.isNotEmpty ? Icon(_isUsernameValid ? LucideIcons.check : LucideIcons.x, color: _isUsernameValid ? Colors.green : Colors.red) : null),
                      filled: true, fillColor: inputBg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: borderSide),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: borderSide),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      labelText: l.get('fullName'),
                      labelStyle: TextStyle(color: labelColor),
                      prefixIcon: Icon(LucideIcons.user, color: Colors.grey.shade400),
                      filled: true, fillColor: inputBg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: borderSide),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: borderSide),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      labelText: l.get('phoneNumber'),
                      labelStyle: TextStyle(color: labelColor),
                      prefixIcon: Icon(LucideIcons.phone, color: Colors.grey.shade400),
                      filled: true, fillColor: inputBg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: borderSide),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: borderSide),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: inputBg,
                      borderRadius: BorderRadius.circular(16),
                      border: isDark ? null : Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(children: [
                      Row(children: [
                        _roleChip(l.get('roleStudent'), _selectedRole == 'Student', colorScheme.primary, () {
                          setState(() => _selectedRole = 'Student');
                        }, isDark: isDark),
                        _roleChip(l.get('roleAcademic'), _selectedRole == 'Academic', colorScheme.primary, () {
                          setState(() => _selectedRole = 'Academic');
                        }, isDark: isDark),
                      ]),
                      const SizedBox(height: 4),
                      Row(children: [
                        _roleChip(l.get('roleProfessional'), _selectedRole == 'Professional', colorScheme.primary, () {
                          setState(() => _selectedRole = 'Professional');
                        }, isDark: isDark),
                        _roleChip(l.get('roleOrganizer'), _selectedRole == 'Organizer', colorScheme.secondary, () {
                          setState(() => _selectedRole = 'Organizer');
                        }, isSpecial: true, isDark: isDark),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 16),
                ]),
              ),

              TextField(
                controller: _emailController, keyboardType: TextInputType.emailAddress,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: _isLogin ? '${l.get('username')} or ${l.get('email')}' : l.get('email'),
                  labelStyle: TextStyle(color: labelColor),
                  prefixIcon: Icon(_isLogin ? LucideIcons.userCheck : LucideIcons.mail, color: Colors.grey.shade400),
                  filled: true, fillColor: inputBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: borderSide),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: borderSide),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                style: TextStyle(color: textColor),
                decoration: InputDecoration(
                  labelText: l.get('password'),
                  labelStyle: TextStyle(color: labelColor),
                  prefixIcon: Icon(LucideIcons.lock, color: Colors.grey.shade400),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? LucideIcons.eyeOff : LucideIcons.eye,
                      color: Colors.grey.shade400,
                    ),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  filled: true, fillColor: inputBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: borderSide),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: borderSide),
                ),
              ),

              if (_errorMessage.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Icon(LucideIcons.alertCircle, color: Colors.red.shade400, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_errorMessage, style: TextStyle(color: Colors.red.shade600, fontSize: 13))),
                  ]),
                ),
              ],

              const SizedBox(height: 32),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 24, height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(_isLogin ? l.get('login') : l.get('getStarted'),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 24),
              TextButton(
                onPressed: () { HapticFeedback.lightImpact(); setState(() => _isLogin = !_isLogin); },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    _isLogin ? l.get('newToEventure') : l.get('alreadyHaveAccount'),
                    key: ValueKey<bool>(_isLogin),
                    style: TextStyle(color: colorScheme.secondary, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleChip(String label, bool isSelected, Color color, VoidCallback onTap, {bool isSpecial = false, required bool isDark}) {
    return Expanded(
      child: GestureDetector(
        onTap: () { HapticFeedback.lightImpact(); onTap(); },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 14),
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSelected ? color : (isDark ? Colors.transparent : Colors.grey.shade200),
            borderRadius: BorderRadius.circular(12),
            border: isSpecial ? Border.all(color: color.withAlpha(50)) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isSpecial) ...[
                Icon(LucideIcons.star, size: 14, color: isSelected ? Colors.white : color),
                const SizedBox(width: 4),
              ],
              Text(label, style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : (isDark ? Colors.grey.shade400 : Colors.grey.shade800),
              )),
            ],
          ),
        ),
      ),
    );
  }
}
