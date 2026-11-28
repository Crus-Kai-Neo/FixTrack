import 'package:material_ui/material_ui.dart';
import '../../models/repair_request.dart';
import '../../services/app_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';

/// Figure 13 - FixTrack Update Customer Status.
/// Uses the 5 official repair statuses (they only move forward).
class UpdateStatusScreen extends StatefulWidget {
  final RepairRequest request;

  const UpdateStatusScreen({super.key, required this.request});

  @override
  State<UpdateStatusScreen> createState() => _UpdateStatusScreenState();
}

class _UpdateStatusScreenState extends State<UpdateStatusScreen> {
  RepairStatus? _selected;

  Future<void> _save() async {
    final status = _selected;
    if (status == null) return;
    final ok = await runWithLoading(
        context, () => AppService.instance.updateStatus(widget.request, status));
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('Status updated to ${status.label}. Customer notified.')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    return Scaffold(
      appBar: AppBar(title: const Text('Update Status')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: AppService.instance,
          builder: (context, _) {
            final currentIndex = r.status?.index ?? -1;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text('Repair #${r.id}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.textMuted)),
                          ),
                          const Spacer(),
                          RequestChip(request: r),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(r.deviceModel,
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark)),
                      const SizedBox(height: 2),
                      Text('${r.customerName} · ${r.problem}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text('Repair Progress',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark)),
                const SizedBox(height: 4),
                const Text('Select the next repair status.',
                    style: TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 12),
                for (final status in RepairStatus.values)
                  Builder(builder: (context) {
                    final locked = status.index <= currentIndex;
                    final isCurrent = status.index == currentIndex;
                    final selected = _selected == status;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Opacity(
                        opacity: locked ? 0.5 : 1,
                        child: GestureDetector(
                          onTap: locked
                              ? null
                              : () => setState(() => _selected = status),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.primarySoft
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.border,
                                width: selected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: (selected || locked)
                                        ? AppColors.primary
                                        : Colors.white,
                                    border: Border.all(
                                        color: (selected || locked)
                                            ? AppColors.primary
                                            : AppColors.border,
                                        width: 2),
                                  ),
                                  child: (selected || locked)
                                      ? const Icon(Icons.check,
                                          size: 14, color: Colors.white)
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          isCurrent
                                              ? '${status.label} (current)'
                                              : status.label,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textDark)),
                                      Text(status.description,
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textMuted)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                        child: LabelValue(
                            label: 'Estimated cost',
                            value: formatRs(r.estimatedCost))),
                    Expanded(
                        child: LabelValue(
                            label: 'Estimated time',
                            value: r.estimatedTime ?? '-')),
                  ],
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  text: 'Update Status',
                  onPressed: _selected == null ? null : _save,
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text('Last updated: ${timeAgo(r.updatedAt)}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
