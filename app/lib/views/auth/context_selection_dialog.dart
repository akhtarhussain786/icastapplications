import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';

class ContextSelectionDialog extends ConsumerStatefulWidget {
  const ContextSelectionDialog({super.key});

  @override
  ConsumerState<ContextSelectionDialog> createState() =>
      _ContextSelectionDialogState();
}

class _ContextSelectionDialogState extends ConsumerState<ContextSelectionDialog> {
  CompanyModel? _selectedCompany;
  UnitModel? _selectedUnit;
  FinancialYearModel? _selectedFY;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    _selectedCompany = auth.selectedCompany ??
        (auth.companies.isNotEmpty ? auth.companies.first : null);
    _selectedUnit =
        auth.selectedUnit ?? (auth.units.isNotEmpty ? auth.units.first : null);
    _selectedFY =
        auth.selectedFY ?? (auth.financialYears.isNotEmpty ? auth.financialYears.first : null);
  }

  void _onConfirm() {
    if (_selectedCompany != null && _selectedUnit != null && _selectedFY != null) {
      ref.read(authProvider.notifier).updateContext(
            company: _selectedCompany!,
            unit: _selectedUnit!,
            fy: _selectedFY!,
          );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      child: Container(
        width: 480,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: const [
                Icon(Icons.business, color: AppColors.primary, size: 22),
                SizedBox(width: 10),
                Text(
                  'Select Operating Context',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Choose your operational company, plant unit, and active financial year.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const Divider(height: 24),

            // Company Dropdown
            const Text(
              'Company',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<CompanyModel>(
              value: _selectedCompany,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.apartment, size: 18)),
              items: auth.companies.map((c) {
                return DropdownMenuItem(
                  value: c,
                  child: Text('${c.name} (${c.code})', style: const TextStyle(fontSize: 12)),
                );
              }).toList(),
              onChanged: (val) {
                setState(() => _selectedCompany = val);
              },
            ),
            const SizedBox(height: 16),

            // Plant Unit Dropdown
            const Text(
              'Plant / Unit',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<UnitModel>(
              value: _selectedUnit,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.factory_outlined, size: 18)),
              items: auth.units.map((u) {
                return DropdownMenuItem(
                  value: u,
                  child: Text('${u.name} (${u.code})', style: const TextStyle(fontSize: 12)),
                );
              }).toList(),
              onChanged: (val) {
                setState(() => _selectedUnit = val);
              },
            ),
            const SizedBox(height: 16),

            // Financial Year Dropdown
            const Text(
              'Financial Year',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<FinancialYearModel>(
              value: _selectedFY,
              isExpanded: true,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.calendar_today, size: 18)),
              items: auth.financialYears.map((f) {
                return DropdownMenuItem(
                  value: f,
                  child: Text('${f.name} [${f.code}]', style: const TextStyle(fontSize: 12)),
                );
              }).toList(),
              onChanged: (val) {
                setState(() => _selectedFY = val);
              },
            ),
            const SizedBox(height: 24),

            // Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (auth.selectedCompany != null)
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _onConfirm,
                  child: const Text('Confirm & Proceed'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
