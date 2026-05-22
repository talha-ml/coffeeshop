import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/app_colors.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _hapticFeedback = true;
  String _language = "English (US)";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          _buildSectionHeader("Account Preferences"),
          _buildSettingTile(
            "Push Notifications",
            "Get updates on your brewing status",
            Switch(
              value: _notificationsEnabled,
              activeThumbColor: AppColors.primaryColor,
              onChanged: (val) => setState(() => _notificationsEnabled = val),
            ),
          ),
          _buildSettingTile(
            "Haptic Feedback",
            "Physical response on interactions",
            Switch(
              value: _hapticFeedback,
              activeThumbColor: AppColors.primaryColor,
              onChanged: (val) {
                if (val) HapticFeedback.mediumImpact();
                setState(() => _hapticFeedback = val);
              },
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader("Regional"),
          _buildSettingTile(
            "App Language",
            _language,
            const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.greyColor),
            onTap: () => _showLanguagePicker(),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader("Security & Privacy"),
          _buildActionTile("Privacy Policy", Icons.privacy_tip_outlined),
          _buildActionTile("Terms of Service", Icons.description_outlined),
          const SizedBox(height: 40),
          _buildSectionHeader("Support"),
          _buildActionTile("Contact Concierge", Icons.headset_mic_outlined),
          _buildActionTile("Rate our App", Icons.star_outline_rounded),
          const SizedBox(height: 40),
          Center(
            child: Text(
              "App Version 2.1.0 (Premium Gold)",
              style: TextStyle(color: AppColors.greyColor.withValues(alpha: 0.5), fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppColors.primaryColor,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildSettingTile(String title, String subtitle, Widget trailing, {VoidCallback? onTap}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.03)),
      ),
      child: ListTile(
        onTap: onTap,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(color: AppColors.greyColor, fontSize: 12)),
        trailing: trailing,
      ),
    );
  }

  Widget _buildActionTile(String title, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primaryColor, size: 20),
        title: Text(title, style: const TextStyle(fontSize: 14)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.greyColor),
        onTap: () {},
      ),
    );
  }

  void _showLanguagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: ["English (US)", "English (UK)", "French (Pro)"].map((l) => ListTile(
          title: Text(l, style: TextStyle(color: _language == l ? AppColors.primaryColor : Colors.white)),
          onTap: () {
            setState(() => _language = l);
            Navigator.pop(context);
          },
        )).toList(),
      ),
    );
  }
}
