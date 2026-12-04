import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../helpers/search_text.dart';
import '../../models/department.dart';
import '../../models/order.dart';
import '../../models/patient_profile.dart';
import '../../repositories/department_repository.dart';
import '../booking/booking_date_page.dart';

class DepartmentListPage extends StatefulWidget {
  const DepartmentListPage({super.key, this.repository, this.patient});

  final DepartmentRepository? repository;
  final PatientProfile? patient;

  @override
  State<DepartmentListPage> createState() => _DepartmentListPageState();
}

class _DepartmentListPageState extends State<DepartmentListPage> {
  late final _repository = widget.repository ?? DepartmentRepository();
  late Future<List<Department>> _departments = _repository.list();
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openDepartment(Department department) {
    FocusScope.of(context).unfocus();
    final navigator = Navigator.of(context);
    final patient = widget.patient;
    if (patient == null) {
      navigator.pushNamed('/doctors', arguments: department);
      return;
    }
    navigator.push(
      MaterialPageRoute(
        builder: (_) =>
            BookingDatePage(department: department, patient: patient),
      ),
    );
  }

  Future<void> _reload() async {
    final request = _repository.list();
    setState(() {
      _departments = request;
    });
    try {
      await request;
    } catch (_) {
      // FutureBuilder displays the error and offers a retry.
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.patient == null ? 'Danh sách chuyên khoa' : 'Chọn chuyên khoa',
      ),
    ),
    body: FutureBuilder<List<Department>>(
      future: _departments,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data ?? const <Department>[];
        if (snapshot.hasError || items.isEmpty) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    snapshot.hasError
                        ? Icons.cloud_off_outlined
                        : Icons.local_hospital_outlined,
                    size: 48,
                    color: AppColors.muted,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    snapshot.hasError
                        ? 'Không tải được danh sách chuyên khoa.'
                        : 'Chưa có chuyên khoa.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: _reload,
                    child: Text(snapshot.hasError ? 'Thử lại' : 'Tải lại'),
                  ),
                ],
              ),
            ),
          );
        }
        if (widget.patient != null) return _buildBookingList(items);

        final textScaler = MediaQuery.textScalerOf(context);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: RefreshIndicator(
              onRefresh: _reload,
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: textScaler.scale(240),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 146 + textScaler.scale(18) * 5,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final department = items[index];
                  return _DepartmentCard(
                    name: department.name,
                    imageUrl: _repository.imageUrl(department.imageUrl),
                    consultationFee: department.consultationFee,
                    onTap: () => _openDepartment(department),
                  );
                },
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _buildBookingList(List<Department> departments) {
    final query = normalizeSearchText(_search.text.trim());
    final results = departments
        .where(
          (department) => normalizeSearchText(department.name).contains(query),
        )
        .toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Tìm nhanh chuyên khoa',
                  prefixIcon: const Icon(Icons.search, color: AppColors.muted),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _reload,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: results.isEmpty ? 1 : results.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (results.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Không tìm thấy chuyên khoa.',
                          textAlign: TextAlign.center,
                        ),
                      );
                    }
                    final department = results[index];
                    return _BookingDepartmentCard(
                      department: department,
                      imageUrl: _repository.imageUrl(department.imageUrl),
                      onTap: () => _openDepartment(department),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingDepartmentCard extends StatelessWidget {
  const _BookingDepartmentCard({
    required this.department,
    required this.imageUrl,
    required this.onTap,
  });

  final Department department;
  final String? imageUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final description = department.description?.trim() ?? '';
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xffdce9f5)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 84,
                      height: 68,
                      child: _DepartmentImage(url: imageUrl),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      department.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, color: AppColors.primary),
                ],
              ),
              if (description.isNotEmpty) ...[
                const Divider(height: 22, color: Color(0xffe8eff6)),
                _DepartmentDescription(
                  name: department.name,
                  text: description,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DepartmentImage extends StatelessWidget {
  const _DepartmentImage({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    const placeholder = Center(
      child: Icon(
        Icons.local_hospital_outlined,
        size: 32,
        color: AppColors.primary,
      ),
    );
    final imageUrl = url;
    return ColoredBox(
      color: AppColors.light,
      child: imageUrl == null
          ? placeholder
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

class _DepartmentDescription extends StatelessWidget {
  const _DepartmentDescription({required this.name, required this.text});

  final String name;
  final String text;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(
      context,
    ).style.copyWith(color: AppColors.muted);
    return LayoutBuilder(
      builder: (context, constraints) {
        final preview = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 2,
          ellipsis: '…',
        )..layout(maxWidth: constraints.maxWidth);
        final showMore = preview.didExceedMaxLines;
        preview.dispose();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: style,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (showMore)
              TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(name),
                    content: Text(text),
                    scrollable: true,
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Đóng'),
                      ),
                    ],
                  ),
                ),
                child: const Text('Xem thêm'),
              ),
          ],
        );
      },
    );
  }
}

class _DepartmentCard extends StatelessWidget {
  const _DepartmentCard({
    required this.name,
    required this.imageUrl,
    required this.consultationFee,
    required this.onTap,
  });

  final String name;
  final String? imageUrl;
  final double? consultationFee;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fee = consultationFee;
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xffdce9f5)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 116, child: _DepartmentImage(url: imageUrl)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    Text(
                      fee == null
                          ? 'Phí khám chưa cập nhật'
                          : 'Phí khám: ${Order.formatMoney(fee)}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.dark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
