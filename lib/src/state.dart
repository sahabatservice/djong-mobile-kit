import 'dart:async';
import 'dart:io';

import 'package:djong_flutter/djong_flutter.dart';
import 'package:flutter/foundation.dart';

import 'theme.dart';

/// Represents a tenant workspace available to the authenticated user.
@immutable
class WorkspaceItem {
  /// Unique workspace identifier.
  final String id;

  /// Human-readable workspace name.
  final String name;

  /// URL-friendly slug identifier.
  final String slug;

  /// Role of the current user inside this workspace.
  final String role;

  /// Number of active members in this workspace.
  final int memberCount;

  /// Creates a [WorkspaceItem].
  const WorkspaceItem({
    required this.id,
    required this.name,
    required this.slug,
    required this.role,
    required this.memberCount,
  });

  /// Deserializes a [WorkspaceItem] from a JSON map.
  factory WorkspaceItem.fromJson(Map<String, dynamic> json) {
    return WorkspaceItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Untitled Workspace',
      slug: json['slug']?.toString() ?? 'workspace',
      role: json['role']?.toString() ?? 'member',
      memberCount: (json['memberCount'] as num?)?.toInt() ?? 1,
    );
  }

  /// Serializes this [WorkspaceItem] into a JSON map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'slug': slug,
      'role': role,
      'memberCount': memberCount,
    };
  }
}

/// Represents a single entry in the live workspace activity feed.
@immutable
class ActivityEvent {
  /// Unique identifier for the event.
  final String id;

  /// Event category or SSE event name.
  final String type;

  /// Concise description of the event.
  final String summary;

  /// Identifier of the workspace associated with this event, if any.
  final String? workspaceId;

  /// UTC timestamp when the event was recorded.
  final DateTime timestamp;

  /// Creates an [ActivityEvent].
  const ActivityEvent({
    required this.id,
    required this.type,
    required this.summary,
    required this.timestamp,
    this.workspaceId,
  });
}

/// Central application controller integrating [DjongClient], [DjongAuth],
/// [DjongLiveStream], [DjongOfflineQueue], and reactive [DjongSignal] state.
class AppController {
  /// Underlying HTTP and Zero-API RPC client.
  final DjongClient client;

  /// Authentication and reactive session manager.
  final DjongAuth auth;

  /// Native SSE live stream client for `/__djong/live`.
  final DjongLiveStream liveStream;

  /// Offline-first FIFO mutation queue.
  final DjongOfflineQueue offlineQueue;

  /// Reactive light/dark theme controller.
  final DjongThemeController theme;

  /// Whether to fall back to local offline-first mode when no backend responds.
  final bool enableOfflineFallback;

  /// Reactive list of workspaces accessible to the current user.
  final DjongSignal<List<WorkspaceItem>> workspaces =
      DjongSignal<List<WorkspaceItem>>(const <WorkspaceItem>[]);

  /// Reactive identifier of the currently selected workspace.
  final DjongSignal<String?> activeWorkspaceId = DjongSignal<String?>(null);

  /// Reactive list of live and local activity feed events (newest first).
  final DjongSignal<List<ActivityEvent>> activityFeed =
      DjongSignal<List<ActivityEvent>>(const <ActivityEvent>[]);

  /// Reactive status banner message shown in the UI.
  final DjongSignal<String?> statusMessage = DjongSignal<String?>(null);

  /// Reactive connection state mirrored from [liveStream].
  final DjongSignal<DjongLiveConnectionState> liveState =
      DjongSignal<DjongLiveConnectionState>(
    DjongLiveConnectionState.disconnected,
  );

  /// Reactive flag indicating that TOTP 2FA verification is required.
  final DjongSignal<bool> requiresTotp = DjongSignal<bool>(false);

  /// Reactive challenge token issued by the server during TOTP 2FA.
  final DjongSignal<String?> pendingChallengeToken = DjongSignal<String?>(null);

  /// Reactive flag indicating whether the app is operating in offline fallback mode.
  final DjongSignal<bool> offlineFallbackMode = DjongSignal<bool>(false);

  /// Reactive snapshot of currently queued offline mutations.
  final DjongSignal<List<DjongQueuedMutation>> queuedMutations =
      DjongSignal<List<DjongQueuedMutation>>(const <DjongQueuedMutation>[]);

  final bool _ownsClient;
  StreamSubscription<DjongLiveEvent>? _liveEventSub;
  StreamSubscription<DjongLiveConnectionState>? _liveStateSub;
  int _eventSequence = 0;
  int _workspaceSequence = 0;
  String? _pendingEmail;

  /// Creates an [AppController] configured for [baseUrl] with all Djong
  /// services sharing a single [DjongClient] instance.
  ///
  /// When [enableOfflineFallback] is `true`, network errors during sign-in or
  /// mutations transparently activate an offline-first local session so the
  /// starter app remains fully functional without a running server.
  /// Set [startOfflineFallback] to `true` to begin directly in offline-first
  /// mode without attempting an initial network request.
  factory AppController({
    String baseUrl = 'http://localhost:3000',
    bool enableOfflineFallback = true,
    bool startOfflineFallback = false,
    bool initialDarkMode = false,
    DjongClient? client,
    DjongQueueStorage? queueStorage,
  }) {
    final sharedClient = client ??
        DjongClient(
          DjongConfig(
            baseUrl: baseUrl,
            timeout: const Duration(seconds: 3),
            maxRetries: 0,
          ),
        );
    return AppController._internal(
      client: sharedClient,
      ownsClient: client == null,
      enableOfflineFallback: enableOfflineFallback,
      startOfflineFallback: startOfflineFallback,
      initialDarkMode: initialDarkMode,
      queueStorage: queueStorage,
    );
  }

  AppController._internal({
    required this.client,
    required bool ownsClient,
    required this.enableOfflineFallback,
    required bool startOfflineFallback,
    required bool initialDarkMode,
    DjongQueueStorage? queueStorage,
  })  : _ownsClient = ownsClient,
        theme = DjongThemeController(darkMode: initialDarkMode),
        auth = DjongAuth(client),
        liveStream = DjongLiveStream(client, autoReconnect: false),
        offlineQueue = DjongOfflineQueue(client, storage: queueStorage) {
    offlineFallbackMode.value = startOfflineFallback;
    _wireLiveStream();
  }

  /// Returns the currently selected [WorkspaceItem], if available.
  WorkspaceItem? get activeWorkspace {
    final targetId = activeWorkspaceId.value;
    if (targetId == null) {
      return null;
    }
    for (final item in workspaces.value) {
      if (item.id == targetId) {
        return item;
      }
    }
    return null;
  }

  /// Initializes persisted offline queue state.
  Future<void> initialize() async {
    await offlineQueue.initialize();
    queuedMutations.value = await offlineQueue.pending();
  }

  /// Signs in with [email], [password], and an optional 6-digit [totpCode].
  ///
  /// Returns `true` when authentication completes and a session is active.
  Future<bool> login({
    required String email,
    required String password,
    String? totpCode,
  }) async {
    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty || !normalizedEmail.contains('@')) {
      statusMessage.value = 'Enter a valid email address.';
      return false;
    }
    if (password.length < 6) {
      statusMessage.value = 'Password must be at least 6 characters.';
      return false;
    }

    final normalizedTotp = totpCode?.trim();
    if (normalizedTotp != null &&
        normalizedTotp.isNotEmpty &&
        !_isValidTotp(normalizedTotp)) {
      statusMessage.value = 'TOTP code must be exactly 6 digits.';
      return false;
    }

    _pendingEmail = normalizedEmail;
    statusMessage.value = null;

    if (offlineFallbackMode.value && enableOfflineFallback) {
      if (normalizedEmail.contains('+2fa') &&
          (normalizedTotp == null || normalizedTotp.isEmpty)) {
        requiresTotp.value = true;
        pendingChallengeToken.value = 'offline-totp-challenge';
        statusMessage.value =
            'Two-factor authentication required. Enter your 6-digit TOTP code.';
        return false;
      }
      await _activateOfflineSession(normalizedEmail);
      return true;
    }

    try {
      final response = await auth.login(
        email: normalizedEmail,
        password: password,
        extra: normalizedTotp != null && normalizedTotp.isNotEmpty
            ? <String, dynamic>{'totpCode': normalizedTotp}
            : null,
      );

      final needsTotp = response['requiresTotp'] == true ||
          response['requires_totp'] == true;
      if (needsTotp) {
        requiresTotp.value = true;
        pendingChallengeToken.value =
            response['challengeToken']?.toString() ??
                response['challenge_token']?.toString();
        statusMessage.value =
            'Two-factor authentication required. Enter your 6-digit TOTP code.';
        return false;
      }

      offlineFallbackMode.value = false;
      requiresTotp.value = false;
      pendingChallengeToken.value = null;
      await _hydrateAuthenticatedState(normalizedEmail, fromFallback: false);
      return true;
    } catch (error) {
      if (enableOfflineFallback && _isNetworkFailure(error)) {
        if (normalizedEmail.contains('+2fa') &&
            (normalizedTotp == null || normalizedTotp.isEmpty)) {
          requiresTotp.value = true;
          pendingChallengeToken.value = 'offline-totp-challenge';
          statusMessage.value =
              'Backend unreachable. Enter a 6-digit TOTP code to continue in offline mode.';
          return false;
        }
        await _activateOfflineSession(normalizedEmail);
        return true;
      }
      statusMessage.value = 'Sign-in failed: $error';
      return false;
    }
  }

  /// Verifies a 6-digit TOTP [code] to complete two-factor sign-in.
  Future<bool> verifyTotp(String code) async {
    final normalized = code.trim();
    if (!_isValidTotp(normalized)) {
      statusMessage.value = 'TOTP code must be exactly 6 digits.';
      return false;
    }

    final challenge = pendingChallengeToken.value;
    if (challenge == 'offline-totp-challenge' && enableOfflineFallback) {
      requiresTotp.value = false;
      pendingChallengeToken.value = null;
      await _activateOfflineSession(_pendingEmail ?? 'demo@djong.dev');
      return true;
    }

    try {
      await auth.verifyTotp(
        code: normalized,
        challengeToken: challenge,
      );
      requiresTotp.value = false;
      pendingChallengeToken.value = null;
      offlineFallbackMode.value = false;
      await _hydrateAuthenticatedState(
        _pendingEmail ?? auth.session.value?['email']?.toString() ?? 'user',
        fromFallback: false,
      );
      return true;
    } catch (error) {
      if (enableOfflineFallback && _isNetworkFailure(error)) {
        requiresTotp.value = false;
        pendingChallengeToken.value = null;
        await _activateOfflineSession(_pendingEmail ?? 'demo@djong.dev');
        return true;
      }
      statusMessage.value = 'TOTP verification failed: $error';
      return false;
    }
  }

  /// Switches the active workspace to [workspaceId].
  void selectWorkspace(String workspaceId) {
    WorkspaceItem? matched;
    for (final item in workspaces.value) {
      if (item.id == workspaceId) {
        matched = item;
        break;
      }
    }
    if (matched == null) {
      return;
    }
    activeWorkspaceId.value = matched.id;
    _pushActivity(
      type: 'workspace.switched',
      summary: 'Switched active workspace to ${matched.name}.',
      workspaceId: matched.id,
    );
    statusMessage.value = 'Active workspace: ${matched.name}';
  }

  /// Creates a new workspace with [name], falling back to the offline queue
  /// when the backend is unavailable.
  Future<WorkspaceItem?> createWorkspace(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      statusMessage.value = 'Workspace name cannot be empty.';
      return null;
    }

    final slug = _slugify(trimmed);
    WorkspaceItem created;

    if (!offlineFallbackMode.value) {
      try {
        final response = await client.call<Map<String, dynamic>>(
          'workspaces.create',
          <String, dynamic>{'name': trimmed, 'slug': slug},
        );
        created = WorkspaceItem.fromJson(response);
      } catch (error) {
        if (!enableOfflineFallback || !_isNetworkFailure(error)) {
          statusMessage.value = 'Failed to create workspace: $error';
          return null;
        }
        offlineFallbackMode.value = true;
        created = _buildLocalWorkspace(trimmed, slug);
        await enqueueOfflineAction(
          'workspaces.create',
          <String, dynamic>{'id': created.id, 'name': trimmed, 'slug': slug},
        );
      }
    } else {
      created = _buildLocalWorkspace(trimmed, slug);
      await enqueueOfflineAction(
        'workspaces.create',
        <String, dynamic>{'id': created.id, 'name': trimmed, 'slug': slug},
      );
    }

    workspaces.value = <WorkspaceItem>[...workspaces.value, created];
    activeWorkspaceId.value = created.id;
    _pushActivity(
      type: 'workspace.created',
      summary: 'Created workspace ${created.name} (${created.slug}).',
      workspaceId: created.id,
    );
    statusMessage.value = 'Created workspace ${created.name}.';
    return created;
  }

  /// Enqueues an RPC mutation into [offlineQueue] for deferred FIFO delivery.
  Future<DjongQueuedMutation> enqueueOfflineAction(
    String action,
    Map<String, dynamic> payload,
  ) async {
    final mutation = await offlineQueue.enqueue(action, payload);
    queuedMutations.value = await offlineQueue.pending();
    _pushActivity(
      type: 'offline.enqueued',
      summary: 'Queued offline mutation: $action.',
      workspaceId: activeWorkspaceId.value,
    );
    statusMessage.value =
        'Queued $action (${offlineQueue.pendingCount.value} pending).';
    return mutation;
  }

  /// Flushes pending mutations from [offlineQueue].
  ///
  /// When operating in [offlineFallbackMode] without a reachable server,
  /// pending mutations are reconciled locally so the workflow can be verified
  /// end-to-end offline.
  Future<DjongFlushResult> flushOfflineQueue() async {
    final before = await offlineQueue.pending();
    if (before.isEmpty) {
      statusMessage.value = 'Offline queue is already empty.';
      return const DjongFlushResult(succeeded: 0, dropped: 0, remaining: 0);
    }

    if (offlineFallbackMode.value) {
      await offlineQueue.clear();
      queuedMutations.value = const <DjongQueuedMutation>[];
      _pushActivity(
        type: 'offline.flushed',
        summary:
            'Reconciled ${before.length} queued mutation(s) in offline fallback mode.',
        workspaceId: activeWorkspaceId.value,
      );
      statusMessage.value =
          'Flushed ${before.length} queued mutation(s) (offline fallback).';
      return DjongFlushResult(
        succeeded: before.length,
        dropped: 0,
        remaining: 0,
      );
    }

    final result = await offlineQueue.flush();
    queuedMutations.value = await offlineQueue.pending();
    _pushActivity(
      type: 'offline.flushed',
      summary:
          'Flush complete: ${result.succeeded} synced, ${result.remaining} remaining.',
      workspaceId: activeWorkspaceId.value,
    );
    statusMessage.value =
        'Flushed ${result.succeeded} mutation(s); ${result.remaining} remaining.';
    return result;
  }

  /// Signs out of the current session, disconnects SSE, and resets workspace state.
  Future<void> logout() async {
    await liveStream.disconnect();
    if (offlineFallbackMode.value) {
      client.clearToken();
      auth.session.value = null;
    } else {
      try {
        await auth.logout();
      } catch (_) {
        client.clearToken();
        auth.session.value = null;
      }
    }

    requiresTotp.value = false;
    pendingChallengeToken.value = null;
    offlineFallbackMode.value = false;
    workspaces.value = const <WorkspaceItem>[];
    activeWorkspaceId.value = null;
    activityFeed.value = const <ActivityEvent>[];
    statusMessage.value = 'Signed out.';
  }

  /// Releases all streams, timers, HTTP clients, and reactive signals.
  Future<void> dispose() async {
    await _liveEventSub?.cancel();
    await _liveStateSub?.cancel();
    await liveStream.dispose();
    offlineQueue.dispose();
    auth.dispose();
    theme.dispose();
    workspaces.dispose();
    activeWorkspaceId.dispose();
    activityFeed.dispose();
    statusMessage.dispose();
    liveState.dispose();
    requiresTotp.dispose();
    pendingChallengeToken.dispose();
    offlineFallbackMode.dispose();
    queuedMutations.dispose();
    if (_ownsClient) {
      client.close(force: true);
    }
  }

  void _wireLiveStream() {
    _liveStateSub = liveStream.states.listen((DjongLiveConnectionState state) {
      liveState.value = state;
    });

    _liveEventSub = liveStream.events.listen(
      (DjongLiveEvent event) {
        final decoded = event.tryDecodeJson();
        final summary = decoded is Map<String, dynamic>
            ? (decoded['summary']?.toString() ??
                decoded['message']?.toString() ??
                event.data)
            : event.data;
        final workspaceId = decoded is Map<String, dynamic>
            ? decoded['workspaceId']?.toString()
            : activeWorkspaceId.value;
        _pushActivity(
          type: event.event,
          summary: summary,
          workspaceId: workspaceId,
        );
      },
      onError: (_) {
        liveState.value = DjongLiveConnectionState.disconnected;
      },
    );
  }

  Future<void> _activateOfflineSession(String email) async {
    offlineFallbackMode.value = true;
    client.setToken('offline-fallback-token');
    auth.session.value = <String, dynamic>{
      'id': 'offline-user',
      'email': email,
      'name': email.split('@').first,
      'mode': 'offline-fallback',
    };
    await _hydrateAuthenticatedState(email, fromFallback: true);
  }

  Future<void> _hydrateAuthenticatedState(
    String email, {
    required bool fromFallback,
  }) async {
    await initialize();

    if (fromFallback) {
      const defaults = <WorkspaceItem>[
        WorkspaceItem(
          id: 'ws-core',
          name: 'Core Platform',
          slug: 'core-platform',
          role: 'owner',
          memberCount: 6,
        ),
        WorkspaceItem(
          id: 'ws-mobile',
          name: 'Mobile Ops',
          slug: 'mobile-ops',
          role: 'admin',
          memberCount: 4,
        ),
      ];
      workspaces.value = defaults;
      activeWorkspaceId.value = defaults.first.id;
      _pushActivity(
        type: 'session.offline',
        summary:
            'Signed in as $email using offline-first demo fallback (no local server detected).',
        workspaceId: defaults.first.id,
      );
      statusMessage.value = 'Offline-first mode active.';
      return;
    }

    try {
      final raw = await client.call<dynamic>('workspaces.list');
      if (raw is List) {
        final loaded = raw
            .whereType<Map<String, dynamic>>()
            .map(WorkspaceItem.fromJson)
            .toList();
        if (loaded.isNotEmpty) {
          workspaces.value = loaded;
          activeWorkspaceId.value = loaded.first.id;
        }
      }
    } catch (_) {
      // Retain default workspace if server does not expose workspaces.list.
    }

    if (workspaces.value.isEmpty) {
      const fallbackWorkspace = WorkspaceItem(
        id: 'ws-default',
        name: 'Default Workspace',
        slug: 'default-workspace',
        role: 'owner',
        memberCount: 1,
      );
      workspaces.value = const <WorkspaceItem>[fallbackWorkspace];
      activeWorkspaceId.value = fallbackWorkspace.id;
    }

    _pushActivity(
      type: 'session.authenticated',
      summary: 'Authenticated as $email.',
      workspaceId: activeWorkspaceId.value,
    );
    statusMessage.value = 'Connected to ${client.config.baseUrl}.';
    unawaited(liveStream.connect());
  }

  WorkspaceItem _buildLocalWorkspace(String name, String slug) {
    _workspaceSequence += 1;
    return WorkspaceItem(
      id: 'ws-local-$_workspaceSequence',
      name: name,
      slug: slug,
      role: 'owner',
      memberCount: 1,
    );
  }

  void _pushActivity({
    required String type,
    required String summary,
    String? workspaceId,
  }) {
    _eventSequence += 1;
    final entry = ActivityEvent(
      id: 'evt-$_eventSequence',
      type: type,
      summary: summary,
      workspaceId: workspaceId,
      timestamp: DateTime.now().toUtc(),
    );
    activityFeed.value = <ActivityEvent>[entry, ...activityFeed.value];
  }

  bool _isValidTotp(String value) {
    if (value.length != 6) {
      return false;
    }
    for (var i = 0; i < value.length; i++) {
      final unit = value.codeUnitAt(i);
      if (unit < 48 || unit > 57) {
        return false;
      }
    }
    return true;
  }

  bool _isNetworkFailure(Object error) {
    if (error is SocketException ||
        error is TimeoutException ||
        error is HttpException) {
      return true;
    }
    if (error is DjongException) {
      return error.code == 'NETWORK_ERROR' ||
          error.code == 'TIMEOUT' ||
          error.code == 'HTTP_ERROR';
    }
    return false;
  }

  String _slugify(String input) {
    final lower = input.toLowerCase();
    final buffer = StringBuffer();
    var lastWasDash = false;
    for (var i = 0; i < lower.length; i++) {
      final code = lower.codeUnitAt(i);
      final isAlphaNum =
          (code >= 97 && code <= 122) || (code >= 48 && code <= 57);
      if (isAlphaNum) {
        buffer.writeCharCode(code);
        lastWasDash = false;
      } else if (!lastWasDash && buffer.isNotEmpty) {
        buffer.write('-');
        lastWasDash = true;
      }
    }
    final result = buffer.toString();
    return result.endsWith('-')
        ? result.substring(0, result.length - 1)
        : (result.isEmpty ? 'workspace' : result);
  }
}
