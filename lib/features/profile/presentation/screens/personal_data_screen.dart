import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/widgets.dart';
import '../profile_labels.dart';
import '../profile_providers.dart';

/// Layar "Data Diri" (desain Profil / Data Diri): 4 tab — Biodata,
/// Pendidikan, Keluarga, Rekening. Hanya baca; perubahan lewat Superadmin.
class PersonalDataScreen extends ConsumerStatefulWidget {
  const PersonalDataScreen({super.key});

  @override
  ConsumerState<PersonalDataScreen> createState() => _PersonalDataScreenState();
}

class _PersonalDataScreenState extends ConsumerState<PersonalDataScreen> {
  static const _tabs = ['Biodata', 'Pendidikan', 'Keluarga', 'Rekening'];
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(personalDataProvider);

    return SubPage(
      title: 'Data Diri',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tabBar(),
          AsyncView(
            value: value,
            onRetry: () => ref.invalidate(personalDataProvider),
            builder: (data) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...switch (_tab) {
                  0 => [_section('IDENTITAS', data.identityFields), _section('KONTAK & ALAMAT', data.contactFields)],
                  1 => _many('PENDIDIKAN', data.educationFields),
                  2 => _many('ANGGOTA KELUARGA', data.familyFields),
                  _ => _many('REKENING', data.bankAccountFields),
                },
                const SizedBox(height: 16),
                const InfoBanner(
                  'Data dikelola oleh Superadmin. Hubungi Superadmin bila ada data yang tidak sesuai.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Tab berbentuk segmen abu-abu, tab aktif putih.
  Widget _tabBar() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.surfaceSunken, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          for (final (i, label) in _tabs.indexed)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _tab = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: i == _tab ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppText.custom(12, i == _tab ? FontWeight.w700 : FontWeight.w500,
                        i == _tab ? AppColors.text : AppColors.textSubtle),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Beberapa kartu (mis. tiap riwayat pendidikan satu kartu).
  List<Widget> _many(String title, List<List<Field>> groups) {
    if (groups.isEmpty) return [const EmptyView('Belum ada data.')];
    return [for (final (i, g) in groups.indexed) _section(i == 0 ? title : null, g)];
  }

  Widget _section(String? title, List<Field> fields) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
            child: Text(title, style: AppText.custom(11, FontWeight.w700, AppColors.textSubtle)),
          )
        else
          const SizedBox(height: 10),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              for (final (i, f) in fields.indexed) ...[
                if (i > 0) const Divider(height: 1),
                _fieldRow(f),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _fieldRow(Field f) {
    final empty = f.value == null || f.value!.isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(f.label, style: AppText.caption),
            const SizedBox(height: 2),
            Text(
              empty ? 'Belum diisi' : f.value!,
              style: AppText.custom(15, FontWeight.w500, empty ? AppColors.orange : AppColors.text),
            ),
          ],
        ),
      ),
    );
  }
}
