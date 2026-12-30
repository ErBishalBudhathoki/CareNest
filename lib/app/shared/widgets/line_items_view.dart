import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:animation_list/animation_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class LineItemsView extends ConsumerStatefulWidget {
  const LineItemsView({super.key});

  @override
  _LineItemsControllerState createState() {
    return _LineItemsControllerState();
  }
}

class _LineItemsControllerState extends ConsumerState<LineItemsView> {
  List<Map<String, dynamic>> _lineItems = [];

  @override
  void initState() {
    fetchSupportItems();
    super.initState();
  }

  Future<void> fetchSupportItems() async {
    await ref.read(lineItemViewModelProvider.notifier).getSupportItems();
    setState(() {
      _lineItems = ref.watch(lineItemViewModelProvider);
    });
  }

  Widget _buildTile(BuildContext context, String? title, Color? surfaceColor) {
    final colorScheme = Theme.of(context).colorScheme;
    final resolvedSurface = surfaceColor ?? colorScheme.secondary;
    final textColor =
        ThemeData.estimateBrightnessForColor(resolvedSurface) == Brightness.dark
        ? colorScheme.surface
        : colorScheme.onSurface;
    return Container(
      height: 75,
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.zero,
        color: resolvedSurface,
        border: Border.all(color: colorScheme.outline, width: 2.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Center(
          child: Text(title!, style: TextStyle(fontSize: 16, color: textColor)),
        ),
      ),
    );
  }

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>(
    debugLabel: 'line_items_scaffold_key',
  );

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(
          'Support item list with description',
          style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primaryFor(context),
        foregroundColor: colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(color: colorScheme.onSurface, width: 2),
        ),
      ),
      body: Center(
        child: Builder(
          builder: (context) {
            if (_lineItems.isEmpty) {
              return Text(AppLocalizations.of(context)!.noSupportItemRetrieved);
            } else {
              return AnimationList(
                duration: 1000,
                reBounceDepth: 10.0,
                children: _lineItems.map((item) {
                  final itemNumber = item['itemNumber'] ?? '';
                  final itemName = item['itemDescription'] ?? '';
                  return _buildTile(context, "$itemNumber\n$itemName", null);
                }).toList(),
              );
            }
          },
        ),
      ),
    );
  }
}
