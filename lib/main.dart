import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';

import 'core/subscription/http_subscription_repository.dart';
import 'core/subscription/subscription_credential_store.dart';
import 'core/subscription/subscription_repository.dart';
import 'domain/subscription.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AexvaApp());
}

class AexvaApp extends StatelessWidget {
  const AexvaApp({
    super.key,
    this.subscriptionRepository,
    this.credentialStore,
  });

  final SubscriptionRepository? subscriptionRepository;
  final SubscriptionCredentialStore? credentialStore;

  @override
  Widget build(BuildContext context) {
    const brand = Color(0xFF7955E8);
    return MaterialApp(
      title: 'AEXVA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: brand,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF101018),
        cardTheme: CardThemeData(
          color: const Color(0xFF1A1A26),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      home: HomeScreen(
        subscriptionRepository:
            subscriptionRepository ?? HttpSubscriptionRepository(),
        credentialStore: credentialStore ?? SecureSubscriptionCredentialStore(),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.subscriptionRepository,
    required this.credentialStore,
  });

  final SubscriptionRepository subscriptionRepository;
  final SubscriptionCredentialStore credentialStore;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _subscriptionController = TextEditingController();
  AexvaSubscription? _subscription;
  String? _selectedServerId;
  String? _errorMessage;
  bool _isImporting = false;
  bool _isRestoring = true;
  bool _hasSavedCredential = false;
  bool _isRemoving = false;

  @override
  void initState() {
    super.initState();
    _restoreSubscription();
  }

  Future<void> _restoreSubscription() async {
    try {
      final savedUrl = await widget.credentialStore.readSubscriptionUrl();
      if (savedUrl != null) {
        if (mounted) setState(() => _hasSavedCredential = true);
        final uri = Uri.tryParse(savedUrl);
        if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
          await widget.credentialStore.deleteSubscriptionUrl();
          if (mounted) setState(() => _hasSavedCredential = false);
        } else {
          final subscription = await widget.subscriptionRepository.fetch(uri);
          if (!mounted) return;
          setState(() {
            _subscription = subscription;
            _selectedServerId = subscription.servers.first.id;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Не удалось восстановить подписку. Проверь подключение к интернету.';
        });
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<void> _removeSubscription() async {
    setState(() => _isRemoving = true);
    try {
      await widget.credentialStore.deleteSubscriptionUrl();
      if (!mounted) return;
      setState(() {
        _subscription = null;
        _selectedServerId = null;
        _hasSavedCredential = false;
        _subscriptionController.clear();
        _errorMessage = null;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Не удалось удалить сохранённую подписку.',
        );
      }
    } finally {
      if (mounted) setState(() => _isRemoving = false);
    }
  }

  @override
  void dispose() {
    _subscriptionController.dispose();
    super.dispose();
  }

  Future<void> _importSubscription() async {
    final value = _subscriptionController.text.trim();
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment) {
      setState(() {
        _errorMessage = 'Укажи корректную HTTPS-ссылку подписки AEXVA.';
      });
      return;
    }

    setState(() {
      _isImporting = true;
      _errorMessage = null;
    });
    FocusScope.of(context).unfocus();

    try {
      final subscription = await widget.subscriptionRepository.fetch(uri);
      if (!mounted) return;
      setState(() {
        _subscription = subscription;
        _selectedServerId = subscription.servers.first.id;
      });
      try {
        await widget.credentialStore.saveSubscriptionUrl(uri.toString());
        if (mounted) setState(() => _hasSavedCredential = true);
      } catch (_) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Подписка загружена, но не удалось безопасно сохранить её на устройстве.';
          });
        }
      }
    } on SubscriptionFetchException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Не удалось загрузить подписку. Попробуй ещё раз.';
      });
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final subscription = _subscription;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
              children: [
                _buildHeader(colors),
                const SizedBox(height: 42),
                const Text(
                  'Твой интернет.\nТвои правила.',
                  style: TextStyle(
                    fontSize: 31,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Добавь подписку AEXVA, выбери сервер и подключись.',
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 30),
                _buildSubscriptionCard(colors, subscription),
                if (subscription != null) ...[
                  const SizedBox(height: 18),
                  _buildServerList(colors, subscription),
                ],
                const SizedBox(height: 18),
                _buildConnectionCard(colors, subscription),
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    'AEXVA Client · ранний прототип',
                    style: TextStyle(
                      color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme colors) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF9B78FF), Color(0xFF5B35C9)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(Icons.bolt_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        const Text(
          'AEXVA',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
        const Spacer(),
        Icon(Icons.shield_outlined, color: colors.primary),
      ],
    );
  }

  Widget _buildSubscriptionCard(
    ColorScheme colors,
    AexvaSubscription? subscription,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Подписка',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            Text(
              'Вставь персональную ссылку AEXVA',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _subscriptionController,
              keyboardType: TextInputType.url,
              autocorrect: false,
              enabled: !_isImporting && !_isRestoring,
              decoration: InputDecoration(
                hintText: 'https://…',
                prefixIcon: const Icon(Icons.link_rounded),
                filled: true,
                fillColor: const Color(0xFF11111A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isImporting || _isRestoring
                    ? null
                    : _importSubscription,
                icon: _isImporting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_link_rounded),
                label: Text(_isImporting ? 'Загрузка…' : 'Добавить подписку'),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: const TextStyle(color: Color(0xFFFF8585), fontSize: 12),
              ),
            ],
            if (_isRestoring) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 6),
              Text(
                'Проверяем сохранённую подписку…',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
              ),
            ],
            if (subscription != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: Color(0xFF4CCB8A),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Срок подписки: ${_formatDate(subscription.expiresAt)}',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (_hasSavedCredential) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _isRemoving ? null : _removeSubscription,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(
                    _isRemoving ? 'Удаление…' : 'Удалить подписку с устройства',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildServerList(ColorScheme colors, AexvaSubscription subscription) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Серверы · ${subscription.servers.length}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ...subscription.servers.map(
          (server) => Card(
            child: ListTile(
              selected: server.id == _selectedServerId,
              onTap: () => setState(() => _selectedServerId = server.id),
              leading: CircleAvatar(
                backgroundColor: colors.primaryContainer,
                child: Text(server.countryCode),
              ),
              title: Text(server.name),
              trailing: Icon(
                server.id == _selectedServerId
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: server.id == _selectedServerId
                    ? colors.primary
                    : colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConnectionCard(
    ColorScheme colors,
    AexvaSubscription? subscription,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: colors.outlineVariant, width: 2),
              ),
              child: Icon(
                Icons.power_settings_new_rounded,
                size: 43,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Не подключено',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Text(
              subscription == null
                  ? 'Сначала добавь подписку'
                  : 'Сервер: ${subscription.servers.firstWhere((server) => server.id == _selectedServerId).name}. Подключение станет доступно после проверки VPN-ядра.',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            const SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: null, child: Text('Подключиться')),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
}
