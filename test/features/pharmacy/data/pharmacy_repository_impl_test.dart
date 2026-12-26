import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/pharmacy/data/datasources/pharmacy_remote_datasource.dart';
import 'package:caresync_staff/features/pharmacy/data/repositories/pharmacy_repository_impl.dart';
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemTokens implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> readAccessToken() async => 'pharm-jwt';

  @override
  Future<String?> readRefreshToken() async => 'ref';

  @override
  Future<AuthTokens?> readTokens() async =>
      const AuthTokens(accessToken: 'pharm-jwt', refreshToken: 'ref');

  @override
  Future<void> saveTokens(AuthTokens tokens) async {}
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _json(Object data, {int statusCode = 200}) =>
    ResponseBody.fromString(
      jsonEncode(data),
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

void main() {
  group('PharmacyRepositoryImpl', () {
    test('fetches inventory with low-stock indicator, saves stock, and dispenses order', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        if (options.path == '/pharmacy/inventory' && options.method == 'GET') {
          return _json(<String, dynamic>{
            'items': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 'med_1',
                'name': 'Paracetamol 650mg',
                'mrp': 30,
                'purchasePrice': 12,
                'stockQuantity': 8,
                'reorderLevel': 10,
                'gstRate': 12,
              },
            ],
          });
        }
        if (options.path == '/pharmacy/inventory' && options.method == 'POST') {
          return _json(<String, dynamic>{
            'item': <String, dynamic>{
              'id': 'med_1',
              'name': 'Paracetamol 650mg',
              'mrp': 30,
              'purchasePrice': 12,
              'stockQuantity': 100,
              'reorderLevel': 10,
            },
          });
        }
        if (options.path == '/pharmacy/orders' && options.method == 'GET') {
          return _json(<String, dynamic>{
            'orders': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 'rx_ord_1',
                'patientName': 'Meera Joshi',
                'patientPhone': '9876543210',
                'status': 'PENDING',
                'items': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'medicineId': 'med_1',
                    'name': 'Paracetamol 650mg',
                    'quantity': 2,
                  },
                ],
              },
            ],
          });
        }
        if (options.path == '/pharmacy/orders/rx_ord_1/dispense' &&
            options.method == 'POST') {
          final body = options.data as Map<String, dynamic>;
          expect(body['paymentMethod'], 'UPI');
          return _json(<String, dynamic>{
            'order': <String, dynamic>{
              'id': 'rx_ord_1',
              'patientName': 'Meera Joshi',
              'status': 'DISPENSED',
              'paymentMethod': 'UPI',
              'totalAmount': 67.2,
              'gstAmount': 7.2,
              'items': <Map<String, dynamic>>[
                <String, dynamic>{
                  'medicineId': 'med_1',
                  'name': 'Paracetamol 650mg',
                  'quantity': 2,
                },
              ],
            },
          });
        }
        return _json(<String, dynamic>{});
      });

      final repo = PharmacyRepositoryImpl(
        remoteDataSource: PharmacyRemoteDataSource(
          apiClient: ApiClient(tokenStorage: _MemTokens(), dioOverride: dio),
        ),
      );

      final stock = await repo.fetchInventory();
      expect(stock.length, 1);
      expect(stock.first.isLowStock, isTrue);

      final saved = await repo.saveInventoryItem(
        const SaveInventoryInput(
          name: 'Paracetamol 650mg',
          mrp: 30,
          purchasePrice: 12,
          stockQuantity: 100,
          reorderLevel: 10,
        ),
      );
      expect(saved?.stockQuantity, 100);
      expect(saved?.isLowStock, isFalse);

      final orders = await repo.fetchOrders();
      expect(orders.length, 1);
      expect(orders.first.isPending, isTrue);

      final dispensed = await repo.dispenseOrder(
        orderId: 'rx_ord_1',
        input: const DispenseOrderInput(
          paymentMethod: 'UPI',
          items: <DispenseItemInput>[
            DispenseItemInput(
              name: 'Paracetamol 650mg',
              medicineId: 'med_1',
              quantity: 2,
            ),
          ],
        ),
      );
      expect(dispensed?.isDispensed, isTrue);
      expect(dispensed?.totalAmount, 67.2);
    });
  });
}
