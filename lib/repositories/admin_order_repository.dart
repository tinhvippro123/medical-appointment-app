import 'package:medical_appointment_app/core/network/api_client.dart';
import 'package:medical_appointment_app/core/network/api_exception.dart';
import 'package:medical_appointment_app/models/order.dart';
import 'package:medical_appointment_app/models/paged_result.dart';

class AdminOrderRepository {
  AdminOrderRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  ApiClient get apiClient => _apiClient;

  static String _formatDateParam(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<PagedResult<Order>> getOrders({
    int page = 1,
    int pageSize = 10,
    String? status,
    String? keyword,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'pageSize': pageSize,
    };
    if (status != null && status.trim().isNotEmpty) {
      queryParams['status'] = status.trim();
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      queryParams['keyword'] = keyword.trim();
    }
    if (fromDate != null) {
      queryParams['fromDate'] = _formatDateParam(fromDate);
    }
    if (toDate != null) {
      queryParams['toDate'] = _formatDateParam(toDate);
    }

    final res = await _apiClient.get(
      '/api/admin/orders',
      queryParameters: queryParams,
    );

    if (res is Map) {
      return PagedResult<Order>.fromJson(
        Map<String, dynamic>.from(res),
        (item) => Order.fromJson(
          item is Map
              ? Map<String, dynamic>.from(item)
              : const <String, dynamic>{},
        ),
      );
    }

    throw const ApiException(
      statusCode: 500,
      message: 'Dữ liệu danh sách đơn đặt lịch không hợp lệ.',
    );
  }

  Future<Order> getOrderById(int id) async {
    final res = await _apiClient.get('/api/admin/orders/$id');
    if (res is Map) {
      return Order.fromJson(Map<String, dynamic>.from(res));
    }

    throw const ApiException(
      statusCode: 500,
      message: 'Dữ liệu chi tiết đơn đặt lịch không hợp lệ.',
    );
  }

  Future<Order> updateOrderStatus(
    int id, {
    required String status,
    String? cancellationReason,
  }) async {
    final trimmedReason = cancellationReason?.trim();
    final body = <String, dynamic>{
      'status': status.trim(),
      if (trimmedReason != null && trimmedReason.isNotEmpty)
        'cancellationReason': trimmedReason,
    };

    final res = await _apiClient.put(
      '/api/admin/orders/$id/status',
      body: body,
    );

    if (res is Map) {
      return Order.fromJson(Map<String, dynamic>.from(res));
    }

    throw const ApiException(
      statusCode: 500,
      message: 'Dữ liệu phản hồi cập nhật trạng thái không hợp lệ.',
    );
  }
}
