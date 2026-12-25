import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/subscription/aexva_subscription_link.dart';
import 'core/subscription/http_subscription_repository.dart';
import 'core/subscription/subscription_credential_store.dart';
import 'core/subscription/subscription_repository.dart';
import 'core/vpn/http_engine_profile_repository.dart';
import 'core/vpn/sing_box_vpn_engine.dart';
import 'core/vpn/vpn_engine.dart';
import 'domain/subscription.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(AexvaApp(incomingLinks: AppLinks().uriLinkStream));
}

class AexvaApp extends StatelessWidget {
  const AexvaApp({
    super.key,
    this.subscriptionRepository,
    this.credentialStore,
    this.vpnEngine,
    this.incomingLinks,
  });

  final SubscriptionRepository? subscriptionRepository;
  final SubscriptionCredentialStore? credentialStore;
  final VpnEngine? vpnEngine;
  final Stream<Uri>? incomingLinks;

  @override
  Widget build(BuildContext context) {
    const brand = Color(0xFF7955E8);
    final store = credentialStore ?? SecureSubscriptionCredentialStore();
    final engine =
        vpnEngine ??
        SingBoxVpnEngine(
          profileRepository: HttpEngineProfileRepository(
            credentialStore: store,
          ),
        );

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
        credentialStore: store,
        vpnEngine: engine,
        incomingLinks: incomingLinks,
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.subscriptionRepository,
    required this.credentialStore,
    required this.vpnEngine,
    this.incomingLinks,
  });

  final SubscriptionRepository subscriptionRepository;
  final SubscriptionCredentialStore credentialStore;
  final VpnEngine vpnEngine;
  final Stream<Uri>? incomingLinks;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _subscriptionController = TextEditingController();
  StreamSubscription<VpnConnectionState>? _connectionSubscription;
  StreamSubscription<VpnTrafficStats>? _trafficSubscription;
  StreamSubscription<Uri>? _incomingLinkSubscription;

  AexvaSubscription? _subscription;
  String? _selectedServerId;
  String? _errorMessage;
  String? _engineError;
  VpnConnectionState _vpnState = VpnConnectionState.preparing;
  VpnTrafficStats? _trafficStats;

  bool _isImporting = false;
  bool _isRefreshingSubscription = false;
  bool _isRestoring = true;
  bool _hasSavedCredential = false;
  bool _isRemoving = false;
  bool _isEngineReady = false;
  bool _isPreparingEngine = false;
  bool _isVpnActionInProgress = false;

  bool get _vpnActive =>
      _vpnState == VpnConnectionState.connected ||
      _vpnState == VpnConnectionState.reconnecting;

  AexvaServer? get _selectedServer {
    final servers = _subscription?.servers;
    if (servers == null || servers.isEmpty) return null;
    for (final server in servers) {
      if (server.id == _selectedServerId) return server;
    }
    return servers.first;
  }

  @override
  void initState() {
    super.initState();
    _incomingLinkSubscription = widget.incomingLinks?.listen(
      _handleIncomingLink,
      onError: (Object _) {},
    );
    _restoreSubscription();
    _prepareVpnEngine();
  }

  void _handleIncomingLink(Uri link) {
    if (!mounted || link.scheme != 'aexva') return;
    if (parseAexvaSubscriptionLink(link.toString()) == null) {
      setState(() => _errorMessage = 'Некорректная ссылка подписки AEXVA.');
      return;
    }
    // A deep link opens the import form; it never replaces a subscription
    // or starts a VPN connection without the user's confirmation.
    _subscriptionController.text = link.toString();
    setState(() => _errorMessage = null);
  }

  Future<void> _prepareVpnEngine() async {
    if (_isPreparingEngine) return;
    setState(() {
      _isPreparingEngine = true;
      _engineError = null;
    });
    try {
      await widget.vpnEngine.prepare();
      if (!mounted) return;
      setState(() {
        _isEngineReady = true;
        _vpnState = VpnConnectionState.disconnected;
        _engineError = null;
      });
      _connectionSubscription = widget.vpnEngine.connectionStates.listen(
        _handleConnectionState,
        onError: (Object _) {
          if (mounted) {
            setState(() {
              _vpnState = VpnConnectionState.failed;
              _engineError =
                  'Потеряна связь с VPN-движком. Перезапусти приложение.';
            });
          }
        },
      );
      _trafficSubscription = widget.vpnEngine.trafficStats.listen((stats) {
        if (mounted) setState(() => _trafficStats = stats);
      }, onError: (Object _) {});
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isEngineReady = false;
        _vpnState = VpnConnectionState.failed;
        _engineError =
            'VPN-движок пока не готов. Проверь сборку приложения и нативного ядра.';
      });
    } finally {
      if (mounted) setState(() => _isPreparingEngine = false);
    }
  }

  void _handleConnectionState(VpnConnectionState state) {
    if (!mounted) return;
    setState(() {
      _vpnState = state;
      if (state == VpnConnectionState.connected) {
        _engineError = null;
      } else if (state == VpnConnectionState.failed) {
        _engineError ??= 'Не удалось установить VPN-соединение.';
      }
      if (state == VpnConnectionState.disconnected) {
        _trafficStats = null;
      }
    });
  }

  Future<void> _restoreSubscription() async {
    try {
      final savedUrl = await widget.credentialStore.readSubscriptionUrl();
      if (savedUrl != null) {
        if (mounted) setState(() => _hasSavedCredential = true);
        final uri = Uri.tryParse(savedUrl);
        if (uri == null || !isAllowedAexvaEndpoint(uri)) {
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
          _errorMessage =
              'Не удалось восстановить подписку. Проверь подключение к интернету.';
        });
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<void> _removeSubscription() async {
    setState(() => _isRemoving = true);
    try {
      if (_vpnState == VpnConnectionState.connected ||
          _vpnState == VpnConnectionState.reconnecting) {
        await widget.vpnEngine.disconnect();
      }
      await widget.credentialStore.deleteSubscriptionUrl();
      if (!mounted) return;
      setState(() {
        _subscription = null;
        _selectedServerId = null;
        _hasSavedCredential = false;
        _subscriptionController.clear();
        _errorMessage = null;
        _engineError = null;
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
    _incomingLinkSubscription?.cancel();
    _subscriptionController.dispose();
    _connectionSubscription?.cancel();
    _trafficSubscription?.cancel();
    super.dispose();
  }

  Future<void> _importSubscription() async {
    final value = _subscriptionController.text.trim();
    final uri = parseAexvaSubscriptionLink(value);
    if (uri == null) {
      setState(() {
        _errorMessage = 'Укажи корректную ссылку aexva://';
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
      await widget.credentialStore.saveSubscriptionUrl(uri.toString());
      if (!mounted) return;
      setState(() {
        _subscription = subscription;
        _selectedServerId = subscription.servers.first.id;
        _hasSavedCredential = true;
        if (_subscriptionController.text.trim() == value) {
          _subscriptionController.clear();
        }
      });
    } on SubscriptionFetchException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Не удалось загрузить подписку или безопасно сохранить ссылку.';
      });
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  Future<AexvaSubscription?> _refreshSubscription() async {
    if (_isRefreshingSubscription || _isImporting || _isRemoving) return null;
    setState(() => _isRefreshingSubscription = true);
    try {
      final stored = await widget.credentialStore.readSubscriptionUrl();
      if (stored == null) return null;
      final subscription = await widget.subscriptionRepository.fetch(
        Uri.parse(stored),
      );
      if (!mounted) return null;
      setState(() {
        _subscription = subscription;
        _errorMessage = null;
        if (!subscription.servers.any(
          (server) => server.id == _selectedServerId,
        )) {
          _selectedServerId = subscription.servers.first.id;
        }
      });
      return subscription;
    } catch (_) {
      if (mounted)
        setState(() => _errorMessage = 'Не удалось обновить подписку.');
      return null;
    } finally {
      if (mounted) setState(() => _isRefreshingSubscription = false);
    }
  }

  Future<void> _showNativeLinks() async {
    final subscription = await _refreshSubscription();
    if (!mounted || subscription == null) return;
    if (subscription.nativeLinks.isEmpty) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ссылки для сторонних клиентов'),
        content: SizedBox(
          width: 400,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: subscription.nativeLinks.length,
            itemBuilder: (context, index) {
              final link = subscription.nativeLinks[index];
              final scheme = link.split('://').first.toUpperCase();
              return ListTile(
                title: Text('$scheme · ${index + 1}'),
                trailing: IconButton(
                  tooltip: 'Копировать',
                  icon: const Icon(Icons.copy),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: link));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Ссылка скопирована')),
                      );
                    }
                  },
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleVpn() async {
    final server = _selectedServer;
    if (server == null || !_isEngineReady || _isVpnActionInProgress) return;

    setState(() {
      _isVpnActionInProgress = true;
      _engineError = null;
    });

    try {
      if (_vpnState == VpnConnectionState.connected ||
          _vpnState == VpnConnectionState.reconnecting) {
        await widget.vpnEngine.disconnect();
      } else {
        _handleConnectionState(VpnConnectionState.connecting);
        await widget.vpnEngine.connect(server);
      }
    } on EngineProfileException catch (error) {
      if (mounted) {
        setState(() {
          _vpnState = VpnConnectionState.failed;
          _engineError = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _vpnState = VpnConnectionState.failed;
          _engineError =
              'Не удалось подключиться. Проверь доступность сервера и конфигурацию.';
        });
      }
    } finally {
      if (mounted) setState(() => _isVpnActionInProgress = false);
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
                    'AEXVA Client',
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
              enabled:
                  !_isImporting &&
                  !_isRefreshingSubscription &&
                  !_isRestoring &&
                  !_vpnActive &&
                  !_isVpnActionInProgress,
              decoration: InputDecoration(
                hintText: 'aexva://import/v1/…',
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
                onPressed:
                    _isImporting ||
                        _isRefreshingSubscription ||
                        _isRestoring ||
                        _vpnActive ||
                        _isVpnActionInProgress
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
            if (subscription != null) ...[
              TextButton.icon(
                onPressed:
                    _isRefreshingSubscription ||
                        _isImporting ||
                        _isRemoving ||
                        _vpnActive
                    ? null
                    : () => unawaited(_refreshSubscription()),
                icon: const Icon(Icons.refresh),
                label: Text(
                  _isRefreshingSubscription
                      ? 'Обновление…'
                      : 'Обновить подписку',
                ),
              ),
              if (subscription.nativeLinks.isNotEmpty)
                TextButton.icon(
                  onPressed:
                      _isRefreshingSubscription ||
                          _isImporting ||
                          _isRemoving ||
                          _vpnActive
                      ? null
                      : _showNativeLinks,
                  icon: const Icon(Icons.link),
                  label: const Text('Ссылки для сторонних клиентов'),
                ),
            ],
            if (_hasSavedCredential) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed:
                      _isRemoving ||
                          _isRefreshingSubscription ||
                          _isVpnActionInProgress
                      ? null
                      : _removeSubscription,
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
              onTap: _vpnActive || _isVpnActionInProgress
                  ? null
                  : () => setState(() => _selectedServerId = server.id),
              leading: CircleAvatar(
                backgroundColor: colors.primaryContainer,
                child: Text(server.countryCode),
              ),
              title: Text(server.name),
              subtitle: Text(
                server.entryCountryCode == null
                    ? 'Прямое подключение'
                    : 'Каскад: ${server.entryCountryCode} → ${server.countryCode}',
              ),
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
    final server = _selectedServer;
    final connected = _vpnState == VpnConnectionState.connected;
    final busy =
        _vpnState == VpnConnectionState.connecting ||
        _vpnState == VpnConnectionState.preparing ||
        _vpnState == VpnConnectionState.disconnecting ||
        _vpnState == VpnConnectionState.reconnecting ||
        _isVpnActionInProgress;
    final statusColor = connected
        ? const Color(0xFF4CCB8A)
        : busy
        ? const Color(0xFFFFC266)
        : colors.onSurfaceVariant;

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
                border: Border.all(color: statusColor, width: 2),
                boxShadow: connected
                    ? [
                        BoxShadow(
                          color: statusColor.withValues(alpha: 0.18),
                          blurRadius: 28,
                          spreadRadius: 4,
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                Icons.power_settings_new_rounded,
                size: 43,
                color: statusColor,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _statusLabel,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Text(
              subscription == null
                  ? 'Сначала добавь подписку'
                  : server == null
                  ? 'В подписке нет доступных серверов'
                  : 'Сервер: ${server.name}.',
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            if (connected && _trafficStats != null) ...[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _trafficValue(
                    Icons.download_rounded,
                    _formatRate(_trafficStats!.downloadBytesPerSecond),
                  ),
                  _trafficValue(
                    Icons.upload_rounded,
                    _formatRate(_trafficStats!.uploadBytesPerSecond),
                  ),
                ],
              ),
            ],
            if (_engineError != null) ...[
              const SizedBox(height: 12),
              Text(
                _engineError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFFF8585), fontSize: 12),
              ),
            ],
            if (!_isEngineReady && _engineError == null) ...[
              const SizedBox(height: 12),
              Text(
                'Подготавливаем VPN-движок…',
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
              ),
            ],
            if (!_isEngineReady && _engineError != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _isPreparingEngine ? null : _prepareVpnEngine,
                child: const Text('Повторить подготовку VPN'),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed:
                    subscription == null ||
                        server == null ||
                        !_isEngineReady ||
                        _isVpnActionInProgress ||
                        _isImporting ||
                        _isRefreshingSubscription ||
                        _isRestoring
                    ? null
                    : _toggleVpn,
                child: Text(
                  _isVpnActionInProgress
                      ? (connected ? 'Отключение…' : 'Подключение…')
                      : _vpnActive
                      ? 'Отключиться'
                      : 'Подключиться',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _trafficValue(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 5),
        Text(value, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  String get _statusLabel => switch (_vpnState) {
    VpnConnectionState.disconnected => 'Не подключено',
    VpnConnectionState.preparing => 'Подготовка VPN',
    VpnConnectionState.connecting => 'Подключение…',
    VpnConnectionState.connected => 'Защищённое соединение',
    VpnConnectionState.reconnecting => 'Переподключение…',
    VpnConnectionState.disconnecting => 'Отключение…',
    VpnConnectionState.failed => 'Ошибка подключения',
  };

  String _formatRate(int bytesPerSecond) {
    if (bytesPerSecond < 1024) return '$bytesPerSecond Б/с';
    if (bytesPerSecond < 1024 * 1024) {
      return '${(bytesPerSecond / 1024).toStringAsFixed(1)} КБ/с';
    }
    return '${(bytesPerSecond / (1024 * 1024)).toStringAsFixed(1)} МБ/с';
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
}
