import 'package:material_ui/material_ui.dart';
import '../../models/repair_request.dart';
import '../../services/app_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';
import 'repair_booked_screen.dart';

/// Figure 6 - FixTrack Repair Estimates (customer reviews an estimate).
class RepairEstimateScreen extends StatefulWidget {
  final RepairRequest request;

  const RepairEstimateScreen({super.key, required this.request});

  @override
  State<RepairEstimateScreen> createState() => _RepairEstimateScreenState();
}

class _RepairEstimateScreenState extends State<RepairEstimateScreen> {
  @override
  void initState() {
    super.initState();
    // Get the latest estimate details from the server.
    AppService.instance.loadEstimate(widget.request).catchError((Object e) {});
  }

  Future<void> _accept() async {
    final ok = await runWithLoading(context,
        () => AppService.instance.respondToEstimate(widget.request, accept: true));
    if (!ok || !mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) => RepairBookedScreen(request: widget.request)),
    );
  }

  Future<void> _reject() async {
    final sure = await confirmDialog(
      context,
      title: 'Reject estimate?',
      message: 'The repair will not be booked if you reject this estimate.',
      confirmText: 'Reject',
      danger: true,
    );
    if (!sure || !mounted) return;
    final ok = await runWithLoading(context,
        () => AppService.instance.respondToEstimate(widget.request, accept: false));
    if (!ok || !mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    return Scaffold(
      appBar: AppBar(title: const Text('Repair Estimate')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: AppService.instance,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Estimated Cost',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark)),
                    const SizedBox(height: 4),
                    Text(formatRs(r.estimatedCost),
                        style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
                    const SizedBox(height: 14),
                    LabelValue(
                        label: 'Estimated Repair Time',
                        value: r.estimatedTime ?? '-'),
                    if (r.shopNotes != null) ...[
                      const SizedBox(height: 14),
                      LabelValue(label: 'Shop Notes', value: r.shopNotes!),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LabelValue(label: 'Repair ID', value: r.id),
                    const SizedBox(height: 12),
                    LabelValue(label: 'Device', value: r.deviceModel),
                    const SizedBox(height: 12),
                    LabelValue(label: 'Problem', value: r.problem),
                    const SizedBox(height: 12),
                    LabelValue(label: 'Repair Shop', value: r.shopName),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text('Estimate provided by ${r.shopName}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMuted)),
              ),
              const SizedBox(height: 12),
              PrimaryButton(text: 'Accept Estimate', onPressed: _accept),
              const SizedBox(height: 10),
              PrimaryButton(
                text: 'Reject Estimate',
                outlined: true,
                color: AppColors.error,
                onPressed: _reject,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
