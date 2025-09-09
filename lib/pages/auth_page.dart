import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lioby/data/auth_store.dart';
import 'package:lioby/widgets/section_containers.dart';
import 'package:lioby/widgets/rounded_checkbox_tile.dart';
import 'package:url_launcher/url_launcher.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  bool _showPwd = false;
  bool _signup = false;
  bool _acceptedTerms = false;
  bool _acceptedPrivacy = false;

  bool get _legalAccepted => _acceptedTerms && _acceptedPrivacy;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final auth = Provider.of<AuthStore>(context);

    return Scaffold(
      appBar: AppBar(title: const SizedBox.shrink()),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final viewHeight = constraints.maxHeight;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: viewHeight - 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: (viewHeight * 0.20).clamp(80.0, 200.0),
                      child: Center(
                        child: Text(
                          'Bienvenue',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                                  .textTheme
                                  .displayLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w200,
                                    letterSpacing: -0.5,
                                  ) ??
                              const TextStyle(fontSize: 40, fontWeight: FontWeight.w200),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    RoundedSection(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _ModeChip(label: 'Connexion', selected: !_signup, onTap: () => setState(() => _signup = false)),
                              const SizedBox(width: 8),
                              _ModeChip(label: 'Inscription', selected: _signup, onTap: () => setState(() => _signup = true)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (auth.error != null)
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                              ),
                              child: Text(auth.error!, style: const TextStyle(color: Colors.red)),
                            ),
                          if (auth.error != null) const SizedBox(height: 12),
                          Form(
                            key: _formKey,
                            child: Column(
                              children: [
                                TextFormField(
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email)),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) return 'Email requis';
                                    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);
                                    return ok ? null : 'Email invalide';
                                  },
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _pwdCtrl,
                                  obscureText: !_showPwd,
                                  decoration: InputDecoration(
                                    labelText: 'Mot de passe',
                                    prefixIcon: const Icon(Icons.lock),
                                    suffixIcon: IconButton(
                                      icon: Icon(_showPwd ? Icons.visibility_off : Icons.visibility, color: Colors.black),
                                      onPressed: () => setState(() => _showPwd = !_showPwd),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) return 'Mot de passe requis';
                                    if (v.trim().length < 6) return '6 caractères minimum';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Avant de continuer',
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                RoundedCheckboxTile(
                                  title: "Conditions d'utilisation",
                                  value: _acceptedTerms,
                                  onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
                                ),
                                RoundedCheckboxTile(
                                  title: 'Politique de confidentialité',
                                  value: _acceptedPrivacy,
                                  onChanged: (v) => setState(() => _acceptedPrivacy = v ?? false),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.link, size: 18, color: Colors.black),
                                    const SizedBox(width: 6),
                                    TextButton(
                                      onPressed: _openLegal,
                                      child: const Text('Lire les Conditions et la Politique'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.black,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    onPressed: auth.isLoading || !_legalAccepted ? null : () => _submit(auth),
                                    child: auth.isLoading
                                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                        : Text(_signup ? 'Créer le compte' : 'Se connecter'),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: auth.isLoading ? null : () => setState(() => _signup = !_signup),
                                  child: Text(_signup ? 'Vous avez déjà un compte ? Connexion' : 'Pas de compte ? Inscription'),
                                ),
                                const SizedBox(height: 16),
                                Row(children: [
                                  Expanded(child: Divider(color: Colors.black.withValues(alpha: 0.2))),
                                  const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('ou')),
                                  Expanded(child: Divider(color: Colors.black.withValues(alpha: 0.2))),
                                ]),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: Colors.black,
                                      side: BorderSide(color: Colors.black.withValues(alpha: 0.3)),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    onPressed: auth.isLoading || !_legalAccepted ? null : () async { await auth.signInWithGoogle(); },
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: const [
                                        Icon(Icons.login, color: Colors.black),
                                        SizedBox(width: 8),
                                        Text('Continuer avec Google'),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: (viewHeight * 0.18).clamp(60.0, 160.0).toDouble(),
                      child: const Center(),
                    ),
                    const SizedBox(height: 12),
                    _SecurityNote(color: scheme),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _submit(AuthStore auth) async {
    if (!_formKey.currentState!.validate()) return;
    final email = _emailCtrl.text.trim();
    final pwd = _pwdCtrl.text;
    if (_signup) {
      await auth.signUp(email: email, password: pwd);
    } else {
      await auth.signIn(email: email, password: pwd);
    }
  }

  Future<void> _openLegal() async {
    final url = Uri.parse('https://sites.google.com/view/lioby/accueil');
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Impossible d'ouvrir le lien")));
    }
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? Colors.black : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withValues(alpha: 0.2)),
        ),
        child: Text(
          label,
          style: TextStyle(color: selected ? Colors.white : Colors.black, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _SecurityNote extends StatelessWidget {
  const _SecurityNote({required this.color});
  final ColorScheme color;

  @override
  Widget build(BuildContext context) {
    return RoundedSection(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: Colors.black),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "Vos identifiants sont stockés localement pour cette démo. Pour une appli en production, utilisez un service sécurisé.",
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black),
              softWrap: true,
              overflow: TextOverflow.ellipsis,
              maxLines: 3,
            ),
          ),
        ],
      ),
    );
  }
}
