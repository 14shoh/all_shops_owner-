import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    if (authProvider.isLoading) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    final success = await authProvider.login(
      _usernameController.text.trim(),
      _passwordController.text,
    );

    if (!mounted) return;
    if (success) {
      context.go('/home');
    } else {
      setState(() => _error = authProvider.error ?? 'Не удалось войти. Попробуйте ещё раз.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AuthProvider, bool>((auth) => auth.isLoading);

    return Scaffold(
      backgroundColor: AppTheme.railColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 56,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Transform.rotate(
                              angle: -0.1,
                              child: const TagBadge(
                                icon: Icons.sell_rounded,
                                color: AppTheme.accentColor,
                                size: 42,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'All Shops',
                              style: AppTheme.display(size: 16, color: Colors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'Кабинет владельца',
                          style: AppTheme.display(size: 30, color: Colors.white, height: 1.1),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Выручка, склад и долги вашего магазина в одном месте.',
                          style: AppTheme.body(size: 15, color: const Color(0xFFA9B8CB)),
                        ),
                        const SizedBox(height: 28),
                        ReceiptCard(
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text('Вход', style: AppTheme.display(size: 18)),
                                const SizedBox(height: 14),
                                const DashedLine(),
                                const SizedBox(height: 18),
                                if (_error != null) ...[
                                  _LoginError(message: _error!),
                                  const SizedBox(height: 16),
                                ],
                                TextFormField(
                                  controller: _usernameController,
                                  textInputAction: TextInputAction.next,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  autofillHints: const [AutofillHints.username],
                                  decoration: const InputDecoration(
                                    labelText: 'Логин',
                                    prefixIcon: Icon(Icons.person_outline_rounded),
                                  ),
                                  onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Введите логин';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _passwordController,
                                  focusNode: _passwordFocus,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  decoration: InputDecoration(
                                    labelText: 'Пароль',
                                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePassword ? 'Показать пароль' : 'Скрыть пароль',
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                      ),
                                      onPressed: () {
                                        setState(() => _obscurePassword = !_obscurePassword);
                                      },
                                    ),
                                  ),
                                  onFieldSubmitted: (_) => _handleLogin(),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Введите пароль';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 20),
                                GradientButton(
                                  text: 'Войти',
                                  isLoading: isLoading,
                                  onPressed: _handleLogin,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'Логин и пароль выдаёт администратор.',
                          style: AppTheme.body(size: 13.5, color: const Color(0xFF8FA0B6)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LoginError extends StatelessWidget {
  final String message;

  const _LoginError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.errorSoft,
          borderRadius: BorderRadius.circular(AppTheme.radiusMD),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline_rounded, color: AppTheme.errorColor, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: AppTheme.body(
                  size: 13.5,
                  weight: FontWeight.w500,
                  color: const Color(0xFF8E1A39),
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}