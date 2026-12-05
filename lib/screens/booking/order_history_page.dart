import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../models/order.dart';
import '../../models/paged_result.dart';
import '../../models/patient_profile.dart';
import '../../models/payment_models.dart';
import '../../repositories/order_repository.dart';
import '../../repositories/patient_profile_repository.dart';
import '../../repositories/payment_repository.dart';
import '../admin/orders/widgets/order_status_chip.dart';
import '../payment/online_payment_page.dart';
import 'widgets/appointment_ticket.dart';
import 'widgets/order_filter_dialog.dart';

class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({
    super.key,
    this.repository,
    this.patientProfileRepository,
  });

  final OrderRepository? repository;
  final PatientProfileRepository? patientProfileRepository;

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  static const List<(String?, String)> _statusFilters = [
    (null, 'Tất cả'),
    (OrderStatus.pending, 'Chờ xác nhận'),
    (OrderStatus.confirmed, 'Đã xác nhận'),
    (OrderStatus.completed, 'Hoàn thành'),
    (OrderStatus.cancelled, 'Đã hủy'),
  ];

  late final _repository = widget.repository ?? OrderRepository();
  late final _profileRepository =
      widget.patientProfileRepository ?? PatientProfileRepository();
  final TextEditingController _searchController = TextEditingController();

  String _appliedSearch = '';
  String? _selectedStatus;
  OrderFilterValues _filter = const OrderFilterValues();
  List<PatientProfile>? _cachedProfiles;
  int _currentPage = 1;

  late Future<PagedResult<Order>> _orders = _repository.list();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<PagedResult<Order>> _fetchOrders(int page) => _repository.list(
    page: page,
    search: _appliedSearch,
    status: _selectedStatus,
    patientProfileId: _filter.patientProfileId,
    fromDate: _filter.fromDate,
    toDate: _filter.toDate,
    sort: _filter.sort == 'oldest' ? 'oldest' : null,
  );

  void _loadPage(int page) {
    setState(() {
      _currentPage = page;
      _orders = _fetchOrders(page);
    });
  }

  void _applySearch() {
    FocusScope.of(context).unfocus();
    setState(() {
      _currentPage = 1;
      _appliedSearch = _searchController.text.trim();
      _orders = _fetchOrders(1);
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _currentPage = 1;
      _appliedSearch = '';
      _orders = _fetchOrders(1);
    });
  }

  void _selectStatus(String? status) {
    if (_selectedStatus == status) return;
    setState(() {
      _currentPage = 1;
      _selectedStatus = status;
      _orders = _fetchOrders(1);
    });
  }

  Future<List<PatientProfile>> _loadProfilesForFilter() async {
    final profiles = await _profileRepository.list();
    _cachedProfiles = profiles;
    return profiles;
  }

  Future<void> _openFilterDialog() async {
    FocusScope.of(context).unfocus();
    final updated = await showDialog<OrderFilterValues>(
      context: context,
      builder: (_) => OrderFilterDialog(
        initialValues: _filter,
        initialProfiles: _cachedProfiles,
        loadProfiles: _loadProfilesForFilter,
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _filter = updated;
      _currentPage = 1;
      _orders = _fetchOrders(1);
    });
  }

  void _clearDialogFilters() {
    setState(() {
      _filter = const OrderFilterValues();
      _currentPage = 1;
      _orders = _fetchOrders(1);
    });
  }

  Widget _buildActiveFiltersBar() {
    final parts = <String>[
      if (_filter.patientProfileName != null) _filter.patientProfileName!,
      if (_filter.fromDate != null && _filter.toDate != null)
        '${OrderFilterDialog.formatDisplayDate(_filter.fromDate!)} - ${OrderFilterDialog.formatDisplayDate(_filter.toDate!)}'
      else if (_filter.fromDate != null)
        'Từ ${OrderFilterDialog.formatDisplayDate(_filter.fromDate!)}'
      else if (_filter.toDate != null)
        'Đến ${OrderFilterDialog.formatDisplayDate(_filter.toDate!)}',
      if (_filter.sort == 'oldest') 'Cũ nhất',
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Đang lọc: ${parts.join(', ')}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xff0b57d0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('patient-order-clear-filters-btn'),
            onPressed: _clearDialogFilters,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Xóa lọc', style: TextStyle(fontSize: 12.5)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasFilter =
        _appliedSearch.isNotEmpty ||
        _selectedStatus != null ||
        _filter.hasAny;
    final filterCount = _filter.activeCount;

    return ColoredBox(
      color: const Color(0xfff4f7fb),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const ValueKey('patient-order-search-field'),
                            controller: _searchController,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _applySearch(),
                            onChanged: (_) => setState(() {}),
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.text,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Tìm mã phiếu (#9), bác sĩ, chuyên khoa...',
                              hintStyle: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.muted,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: AppColors.muted,
                              ),
                              isDense: true,
                              filled: true,
                              fillColor: const Color(0xfff3f5f8),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color(0xff0b57d0),
                                  width: 1.3,
                                ),
                              ),
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_searchController.text.isNotEmpty)
                                    IconButton(
                                      key: const ValueKey(
                                        'patient-order-search-clear',
                                      ),
                                      tooltip: 'Xóa tìm kiếm',
                                      onPressed: _clearSearch,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                      ),
                                    ),
                                  IconButton(
                                    key: const ValueKey(
                                      'patient-order-search-btn',
                                    ),
                                    tooltip: 'Tìm phiếu khám',
                                    onPressed: _applySearch,
                                    icon: const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Color(0xff0b57d0),
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          key: const ValueKey('patient-order-filter-btn'),
                          onPressed: _openFilterDialog,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: filterCount > 0
                                ? const Color(0xffeef5ff)
                                : const Color(0xfff8fafc),
                            foregroundColor: const Color(0xff0b57d0),
                            side: BorderSide(
                              color: filterCount > 0
                                  ? const Color(0xff0b57d0)
                                  : const Color(0xffbfdbfe),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          icon: const Icon(Icons.filter_list_rounded, size: 18),
                          label: Text(
                            filterCount > 0 ? 'Lọc ($filterCount)' : 'Lọc',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (code, label) in _statusFilters)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                key: ValueKey(
                                  'patient-order-status-${code ?? 'ALL'}',
                                ),
                                label: Text(label),
                                selected: _selectedStatus == code,
                                onSelected: (_) => _selectStatus(code),
                                backgroundColor: const Color(0xfff1f5f9),
                                selectedColor: const Color(0xff0b57d0),
                                showCheckmark: false,
                                side: BorderSide.none,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                labelStyle: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _selectedStatus == code
                                      ? Colors.white
                                      : const Color(0xff475569),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_filter.hasAny) _buildActiveFiltersBar(),
                  ],
                ),
              ),
            Expanded(
              child: FutureBuilder<PagedResult<Order>>(
                future: _orders,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final result = snapshot.data;
                  if (result == null) {
                    final error = snapshot.error;
                    final errorMsg = error is ApiException
                        ? error.displayMessage
                        : 'Không tải được lịch sử khám.';
                    return _LoadError(
                      message: errorMsg,
                      onRetry: () => _loadPage(_currentPage),
                    );
                  }
                  if (result.items.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 84,
                              height: 84,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.description_outlined,
                                size: 38,
                                color: Color(0xffcbd5e1),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Không có dữ liệu',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              hasFilter
                                  ? 'Không tìm thấy phiếu khám phù hợp.'
                                  : 'Bạn chưa có lịch hẹn nào.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    children: [
                      for (final order in result.items)
                        Card(
                          elevation: 0,
                          color: Colors.white,
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Color(0xffe2e8f0)),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () async {
                              final updated = await Navigator.of(context)
                                  .push<bool>(
                                    MaterialPageRoute(
                                      builder: (_) => _OrderDetailPage(
                                        id: order.id,
                                        repository: _repository,
                                      ),
                                    ),
                                  );
                              if (updated == true && mounted) {
                                _loadPage(_currentPage);
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Phiếu khám #${order.id}',
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.text,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              order.createdAtFormatted,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      OrderStatusChip(
                                        status: order.status,
                                        compact: true,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  const Divider(
                                    height: 1,
                                    color: Color(0xffeef2f6),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${order.paymentStatusLabel} - ${order.paymentMethodLabel}',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: order.isPaid
                                                    ? Colors.green.shade700
                                                    : AppColors.muted,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${order.appointmentCount} lịch hẹn',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        order.totalAmountFormatted,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                        color: Color(0xff94a3b8),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (result.hasPreviousPage || result.hasNextPage)
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [
                            if (result.hasPreviousPage)
                              TextButton(
                                onPressed: () => _loadPage(result.page - 1),
                                child: const Text('Trang trước'),
                              ),
                            Text('Trang ${result.page}'),
                            if (result.hasNextPage)
                              TextButton(
                                onPressed: () => _loadPage(result.page + 1),
                                child: const Text('Trang sau'),
                              ),
                          ],
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }
}

class _OrderDetailPage extends StatefulWidget {
  const _OrderDetailPage({required this.id, required this.repository});

  final int id;
  final OrderRepository repository;

  @override
  State<_OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<_OrderDetailPage> {
  late Future<Order> _order = widget.repository.detail(widget.id);
  bool _hasChanged = false;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) return;
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(_hasChanged);
      }
    },
    child: Scaffold(
      appBar: AppBar(title: const Text('Phiếu khám bệnh')),
      body: SafeArea(
        child: FutureBuilder<Order>(
          future: _order,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final order = snapshot.data;
            if (order != null) {
              return OrderInfo(
                order: order,
                onPaymentCompleted: () => _hasChanged = true,
              );
            }
            final error = snapshot.error;
            final errorMsg = error is ApiException
                ? error.displayMessage
                : 'Không tải được chi tiết lịch khám.';
            return _LoadError(
              message: errorMsg,
              onRetry: () =>
                  setState(() => _order = widget.repository.detail(widget.id)),
            );
          },
        ),
      ),
    ),
  );
}

class OrderInfo extends StatefulWidget {
  const OrderInfo({
    super.key,
    required this.order,
    this.action,
    this.paymentRepository,
    this.onPaymentCompleted,
  });

  final Order order;
  final Widget? action;
  final PaymentRepository? paymentRepository;
  final VoidCallback? onPaymentCompleted;

  @override
  State<OrderInfo> createState() => _OrderInfoState();
}

class _OrderInfoState extends State<OrderInfo> {
  late Order _order = widget.order;

  @override
  void didUpdateWidget(covariant OrderInfo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order != widget.order) {
      _order = widget.order;
    }
  }

  String? get _onlineMethod {
    final method = _order.paymentMethodLabel;
    return method == 'VNPay' || method == 'VietQR' ? method : null;
  }

  Future<void> _openOnlinePayment() async {
    final method =
        _onlineMethod ??
        await showDialog<String>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Chọn phương thức thanh toán'),
            children: [
              for (final option in ['VietQR', 'VNPay'])
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, option),
                  child: Text(option),
                ),
            ],
          ),
        );
    if (method == null || !mounted) return;

    final result = await Navigator.of(context).push<PaymentResult>(
      MaterialPageRoute(
        builder: (_) => OnlinePaymentPage(
          order: _order,
          method: method,
          repository: widget.paymentRepository,
        ),
      ),
    );

    if (result != null && result.success && mounted) {
      setState(() {
        _order = _order.copyWith(
          paymentMethod: result.paymentMethod,
          paymentStatus: result.paymentStatus,
          transactionId: result.transactionId,
        );
      });
      widget.onPaymentCompleted?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPayOnline =
        !_order.isPaid && _order.status != OrderStatus.cancelled;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    title: Text(
                      'Phiếu khám #${_order.id} · ${_order.totalAmountFormatted}',
                    ),
                    subtitle: Text(
                      '${_order.paymentMethodLabel} · ${_order.paymentStatusLabel}',
                    ),
                    trailing: OrderStatusChip(
                      status: _order.status,
                      compact: true,
                    ),
                  ),
                  if (_order.isPaid &&
                      _order.transactionId != null &&
                      _order.transactionId!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Text(
                        'Mã giao dịch: ${_order.transactionId}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xff059669),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  if (canPayOnline)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: FilledButton.tonalIcon(
                        key: const ValueKey('open-online-payment-btn'),
                        onPressed: _openOnlinePayment,
                        icon: const Icon(Icons.payment_rounded, size: 19),
                        label: Text(
                          _onlineMethod == null
                              ? 'Thanh toán trực tuyến'
                              : 'Thanh toán qua $_onlineMethod',
                        ),
                      ),
                    ),
                ],
              ),
            ),
            for (final item in _order.orderDetails)
              AppointmentTicket(appointment: item),
            if (widget.action != null) ...[
              const SizedBox(height: 12),
              widget.action!,
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message),
        TextButton(onPressed: onRetry, child: const Text('Thử lại')),
      ],
    ),
  );
}
