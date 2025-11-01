import 'package:flutter/material.dart';
import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/app_enums.dart';
import 'edit_profile_screen.dart';
import 'theme_settings_screen.dart';
import 'language_settings_screen.dart';
import 'privacy_screen.dart';
import '../../services/session_manager.dart';
import '../../models/user_model.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  ThemeOption _selectedTheme = ThemeOption.system;
  String _selectedLanguage = "Português";
  bool _notificationsEnabled = true;
  UserModel? _currentUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = await SessionManager.getUserData();
    if (mounted) {
      setState(() {
        _currentUser = user;
        _isLoading = false;
      });
    }
  }

  String _getThemeText(ThemeOption theme) {
    switch (theme) {
      case ThemeOption.light:
        return "Claro";
      case ThemeOption.dark:
        return "Escuro";
      case ThemeOption.system:
        return "Automático";
    }
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirmar Saída'),
          content: const Text('Você tem certeza que deseja sair?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Sair'),
              onPressed: () async {
                await SessionManager.setLoggedIn(false);
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (Route<dynamic> route) => false,
                );
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // suas cores originais
    const Color colorPrimary = Color(0xFF0E520E);
    const Color colorAccent = Color(0xFFFDB94F);
    final Color colorCard = Theme.of(context).colorScheme.surface;
    final Color colorTextTitle = Theme.of(context).colorScheme.onSurface;
    final Color colorTextSubtitle = Theme.of(context).colorScheme.onSurfaceVariant;
    final Color colorTextSection = Theme.of(context).colorScheme.onSurfaceVariant;
    final Color colorIconBackground = Theme.of(context).colorScheme.surface;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: colorPrimary,
        elevation: 0,
        toolbarHeight: 80,
        automaticallyImplyLeading: false, // remove botão de voltar
        title: Text(
          "Menu do Usuário",
          style: GoogleFonts.montserratAlternates(
            color: colorAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  MediaQuery.of(context).padding.bottom + 24,
                ),
                children: [
                  // Card de Perfil
                  _buildOptionCard(
                    onTap: null, // No tap action for profile card
                    isProfile: true,
                    titleWidget: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _currentUser?.name ?? "Usuário",
                          style: GoogleFonts.montserratAlternates(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: colorTextTitle),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _currentUser?.email ?? "email@exemplo.com",
                          style: GoogleFonts.workSans(
                              color: colorTextSubtitle, fontSize: 14),
                        ),
                      ],
                    ),
                    leadingWidget: CircleAvatar(
                      radius: 30,
                      backgroundColor: colorPrimary,
                      backgroundImage: _currentUser?.photoUrl != null
                          ? NetworkImage(_currentUser!.photoUrl!)
                          : null,
                      child: _currentUser?.photoUrl == null
                          ? Text(
                              _currentUser?.name.isNotEmpty == true
                                  ? _currentUser!.name[0].toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Minha Conta
                  Padding(
                    padding: const EdgeInsets.only(left: 4.0),
                    child: Text("Minha Conta",
                        style: GoogleFonts.montserratAlternates(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: colorTextSection)),
                  ),
                  const SizedBox(height: 8),
                  _buildOptionCard(
                      icon: BootstrapIcons.person,
                      title: "Meu perfil",
                      subtitle: "Editar informações Pessoais",
                      onTap: () async {
                        final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    const EditProfileScreen()));
                        // Reload user data if profile was updated
                        if (result == true) {
                          _loadUserData();
                        }
                      }),
                  const SizedBox(height: 24),

                  // Preferências em um card
                  Padding(
                    padding: const EdgeInsets.only(left: 4.0),
                    child: Text("Preferência do app",
                        style: GoogleFonts.montserratAlternates(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: colorTextSection)),
                  ),
                  const SizedBox(height: 8),

                  // Idioma - Card separado
                  Card(
                    elevation: 1.5,
                    shadowColor: Colors.black.withOpacity(0.08),
                    color: colorCard,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: _buildPreferenceItem(
                      icon: BootstrapIcons.translate,
                      title: "Idioma",
                      subtitle: _selectedLanguage,
                      onTap: () async {
                        final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) =>
                                    LanguageSettingsScreen(
                                        currentLanguage:
                                            _selectedLanguage)));
                        if (result != null && mounted) {
                          setState(() => _selectedLanguage = result);
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Tema - Card separado
                  Card(
                    elevation: 1.5,
                    shadowColor: Colors.black.withOpacity(0.08),
                    color: colorCard,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: _buildPreferenceItem(
                      icon: BootstrapIcons.moon,
                      title: "Tema",
                      subtitle: _getThemeText(_selectedTheme),
                      onTap: () async {
                        final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => ThemeSettingsScreen(
                                    currentTheme: _selectedTheme)));
                        if (result != null && mounted) {
                          setState(() => _selectedTheme = result);
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Notificações - Card separado
                  Card(
                    elevation: 1.5,
                    shadowColor: Colors.black.withOpacity(0.08),
                    color: colorCard,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: _buildPreferenceItem(
                      icon: BootstrapIcons.bell,
                      title: "Notificações",
                      subtitle: "Gerenciar alertas",
                      trailing: Switch(
                        value: _notificationsEnabled,
                        onChanged: (value) =>
                            setState(() => _notificationsEnabled = value),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Privacidade - Card separado
                  Card(
                    elevation: 1.5,
                    shadowColor: Colors.black.withOpacity(0.08),
                    color: colorCard,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: _buildPreferenceItem(
                      icon: BootstrapIcons.shield,
                      title: "Privacidade",
                      subtitle: "Controle e Segurança",
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const PrivacyScreen())),
                    ),
                  ),

                  // Espaçamento e card Sair fora do card de preferências (visível no celular)
                  const SizedBox(height: 24),
                  _buildOptionCard(
                    icon: BootstrapIcons.box_arrow_right,
                    title: "Sair",
                    isLogout: true,
                    onTap: _showLogoutDialog,
                  ),
                ],
              ),
            ),
    );
  }

  // Helper para os cards INDIVIDUAIS
  Widget _buildOptionCard({
    String? title,
    String? subtitle,
    IconData? icon,
    Widget? trailing,
    VoidCallback? onTap,
    bool isProfile = false,
    bool isLogout = false,
    Widget? leadingWidget,
    Widget? titleWidget,
  }) {
    final Color colorCard = Theme.of(context).colorScheme.surface;
    final Color colorTextTitle = Theme.of(context).colorScheme.onSurface;
    final Color colorTextSubtitle = Theme.of(context).colorScheme.onSurfaceVariant;
    final Color colorIconBackground = Theme.of(context).colorScheme.surface;

    final Color itemColor = isLogout ? Colors.red : colorTextTitle;

    return Card(
      elevation: 1.5,
      shadowColor: Colors.black.withOpacity(0.08),
      color: colorCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: onTap,
        contentPadding: isProfile
            ? const EdgeInsets.fromLTRB(16, 8, 16, 8)
            : const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        leading: leadingWidget ??
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colorIconBackground,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon!, size: 22, color: itemColor),
            ),
        title: titleWidget ??
            Text(title!,
                style: GoogleFonts.montserratAlternates(
                    fontWeight: FontWeight.bold, color: itemColor)),
        subtitle: isProfile
            ? null
            : (subtitle != null
                ? Text(subtitle,
                    style: GoogleFonts.workSans(color: colorTextSubtitle))
                : null),
        trailing: trailing ??
            (onTap != null
                ? const Icon(Icons.chevron_right, color: Colors.grey, size: 20)
                : null),
      ),
    );
  }

  // Helper para os itens dentro do card de preferências
  Widget _buildPreferenceItem({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    bool isLogout = false,
  }) {
    final Color itemColor = isLogout ? Colors.red : Theme.of(context).colorScheme.onSurface;
    final Color iconBgColor = Theme.of(context).brightness == Brightness.dark
        ? Theme.of(context).colorScheme.surface.withValues(alpha: 0.3)
        : const Color(0xFFF0F0F0);

    Widget? computedTrailing = trailing ??
        (onTap != null ? const Icon(Icons.chevron_right, color: Colors.grey, size: 20) : null);

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconBgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 22, color: itemColor),
      ),
      title: Text(title,
          style: TextStyle(fontWeight: FontWeight.bold, color: itemColor)),
      subtitle: subtitle != null
          ? Text(subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))
          : null,
      trailing: computedTrailing,
    );
  }
}
