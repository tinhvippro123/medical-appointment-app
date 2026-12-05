import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/patient_profile.dart';

class OrderFilterValues {
  const OrderFilterValues({
    this.patientProfileId,
    this.patientProfileName,
    this.fromDate,
    this.toDate,
    this.sort = 'newest',
  });

  final int? patientProfileId;
  final String? patientProfileName;
  final DateTime? fromDate;
  final DateTime? toDate;
  final String sort;

  int get activeCount =>
      (patientProfileId != null ? 1 : 0) +
      (fromDate != null || toDate != null ? 1 : 0) +
      (sort == 'oldest' ? 1 : 0);

  bool get hasAny => activeCount > 0;
}

class OrderFilterDialog extends StatefulWidget {
  const OrderFilterDialog({
    super.key,
    required this.initialValues,
    this.initialProfiles,
    this.loadProfiles,
  });

  final OrderFilterValues initialValues;
  final List<PatientProfile>? initialProfiles;
  final Future<List<PatientProfile>> Function()? loadProfiles;

  static String formatDisplayDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    final y = date.year.toString().padLeft(4, '0');
    return '$d/$m/$y';
  }

  @override
  State<OrderFilterDialog> createState() => _OrderFilterDialogState();
}

class _OrderFilterDialogState extends State<OrderFilterDialog> {
  static const int _allProfilesSentinel = -1;

  late int? _profileId = widget.initialValues.patientProfileId;
  late String? _profileName = widget.initialValues.patientProfileName;
  late DateTime? _fromDate = widget.initialValues.fromDate;
  late DateTime? _toDate = widget.initialValues.toDate;
  late String _sort = widget.initialValues.sort;

  List<PatientProfile> _profiles = const [];
  bool _loadingProfiles = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialProfiles != null) {
      _profiles = widget.initialProfiles!;
    } else if (widget.loadProfiles != null) {
      _fetchProfiles();
    }
  }

  Future<void> _fetchProfiles() async {
    setState(() => _loadingProfiles = true);
    try {
      final list = await widget.loadProfiles!();
      if (!mounted) return;
      setState(() {
        _profiles = list;
        _loadingProfiles = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingProfiles = false);
    }
  }

  Future<void> _pickProfile() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Chọn hồ sơ người bệnh',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: const Icon(
                  Icons.groups_outlined,
                  color: Color(0xff0b57d0),
                ),
                title: const Text('Tất cả hồ sơ'),
                trailing: _profileId == null
                    ? const Icon(Icons.check_rounded, color: Color(0xff0b57d0))
                    : null,
                onTap: () => Navigator.pop(context, _allProfilesSentinel),
              ),
              if (_loadingProfiles)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final profile in _profiles)
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          leading: const Icon(
                            Icons.account_circle_outlined,
                            color: Color(0xff0b57d0),
                          ),
                          title: Text(profile.fullName),
                          subtitle: profile.relationship.isNotEmpty
                              ? Text(
                                  profile.relationship,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.muted,
                                  ),
                                )
                              : null,
                          trailing: _profileId == profile.id
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Color(0xff0b57d0),
                                )
                              : null,
                          onTap: () => Navigator.pop(context, profile.id),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (selected == null || !mounted) return;
    setState(() {
      if (selected == _allProfilesSentinel) {
        _profileId = null;
        _profileName = null;
      } else {
        _profileId = selected;
        for (final p in _profiles) {
          if (p.id == selected) {
            _profileName = p.fullName;
            break;
          }
        }
      }
    });
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final initial = isFrom
        ? (_fromDate ?? _toDate ?? now)
        : (_toDate ?? _fromDate ?? now);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: isFrom ? 'Chọn ngày bắt đầu' : 'Chọn ngày kết thúc',
    );
    if (picked == null || !mounted) return;

    final normalized = DateTime(picked.year, picked.month, picked.day);
    setState(() {
      if (isFrom) {
        _fromDate = normalized;
        if (_toDate != null && _toDate!.isBefore(normalized)) {
          _toDate = normalized;
        }
      } else {
        _toDate = normalized;
        if (_fromDate != null && _fromDate!.isAfter(normalized)) {
          _fromDate = normalized;
        }
      }
    });
  }

  Future<void> _pickSort() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Sắp xếp theo thời gian',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                title: const Text('Mới nhất'),
                trailing: _sort == 'newest'
                    ? const Icon(Icons.check_rounded, color: Color(0xff0b57d0))
                    : null,
                onTap: () => Navigator.pop(context, 'newest'),
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                title: const Text('Cũ nhất'),
                trailing: _sort == 'oldest'
                    ? const Icon(Icons.check_rounded, color: Color(0xff0b57d0))
                    : null,
                onTap: () => Navigator.pop(context, 'oldest'),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() => _sort = selected);
  }

  void _reset() {
    setState(() {
      _profileId = null;
      _profileName = null;
      _fromDate = null;
      _toDate = null;
      _sort = 'newest';
    });
  }

  bool get _hasAnySelected =>
      _profileId != null ||
      _fromDate != null ||
      _toDate != null ||
      _sort == 'oldest';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        'Bộ lọc tìm kiếm',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                    ),
                    Positioned(
                      right: -8,
                      child: IconButton(
                        tooltip: 'Đóng',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Color(0xff475569),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: Color(0xffeef2f6)),
                const SizedBox(height: 16),
                const Text(
                  'Hồ sơ người bệnh',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Material(
                  color: const Color(0xfff8fafc),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    key: const ValueKey('order-filter-profile-btn'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickProfile,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xffeef2f6)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: const Color(0xffeef5ff),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.account_circle_outlined,
                              size: 20,
                              color: Color(0xff0b57d0),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _profileName ?? 'Tất cả hồ sơ',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: Color(0xff94a3b8),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Khoảng thời gian',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xfff8fafc),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xffeef2f6)),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            key: const ValueKey('order-filter-from-date'),
                            borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(14),
                            ),
                            onTap: () => _pickDate(isFrom: true),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Từ ngày',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _fromDate != null
                                              ? OrderFilterDialog
                                                    .formatDisplayDate(
                                                      _fromDate!,
                                                    )
                                              : 'Chưa chọn',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: _fromDate != null
                                                ? AppColors.text
                                                : const Color(0xff94a3b8),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 18,
                                    color: Color(0xff0b57d0),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const VerticalDivider(
                          width: 1,
                          indent: 10,
                          endIndent: 10,
                          color: Color(0xffe2e8f0),
                        ),
                        Expanded(
                          child: InkWell(
                            key: const ValueKey('order-filter-to-date'),
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(14),
                            ),
                            onTap: () => _pickDate(isFrom: false),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Đến ngày',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _toDate != null
                                              ? OrderFilterDialog
                                                    .formatDisplayDate(_toDate!)
                                              : 'Chưa chọn',
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: _toDate != null
                                                ? AppColors.text
                                                : const Color(0xff94a3b8),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 18,
                                    color: Color(0xff0b57d0),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Sắp xếp',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Material(
                  color: const Color(0xfff8fafc),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    key: const ValueKey('order-filter-sort-btn'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickSort,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xffeef2f6)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: const Color(0xfff1f5f9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.access_time_rounded,
                              size: 20,
                              color: Color(0xff475569),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _sort == 'oldest' ? 'Cũ nhất' : 'Mới nhất',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.unfold_more_rounded,
                            color: Color(0xff94a3b8),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    key: const ValueKey('order-filter-apply-btn'),
                    onPressed: () => Navigator.pop(
                      context,
                      OrderFilterValues(
                        patientProfileId: _profileId,
                        patientProfileName: _profileName,
                        fromDate: _fromDate,
                        toDate: _toDate,
                        sort: _sort,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xff0b57d0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'ÁP DỤNG',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
                if (_hasAnySelected) ...[
                  const SizedBox(height: 6),
                  TextButton(
                    key: const ValueKey('order-filter-reset-btn'),
                    onPressed: _reset,
                    child: const Text('Đặt lại bộ lọc'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
