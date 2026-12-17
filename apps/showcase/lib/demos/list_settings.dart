import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A grouped settings screen: icon chips, a toggle row, values and a
/// destructive action.
class ListSettingsDemo extends StatefulWidget {
  const ListSettingsDemo({super.key});

  @override
  State<ListSettingsDemo> createState() => _ListSettingsDemoState();
}

class _ListSettingsDemoState extends State<ListSettingsDemo> {
  bool gateAlerts = true;
  bool priceDrops = false;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-6',
        children: [
          AeroListSection(
            header: 'Notifications',
            footer: 'Alerts arrive even when the app is closed.',
            children: [
              AeroListTile(
                leading: const _Chip(icon: Icons.door_sliding_rounded, className: 'bg-accent text-on-accent'),
                title: 'Gate changes',
                toggled: gateAlerts,
                onPressed: () => setState(() => gateAlerts = !gateAlerts),
                trailing: AeroSwitch(value: gateAlerts, onChanged: (v) => setState(() => gateAlerts = v)),
              ),
              AeroListTile(
                leading: const _Chip(icon: Icons.trending_down_rounded, className: 'bg-success text-on-accent'),
                title: 'Price drops',
                subtitle: 'For trips you are watching',
                toggled: priceDrops,
                onPressed: () => setState(() => priceDrops = !priceDrops),
                trailing: AeroSwitch(value: priceDrops, onChanged: (v) => setState(() => priceDrops = v)),
              ),
            ],
          ),
          AeroListSection(
            header: 'Preferences',
            children: [
              AeroListTile(
                leading: const _Chip(icon: Icons.translate_rounded, className: 'bg-chart-3 text-on-accent'),
                title: 'Language',
                value: 'English',
                chevron: true,
                onPressed: () {},
              ),
              AeroListTile(
                leading: const _Chip(icon: Icons.attach_money_rounded, className: 'bg-chart-4 text-on-accent'),
                title: 'Currency',
                value: 'EUR',
                chevron: true,
                onPressed: () {},
              ),
            ],
          ),
          AeroListSection(
            children: [
              AeroListTile(title: 'Sign out', destructive: true, onPressed: () {}),
            ],
          ),
        ],
      ),
    );
  }
}

/// A small rounded icon square, like the ones in iOS Settings.
class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.className});
  final IconData icon;
  final String className;

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'size-7 rounded-lg center $className',
      child: Icon(icon, size: 17),
    );
  }
}
