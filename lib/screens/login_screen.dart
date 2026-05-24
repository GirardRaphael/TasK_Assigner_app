import 'package:flutter/material.dart';

import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onLogin});
  final Future<void> Function(String email, String password) onLogin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      await widget.onLogin(_emailCtrl.text.trim(), _passCtrl.text);
    } catch (e) {
      if (mounted) setState(() => _error = _friendly(e.toString()));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _friendly(String e) {
    if (e.contains('NotAuthorizedException') || e.contains('Incorrect')) {
      return 'Courriel ou mot de passe incorrect.';
    }
    if (e.contains('UserNotFoundException')) return 'Compte introuvable.';
    if (e.contains('UserNotConfirmedException')) {
      return 'Compte non confirmé. Vérifiez votre courriel.';
    }
    return 'Erreur de connexion. Réessayez.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Row(
        children: [
          // ── Left panel (visible on wide screens) ──────────────────────────
          if (MediaQuery.sizeOf(context).width > 700)
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF312E81), Color(0xFF4F46E5), Color(0xFF7C3AED)],
                  ),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Logo(light: true),
                      Spacer(),
                      Text('Gérez les stages\nde manière intelligente.',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              height: 1.2)),
                      SizedBox(height: 20),
                      Text(
                        'Assignez, suivez et validez les tâches de stage\navec l\'aide de l\'intelligence artificielle.',
                        style: TextStyle(
                            color: Color(0xFFBFBFFF),
                            fontSize: 16,
                            height: 1.6),
                      ),
                      SizedBox(height: 48),
                      _FeaturePill(Icons.auto_awesome, 'Génération IA avec Bedrock'),
                      SizedBox(height: 12),
                      _FeaturePill(Icons.task_alt, 'Suivi des tâches en temps réel'),
                      SizedBox(height: 12),
                      _FeaturePill(Icons.notifications_active, 'Notifications instantanées'),
                      Spacer(),
                    ],
                  ),
                ),
              ),
            ),

          // ── Right panel — login form ───────────────────────────────────────
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (MediaQuery.sizeOf(context).width <= 700)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 32),
                            child: _Logo(light: false),
                          ),
                        const Text('Bienvenue',
                            style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary)),
                        const SizedBox(height: 6),
                        const Text('Connectez-vous à votre espace de gestion',
                            style: TextStyle(
                                color: AppTheme.textSecondary, fontSize: 14)),
                        const SizedBox(height: 32),

                        // Email
                        const _FieldLabel('Courriel'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'vous@exemple.com',
                            prefixIcon: Icon(Icons.mail_outline_rounded, size: 18),
                          ),
                          validator: (v) =>
                              (v == null || !v.contains('@')) ? 'Courriel invalide' : null,
                        ),
                        const SizedBox(height: 16),

                        // Password
                        const _FieldLabel('Mot de passe'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _passCtrl,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _loading ? null : _submit(),
                          decoration: InputDecoration(
                            hintText: '••••••••',
                            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                size: 18,
                              ),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty) ? 'Requis' : null,
                        ),

                        // Error
                        if (_error != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.redLight,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppTheme.red.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline,
                                    color: AppTheme.red, size: 16),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(_error!,
                                      style: const TextStyle(
                                          color: AppTheme.red, fontSize: 13)),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 24),

                        // Submit
                        SizedBox(
                          height: 48,
                          child: FilledButton(
                            onPressed: _loading ? null : _submit,
                            child: _loading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white))
                                : const Text('Se connecter',
                                    style: TextStyle(
                                        fontSize: 15, fontWeight: FontWeight.w700)),
                          ),
                        ),

                        const SizedBox(height: 32),
                        const Divider(),
                        const SizedBox(height: 16),
                        const Center(
                          child: Text(
                            'InternTask AI Cloud — Powered by AWS Bedrock',
                            style: TextStyle(
                                color: AppTheme.textSecondary, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.light});
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: light ? Colors.white.withOpacity(0.2) : AppTheme.primaryLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.school_rounded,
              color: light ? Colors.white : AppTheme.primary, size: 20),
        ),
        const SizedBox(width: 10),
        Text('InternTask AI',
            style: TextStyle(
                color: light ? Colors.white : AppTheme.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800)),
      ],
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white, size: 16),
        ),
        const SizedBox(width: 10),
        Text(label,
            style: const TextStyle(color: Color(0xFFE0E7FF), fontSize: 14)),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 13,
          fontWeight: FontWeight.w600));
}
