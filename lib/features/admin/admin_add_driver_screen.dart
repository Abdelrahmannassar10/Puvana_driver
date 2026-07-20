import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/localization/strings.dart';
import '../../core/widgets/puvana_button.dart';
import 'admin_provider.dart';

class AdminAddDriverScreen extends ConsumerStatefulWidget {
  const AdminAddDriverScreen({super.key});

  @override
  ConsumerState<AdminAddDriverScreen> createState() =>
      _AdminAddDriverScreenState();
}

class _AdminAddDriverScreenState extends ConsumerState<AdminAddDriverScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _workerCodeCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _workerCodeCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final success = await ref
        .read(adminDriversProvider.notifier)
        .createDriver(
          workerCode: _workerCodeCtrl.text.trim(),
          password: _passwordCtrl.text,
          name: _nameCtrl.text.trim(),
        );
    if (mounted) {
      setState(() => _loading = false);
      if (success) context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.get('addDriver', context), style: AppTextStyles.headlineSmall),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.get('driverDetails', context), style: AppTextStyles.titleLarge),
              const SizedBox(height: 8),
              Text(
                AppStrings.get('driverInfo', context),
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: AppStrings.get('fullName', context),
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? AppStrings.get('required', context) : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _workerCodeCtrl,
                decoration: InputDecoration(
                  labelText: AppStrings.get('workerCode', context),
                  prefixIcon: const Icon(Icons.badge_outlined),
                  helperText: AppStrings.get('uniqueCode', context),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? AppStrings.get('required', context) : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: AppStrings.get('password', context),
                  prefixIcon: const Icon(Icons.lock_outline),
                  helperText: AppStrings.get('minChars', context),
                ),
                validator: (v) =>
                    v == null || v.length < 6 ? AppStrings.get('minChars', context) : null,
              ),
              const SizedBox(height: 32),
              PuvanaButton(
                label: AppStrings.get('createDriver', context),
                loading: _loading,
                onPressed: _create,
              ),
            ],
          ),
        ),
      ),
    );
  }
}