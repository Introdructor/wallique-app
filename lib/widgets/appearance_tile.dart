import 'package:flutter/material.dart';
import 'package:walpixapp/main.dart';
import 'package:walpixapp/widgets/appearance_panel.dart';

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
            builder: (context, _) => AppearancePanel(
              mode: themeController.mode,
              materialYou: themeController.materialYou,
              onMode: (m) => themeController.update(newMode: m),
              onMaterialYou: (v) => themeController.update(you: v),
            ),
          ),
        ],
      ),
    );
  }
}
