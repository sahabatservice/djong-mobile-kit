import 'package:djong_flutter/djong_flutter.dart';
import 'package:flutter/widgets.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';

/// Authenticated workspace dashboard displaying workspace switching,
/// offline mutation queueing, and live SSE activity events.
class DashboardScreen extends StatefulWidget {
  /// Application controller managing Djong services and state signals.
  final AppController controller;

  /// Active design token palette.
  final DjongPalette palette;

  /// Creates a [DashboardScreen].
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.palette,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _workspaceNameController =
      TextEditingController();
  final FocusNode _workspaceNameFocus = FocusNode();

  @override
  void dispose() {
    _workspaceNameController.dispose();
    _workspaceNameFocus.dispose();
    super.dispose();
  }

  Future<void> _handleCreateWorkspace() async {
    final created = await widget.controller.createWorkspace(
      _workspaceNameController.text,
    );
    if (created != null) {
      _workspaceNameController.clear();
    }
  }

  Future<void> _handleEnqueueAction() async {
    final workspace = widget.controller.activeWorkspace;
    await widget.controller.enqueueOfflineAction(
      'tasks.syncCheckpoint',
      <String, dynamic>{
        'workspaceId': workspace?.id ?? 'default',
        'source': 'djong_mobile_kit',
      },
    );
  }

  String _formatConnectionLabel(
    DjongLiveConnectionState state,
    bool isOfflineFallback,
  ) {
    if (isOfflineFallback) {
      return 'OFFLINE FALLBACK';
    }
    switch (state) {
      case DjongLiveConnectionState.connected:
        return 'SSE CONNECTED';
      case DjongLiveConnectionState.connecting:
        return 'SSE CONNECTING';
      case DjongLiveConnectionState.reconnecting:
        return 'SSE RECONNECTING';
      case DjongLiveConnectionState.disconnected:
        return 'SSE DISCONNECTED';
      case DjongLiveConnectionState.closed:
        return 'SSE CLOSED';
    }
  }

  Color _connectionColor(
    DjongLiveConnectionState state,
    bool isOfflineFallback,
    DjongPalette palette,
  ) {
    if (isOfflineFallback) {
      return palette.warning;
    }
    switch (state) {
      case DjongLiveConnectionState.connected:
        return palette.success;
      case DjongLiveConnectionState.connecting:
      case DjongLiveConnectionState.reconnecting:
        return palette.warning;
      case DjongLiveConnectionState.disconnected:
      case DjongLiveConnectionState.closed:
        return palette.textSecondary;
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final h = timestamp.hour.toString().padLeft(2, '0');
    final m = timestamp.minute.toString().padLeft(2, '0');
    final s = timestamp.second.toString().padLeft(2, '0');
    return '$h:$m:$s UTC';
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final session = widget.controller.auth.session.value;
    final userEmail = session?['email']?.toString() ?? 'authenticated-user';

    return ColoredBox(
      color: palette.background,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _buildHeader(palette, userEmail),
                  const SizedBox(height: 12),
                  _buildStatusBanner(palette),
                  const SizedBox(height: 16),
                  _buildWorkspacesCard(palette),
                  const SizedBox(height: 16),
                  _buildOfflineQueueCard(palette),
                  const SizedBox(height: 16),
                  _buildActivityFeedCard(palette),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(DjongPalette palette, String userEmail) {
    return DjongCard(
      palette: palette,
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Djong Mobile Kit',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                userEmail,
                key: const Key('dashboard_user_email'),
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              DjongBuilder<bool>(
                signal: widget.controller.offlineFallbackMode,
                builder: (
                  BuildContext context,
                  bool isOfflineFallback,
                  Widget? _,
                ) {
                  return DjongBuilder<DjongLiveConnectionState>(
                    signal: widget.controller.liveState,
                    builder: (
                      BuildContext context,
                      DjongLiveConnectionState liveState,
                      Widget? _,
                    ) {
                      final color = _connectionColor(
                        liveState,
                        isOfflineFallback,
                        palette,
                      );
                      return DjongBadge(
                        label: _formatConnectionLabel(
                          liveState,
                          isOfflineFallback,
                        ),
                        color: color,
                        backgroundColor: palette.surfaceMuted,
                      );
                    },
                  );
                },
              ),
              DjongButton(
                key: const Key('theme_toggle_button'),
                label: palette.isDark ? 'Light Mode' : 'Dark Mode',
                variant: DjongButtonVariant.secondary,
                palette: palette,
                onPressed: widget.controller.theme.toggle,
              ),
              DjongButton(
                key: const Key('logout_button'),
                label: 'Logout',
                variant: DjongButtonVariant.danger,
                palette: palette,
                onPressed: widget.controller.logout,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(DjongPalette palette) {
    return DjongBuilder<String?>(
      signal: widget.controller.statusMessage,
      builder: (BuildContext context, String? message, Widget? _) {
        if (message == null || message.isEmpty) {
          return const SizedBox.shrink();
        }
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: palette.surfaceMuted,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: palette.border),
          ),
          child: Text(
            message,
            key: const Key('dashboard_status_message'),
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 13,
            ),
          ),
        );
      },
    );
  }

  Widget _buildWorkspacesCard(DjongPalette palette) {
    return DjongCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Workspaces',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          DjongBuilder<List<WorkspaceItem>>(
            signal: widget.controller.workspaces,
            builder: (
              BuildContext context,
              List<WorkspaceItem> items,
              Widget? _,
            ) {
              return DjongBuilder<String?>(
                signal: widget.controller.activeWorkspaceId,
                builder: (
                  BuildContext context,
                  String? activeId,
                  Widget? _,
                ) {
                  if (items.isEmpty) {
                    return Text(
                      'No workspaces available.',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 13,
                      ),
                    );
                  }
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: items.map((WorkspaceItem item) {
                      final isActive = item.id == activeId;
                      return DjongButton(
                        key: Key('workspace_item_${item.id}'),
                        label: isActive ? '${item.name} (Active)' : item.name,
                        variant: isActive
                            ? DjongButtonVariant.primary
                            : DjongButtonVariant.secondary,
                        palette: palette,
                        onPressed: () =>
                            widget.controller.selectWorkspace(item.id),
                      );
                    }).toList(),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: DjongTextField(
                  key: const Key('workspace_name_field'),
                  label: 'Create Workspace',
                  placeholder: 'Field Operations',
                  controller: _workspaceNameController,
                  focusNode: _workspaceNameFocus,
                  palette: palette,
                  onSubmitted: (_) => _handleCreateWorkspace(),
                ),
              ),
              const SizedBox(width: 10),
              DjongButton(
                key: const Key('create_workspace_button'),
                label: 'Create',
                palette: palette,
                onPressed: _handleCreateWorkspace,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineQueueCard(DjongPalette palette) {
    return DjongCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'Offline Mutation Queue',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              DjongBuilder<int>(
                signal: widget.controller.offlineQueue.pendingCount,
                builder: (BuildContext context, int count, Widget? _) {
                  return DjongBadge(
                    label: '$count PENDING',
                    color: count > 0 ? palette.warning : palette.success,
                    backgroundColor: palette.surfaceMuted,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              DjongButton(
                key: const Key('enqueue_action_button'),
                label: 'Enqueue Offline Action',
                variant: DjongButtonVariant.secondary,
                palette: palette,
                onPressed: _handleEnqueueAction,
              ),
              DjongBuilder<bool>(
                signal: widget.controller.offlineQueue.isFlushing,
                builder: (BuildContext context, bool flushing, Widget? _) {
                  return DjongButton(
                    key: const Key('flush_queue_button'),
                    label: flushing ? 'Flushing...' : 'Flush Queue',
                    palette: palette,
                    onPressed: flushing
                        ? null
                        : widget.controller.flushOfflineQueue,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          DjongBuilder<List<DjongQueuedMutation>>(
            signal: widget.controller.queuedMutations,
            builder: (
              BuildContext context,
              List<DjongQueuedMutation> items,
              Widget? _,
            ) {
              if (items.isEmpty) {
                return Text(
                  'Queue is empty. Enqueue an action to test FIFO offline delivery.',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13,
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: items.map((DjongQueuedMutation mutation) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceMuted,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: palette.border),
                      ),
                      child: Text(
                        '${mutation.action} (attempts: ${mutation.attempts})',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActivityFeedCard(DjongPalette palette) {
    return DjongCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Live Activity Feed',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          DjongBuilder<List<ActivityEvent>>(
            signal: widget.controller.activityFeed,
            builder: (
              BuildContext context,
              List<ActivityEvent> events,
              Widget? _,
            ) {
              if (events.isEmpty) {
                return Text(
                  'No activity events recorded yet.',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13,
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: events.take(12).map((ActivityEvent event) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: palette.surfaceMuted,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: palette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              DjongBadge(
                                label: event.type,
                                color: palette.accent,
                                backgroundColor: palette.surface,
                              ),
                              Text(
                                _formatTimestamp(event.timestamp),
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            event.summary,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
