import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/api_service.dart';
import '../services/services.dart';

/// Server address (needed because the backend runs on your laptop) and default report language.
Future<void> showSettingsDialog(BuildContext context) async {
  final controller = TextEditingController(text: Services.baseUrl);
  var lang = Services.lang;
  String? status;
  var ok = false;
  var testing = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        Future<void> test() async {
          setState(() {
            testing = true;
            status = null;
          });
          try {
            final h = await ApiService(controller.text.trim().startsWith('http') ? controller.text.trim() : 'http://${controller.text.trim()}').health();
            final llm = h['ollama_reachable'] == true ? 'AI summary on' : 'AI summary off';
            ok = true;
            status = 'Connected. $llm. ${h['cpg_chunks'] ?? 0} guideline passages indexed.';
          } on ApiException catch (e) {
            ok = false;
            status = e.message;
          }
          setState(() => testing = false);
        }

        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: const Text('Settings', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Server address', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.outline)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.outline)),
                    hintText: 'http://10.0.2.2:8000',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Android emulator: http://10.0.2.2:8000\nReal phone: http://<your laptop IP>:8000 (same Wi-Fi)',
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  OutlinedButton(style: OutlinedButton.styleFrom(shape: const StadiumBorder(), side: const BorderSide(color: AppColors.primary, width: 1.2)), onPressed: testing ? null : test, child: Text(testing ? 'Testing…' : 'Test connection')),
                ]),
                if (status != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(status!, style: TextStyle(fontSize: 13, color: ok ? AppColors.greenText : AppColors.redText)),
                  ),
                const SizedBox(height: 16),
                const Text('Report language', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, children: [
                  ChoiceChip(
                    label: Text('English', style: TextStyle(fontWeight: lang == 'en' ? FontWeight.w700 : FontWeight.w500, color: lang == 'en' ? AppColors.primary : AppColors.muted)),
                    selected: lang == 'en',
                    showCheckmark: false,
                    selectedColor: AppColors.primarySoft,
                    backgroundColor: Colors.white,
                    shape: StadiumBorder(side: BorderSide(color: lang == 'en' ? AppColors.primary : AppColors.outline)),
                    onSelected: (_) => setState(() => lang = 'en'),
                  ),
                  ChoiceChip(
                    label: Text('Bahasa Malaysia', style: TextStyle(fontWeight: lang == 'ms' ? FontWeight.w700 : FontWeight.w500, color: lang == 'ms' ? AppColors.primary : AppColors.muted)),
                    selected: lang == 'ms',
                    showCheckmark: false,
                    selectedColor: AppColors.primarySoft,
                    backgroundColor: Colors.white,
                    shape: StadiumBorder(side: BorderSide(color: lang == 'ms' ? AppColors.primary : AppColors.outline)),
                    onSelected: (_) => setState(() => lang = 'ms'),
                  ),
                ]),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(
              onPressed: () async {
                await Services.setBaseUrl(controller.text);
                await Services.setLang(lang);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    ),
  );
  controller.dispose();
}
