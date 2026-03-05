import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/sync/sync_bloc.dart';
import '../bloc/sync/sync_state.dart';

class ObservabilityPanel extends StatelessWidget {
  const ObservabilityPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncBloc, SyncState>(
      builder: (context, state) {
        return Container(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF334155)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Metric(
                    icon: Icons.queue_rounded,
                    label: 'Pending',
                    value: '${state.pendingCount}',
                    color: state.pendingCount > 0
                        ? Colors.amber
                        : Colors.grey.shade600,
                  ),
                  _divider(),
                  _Metric(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'Success',
                    value: '${state.successCount}',
                    color: Colors.greenAccent,
                  ),
                  _divider(),
                  _Metric(
                    icon: Icons.error_outline_rounded,
                    label: 'Fails/Retries',
                    value: '${state.failedCount}',
                    color: state.failedCount > 0
                        ? Colors.redAccent
                        : Colors.grey.shade600,
                  ),
                  _divider(),
                  _Metric(
                    icon: state.isSyncing
                        ? Icons.sync_rounded
                        : Icons.sync_disabled_rounded,
                    label: 'Syncing',
                    value: state.isSyncing ? 'YES' : 'NO',
                    color: state.isSyncing
                        ? Colors.cyanAccent
                        : Colors.grey.shade600,
                  ),
                ],
              ),
              if (state.lastSyncMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  state.lastSyncMessage!,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _divider() =>
      Container(height: 40, width: 1, color: const Color(0xFF30363D));
}

class _Metric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _Metric({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 10),
        ),
      ],
    );
  }
}
