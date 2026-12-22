import 'package:flutter/material.dart';
import 'package:walpixapp/main.dart';

/// Theme choices that open and close inside the side menu.
class AppearanceTile extends StatelessWidget {
  const AppearanceTile({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        leading: const Icon(Icons.palette_outlined, color: Colors.grey),
        title: const Text('Appearance',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        childrenPadding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        children: [
          ListenableBuilder(
            listenable: themeController,
            builder: (context, _) => Column(children: [
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                      visualDensity: VisualDensity.compact),
                  segments: const [
                    ButtonSegment(value: ThemeMode.light, label: Text('Day')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Night')),
                    ButtonSegment(value: ThemeMode.system, label: Text('Auto')),
                  ],
                  selected: {themeController.mode},
                  onSelectionChanged: (s) =>
                      themeController.update(newMode: s.first),
                ),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.only(left: 4),
                title: const Text('Material You',
                    style: TextStyle(fontSize: 14)),
                value: themeController.materialYou,
                onChanged: (v) => themeController.update(you: v),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
