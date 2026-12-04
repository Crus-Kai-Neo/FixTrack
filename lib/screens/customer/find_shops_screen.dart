import 'package:material_ui/material_ui.dart';
import '../../services/app_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/primary_button.dart';
import 'report_repair_screen.dart';

/// Figure 4 - FixTrack Find Repair Shops.
class FindShopsScreen extends StatefulWidget {
  const FindShopsScreen({super.key});

  @override
  State<FindShopsScreen> createState() => _FindShopsScreenState();
}

class _FindShopsScreenState extends State<FindShopsScreen> {
  final _filters = const ['All', 'Phones', 'Laptops', 'Tablets'];
  String _query = '';
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    if (AppService.instance.shops.isEmpty) AppService.instance.refreshAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find a Repair Shop')),
      body: ListenableBuilder(
        listenable: AppService.instance,
        builder: (context, _) {
          final q = _query.trim().toLowerCase();
          final shops = AppService.instance.shops.where((shop) {
            final matchesText = q.isEmpty ||
                shop.name.toLowerCase().contains(q) ||
                shop.address.toLowerCase().contains(q);
            final matchesFilter =
                _filter == 0 || shop.supports(_filters[_filter]);
            return matchesText && matchesFilter;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Search repair shops...',
                    prefixIcon:
                        Icon(Icons.search_rounded, color: AppColors.textMuted),
                  ),
                ),
              ),
              ChipRow(
                labels: _filters,
                selected: _filter,
                onSelected: (i) => setState(() => _filter = i),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: AppService.instance.refreshAll,
                  child: shops.isEmpty
                      ? const ListPlaceholder(
                          icon: Icons.search_off_rounded,
                          message: 'No repair shops found.')
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                          itemCount: shops.length,
                          itemBuilder: (context, i) {
                            final shop = shops[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: AppCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(shop.name,
                                        style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primaryDark)),
                                    if (shop.address.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(
                                              Icons.location_on_outlined,
                                              size: 16,
                                              color: AppColors.textMuted),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(shop.address,
                                                style: const TextStyle(
                                                    color:
                                                        AppColors.textMuted)),
                                          ),
                                        ],
                                      ),
                                    ],
                                    if (shop.devicesText.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(shop.devicesText,
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textMuted)),
                                    ],
                                    if (shop.openingHours.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.schedule_rounded,
                                              size: 16,
                                              color: AppColors.textMuted),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(shop.openingHours,
                                                style: const TextStyle(
                                                    fontSize: 13,
                                                    color:
                                                        AppColors.textMuted)),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 14),
                                    PrimaryButton(
                                      text: 'Request Repair',
                                      outlined: true,
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              ReportRepairScreen(shop: shop),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
